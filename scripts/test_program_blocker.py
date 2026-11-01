"""Run with: python3 -B -m unittest discover -s scripts -p 'test_program_blocker.py'."""
import importlib.util
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import tempfile
import time
import unittest

spec = importlib.util.spec_from_file_location("program_blocker", Path(__file__).with_name("program-blocker.py"))
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class BlockerTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.directory = Path(self.temp.name)
        self.state = self.directory / "state.json"
        self.blocker = module.Blocker(self.state)

    def spawn(self, name, ignore_term=False):
        executable = self.directory / name
        if not executable.exists():
            shutil.copyfile("/usr/bin/sleep", executable)
            executable.chmod(0o700)
        process = subprocess.Popen(
            [str(executable), "60"],
            preexec_fn=(lambda: signal.signal(signal.SIGTERM, signal.SIG_IGN)) if ignore_term else None,
        )
        def cleanup():
            if process.poll() is None:
                process.kill()
            process.wait()
        self.addCleanup(cleanup)
        return process

    def action(self, action, name=""):
        return self.blocker.command({"action": action, "program": name})

    def test_validation_and_persistence(self):
        for name in ("firefox; touch /tmp/no", "", "/usr/bin/firefox", "qs", "python3.14", "Hyprland"):
            self.assertTrue(self.action("disable", name)["error"])
        self.action("disable", "qs-test-a")
        self.action("disable", "qs-test-a")
        self.action("disable", "qs-test-b")
        restored = module.Blocker(self.state)
        self.assertEqual(restored.disabled, ["qs-test-a", "qs-test-b"])
        self.action("enable", "qs-test-a")
        self.assertEqual(self.blocker.disabled, ["qs-test-b"])
        self.action("enableAll")
        self.assertEqual(json.loads(self.state.read_text())["disabled"], [])

    def test_frequent_ranking_persistence_and_duplicate_disable(self):
        for name in ("qs-test-b", "qs-test-a", "qs-test-c", "qs-test-d", "qs-test-e", "qs-test-f"):
            self.action("disable", name)
        self.action("disable", "qs-test-b")  # Already disabled: not a new block.
        self.assertEqual(self.blocker.history["qs-test-b"], 1)
        self.action("enable", "qs-test-b")
        self.action("disable", "qs-test-b")
        self.action("enableAll")
        restored = module.Blocker(self.state)
        self.assertFalse(restored.disabled)
        frequent = restored.snapshot()["frequent"]
        self.assertEqual(frequent[0], {"program": "qs-test-b", "count": 2})
        self.assertEqual([entry["program"] for entry in frequent],
                         ["qs-test-b", "qs-test-a", "qs-test-c", "qs-test-d", "qs-test-e"])

    def test_disabled_list_migration(self):
        self.state.write_text(json.dumps(["qs-test-b", "qs-test-a"]))
        restored = module.Blocker(self.state)
        self.assertEqual(restored.disabled, ["qs-test-a", "qs-test-b"])
        self.assertEqual(restored.history, {"qs-test-a": 1, "qs-test-b": 1})
        restored.command({"action": "enableAll"})
        self.assertFalse(module.Blocker(self.state).disabled)
        self.assertEqual(module.Blocker(self.state).history, restored.history)

    def test_running_and_relaunched_programs_close_with_exact_match(self):
        program = self.spawn("qs-test-a")
        other = self.spawn("qs-test-a-extra")
        self.action("disable", "qs-test-a")
        self.blocker.enforce()
        program.wait(timeout=3)
        relaunched = self.spawn("qs-test-a")
        self.blocker.enforce()
        relaunched.wait(timeout=3)
        self.assertIsNone(other.poll())
        self.action("enable", "qs-test-a")
        allowed = self.spawn("qs-test-a")
        self.blocker.enforce()
        self.assertIsNone(allowed.poll())

    def test_enable_one_does_not_enable_other(self):
        self.action("disable", "qs-test-a")
        self.action("disable", "qs-test-b")
        self.action("enable", "qs-test-a")
        allowed = self.spawn("qs-test-a")
        blocked = self.spawn("qs-test-b")
        self.blocker.enforce()
        blocked.wait(timeout=3)
        self.assertIsNone(allowed.poll())

    def test_forced_close_and_cancel_pending_close(self):
        process = self.spawn("qs-test-stubborn", ignore_term=True)
        self.action("disable", "qs-test-stubborn")
        self.blocker.enforce()
        self.assertIsNone(process.poll())
        self.blocker.pending = {key: (time.monotonic() - 3, value[1])
                                for key, value in self.blocker.pending.items()}
        self.blocker.enforce()
        process.wait(timeout=3)
        survivor = self.spawn("qs-test-stubborn", ignore_term=True)
        self.blocker.enforce()
        self.action("enableAll")
        self.assertFalse(self.blocker.pending)
        self.blocker.enforce()
        self.assertIsNone(survivor.poll())

    def test_json_line_service_and_restart(self):
        environment = dict(os.environ, XDG_STATE_HOME=str(self.directory))
        command = ["python3", "-B", "-u", str(Path(__file__).with_name("program-blocker.py"))]
        for iteration in range(2):
            with subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.PIPE, text=True, env=environment) as service:
                initial = json.loads(service.stdout.readline())
                self.assertEqual(initial["disabled"], [] if iteration == 0 else ["qs-test-a"])
                service.stdin.write(json.dumps({"action": "disable", "program": "qs-test-a"}) + "\n")
                service.stdin.flush()
                self.assertEqual(json.loads(service.stdout.readline())["disabled"], ["qs-test-a"])
                service.stdin.close()
                self.assertEqual(service.wait(timeout=3), 0, service.stderr.read())


if __name__ == "__main__":
    unittest.main()
