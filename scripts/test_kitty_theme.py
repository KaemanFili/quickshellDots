#!/usr/bin/env python3
"""Generate Kitty themes in isolation; never contact a running terminal."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class KittyThemeTest(unittest.TestCase):
    def test_terminal_text_and_legacy_fallback(self):
        themes = json.loads((ROOT / 'config/themes.json').read_text())
        with tempfile.TemporaryDirectory() as directory:
            tmp = Path(directory)
            # Shadow kitty so generation cannot change the user's terminals.
            kitty = tmp / 'kitty'
            kitty.write_text('#!/bin/sh\nexit 0\n')
            kitty.chmod(0o755)
            env = dict(os.environ, PATH=f"{tmp}:{os.environ['PATH']}")
            config, output = tmp / 'kitty.conf', tmp / 'theme.conf'
            config.write_text('font_size 13\n# custom setting\n')
            for name, theme in themes.items():
                for override in (None, theme['kittyTextColor'], 'invalid'):
                    with self.subTest(theme=name, override=override):
                        args = [str(ROOT / 'scripts/set-kitty-theme'), str(config),
                                str(output)] + [theme[key] for key in (
                                    'fontStyle', 'primaryColor', 'secondaryColor',
                                    'tertiaryColor', 'quaternaryColor', 'backgroundColor',
                                    'defaultTextColor', 'textBorderColor',
                                    'kittyBackgroundOpacity')]
                        if override is not None:
                            args.extend([override,
                                         theme.get('kittyPrimaryColor', theme['primaryColor']),
                                         theme.get('kittyQuaternaryColor', theme['quaternaryColor'])])
                        subprocess.run(args, check=True, env=env)
                        colors = dict(line.split(maxsplit=1) for line in
                                      output.read_text().splitlines() if line.strip())
                        expected = theme['defaultTextColor'] if override in (None, 'invalid') else override
                        for key in ('foreground', 'color7', 'color15', 'cursor'):
                            self.assertEqual(colors[key], expected)
                        for key in ('color5', 'color13', 'color15'):
                            self.assertNotEqual(colors[key], colors['background'])
                        self.assertEqual(colors['background'], theme['backgroundColor'])
                        for slots, field, fallback in (
                            (('color6', 'color14'), 'kittyPrimaryColor', 'primaryColor'),
                            (('color2', 'color10'), 'kittyQuaternaryColor', 'quaternaryColor'),
                        ):
                            accent = theme[fallback] if override is None else theme.get(field, theme[fallback])
                            for slot in slots:
                                self.assertEqual(colors[slot], accent)
                        self.assertEqual(colors['active_tab_background'], theme['primaryColor'])
            text = config.read_text()
            self.assertTrue(text.startswith('font_size 13\n# custom setting\n'))
            self.assertEqual(text.count('# quickshell theme begin'), 1)
            self.assertEqual(text.count(f'include {output}'), 1)


if __name__ == '__main__':
    unittest.main()
