#!/usr/bin/env python3
"""Quickshell program blocker: JSON lines on stdin/stdout; no shell commands."""
import fcntl
import json
import os
from pathlib import Path
import re
import select
import sys
import time

import psutil


# Keep the manager, desktop session, and shared interpreters recoverable.
PROTECTED = {
    "qs", "quickshell", "hyprland", "Hyprland", "systemd", "dbus-daemon",
    "dbus-broker", "dbus-broker-launch", "pipewire", "wireplumber", "Xwayland",
    "bash", "sh", "zsh", "fish", "env", "sudo", "pkexec", "login", "sshd",
    "python", "python3", "node", "ruby", "perl", "init", "kill", "killall",
}


def validate(program):
    program = str(program).strip()
    if not re.fullmatch(r"[A-Za-z0-9_+][A-Za-z0-9_.+-]{0,127}", program):
        raise ValueError("Enter an executable name, such as firefox, without arguments or a path.")
    if program in PROTECTED or re.fullmatch(r"python\d*(?:\.\d+)*", program):
        raise ValueError("That program is needed by the desktop or the manager.")
    return program


class Blocker:
    def __init__(self, state_path):
        self.path = Path(state_path)
        self.disabled = []
        self.history = {}
        self.pending = {}
        self.error = ""
        self.protected_pids = {os.getpid(), 1}
        self.protected_pids.update(p.pid for p in psutil.Process().parents())
        self.load()

    def load(self):
        try:
            data = json.loads(self.path.read_text())
            # Migrate the original disabled-only list without losing active rules.
            if isinstance(data, list):
                data = {"disabled": data, "history": {name: 1 for name in data}}
            if not isinstance(data, dict) or not isinstance(data.get("disabled"), list):
                raise ValueError("expected disabled programs and history")
            programs = sorted({validate(name) for name in data["disabled"]})
            history = data.get("history", {})
            if not isinstance(history, dict):
                raise ValueError("expected a history map")
            counts = {}
            for name, count in history.items():
                if type(count) is not int or count < 1:
                    raise ValueError("history counts must be positive integers")
                counts[validate(name)] = count
            self.disabled = programs
            self.history = counts
        except FileNotFoundError:
            pass
        except (OSError, ValueError, TypeError) as exc:
            self.error = f"Cannot read disabled programs: {exc}"

    def save(self, programs, history):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        temporary = self.path.with_suffix(".tmp")
        with temporary.open("w") as stream:
            os.chmod(temporary, 0o600)
            json.dump({"disabled": programs, "history": history}, stream, indent=2)
            stream.write("\n")
            stream.flush()
            os.fsync(stream.fileno())
        temporary.replace(self.path)
        self.disabled = programs
        self.history = history

    def command(self, request):
        try:
            action = request.get("action")
            programs = set(self.disabled)
            history = dict(self.history)
            if action == "disable":
                program = validate(request.get("program", ""))
                if program not in programs:
                    history[program] = history.get(program, 0) + 1
                programs.add(program)
            elif action == "enable":
                programs.discard(validate(request.get("program", "")))
            elif action == "enableAll":
                programs.clear()
            elif action == "status":
                return self.snapshot()
            else:
                raise ValueError("Unknown action")
            self.save(sorted(programs), history)
            # An enable action cancels any scheduled forced close immediately.
            self.pending = {key: value for key, value in self.pending.items()
                            if value[1] in programs}
            self.error = ""
        except (OSError, ValueError, AttributeError) as exc:
            self.error = str(exc)
        return self.snapshot()

    def snapshot(self):
        frequent = [{"program": name, "count": count} for name, count in sorted(
            self.history.items(), key=lambda entry: (-entry[1], entry[0]))[:5]]
        return {"disabled": self.disabled, "frequent": frequent, "error": self.error}

    @staticmethod
    def names(process):
        # Exact executable identity; never substring-match a command line.
        names = {process.info.get("name") or ""}
        executable = process.info.get("exe")
        if executable:
            names.add(Path(executable.removesuffix(" (deleted)")).name)
        return names

    def enforce(self):
        disabled = set(self.disabled)
        if not disabled:
            return
        now = time.monotonic()
        alive = set()
        for process in psutil.process_iter(["pid", "uids", "name", "exe", "create_time"]):
            try:
                if process.pid in self.protected_pids:
                    continue
                if process.info["uids"] is None or process.info["uids"].real != os.getuid():
                    continue
                names = self.names(process)
                if names & PROTECTED:
                    continue
                matches = names & disabled
                if not matches:
                    continue
                key = (process.pid, process.info["create_time"])
                alive.add(key)
                if key not in self.pending:
                    process.terminate()
                    self.pending[key] = (now, sorted(matches)[0])
                elif now - self.pending[key][0] >= 2:
                    process.kill()
            except psutil.NoSuchProcess:
                continue
            except psutil.AccessDenied:
                self.error = "Permission denied closing a program. Only your own programs can be blocked."
        self.pending = {key: value for key, value in self.pending.items() if key in alive}


def emit(blocker):
    print(json.dumps(blocker.snapshot()), flush=True)


def main():
    state_home = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
    path = state_home / "quickshell/program-blocker.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    # Avoid two enforcement loops during a shell reload or duplicate launch.
    with path.with_suffix(".lock").open("w") as lock:
        deadline = time.monotonic() + 5
        while True:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() > deadline:
                    print(json.dumps({"disabled": [], "error": "Another program blocker is already running."}), flush=True)
                    return
                time.sleep(0.1)
        blocker = Blocker(path)
        emit(blocker)
        buffer = b""
        previous_error = blocker.error
        while True:
            ready, _, _ = select.select([sys.stdin.buffer], [], [], 0.25)
            if ready:
                chunk = os.read(sys.stdin.fileno(), 65536)
                if not chunk:
                    return  # Quickshell owns the service lifetime.
                buffer += chunk
                if len(buffer) > 1024 * 1024:
                    raise ValueError("Request too large")
                while b"\n" in buffer:
                    line, buffer = buffer.split(b"\n", 1)
                    try:
                        blocker.command(json.loads(line))
                    except (ValueError, TypeError) as exc:
                        blocker.error = str(exc)
                    emit(blocker)
            blocker.enforce()
            if blocker.error != previous_error:
                emit(blocker)
                previous_error = blocker.error


if __name__ == "__main__":
    main()
