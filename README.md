# Quickshell UI

A personal [Quickshell](https://quickshell.outfoxxed.me/) configuration for a Hyprland-based desktop.

This setup is currently developed on CachyOS, so it should be a reasonable fit for Arch-based systems. The project is still evolving, and the roadmap below tracks the rough order of planned work.

## Configuration

### Dependencies

The audio visualizer requires [CAVA](https://github.com/karlstav/cava) with PipeWire support.
On CachyOS or Arch Linux, install it with:

```sh
sudo pacman -S --needed cava
```

Quickshell reads CAVA's spectrum output directly using `config/cava-visualizer.conf`.
The visualizer runs only while its section is expanded and the audio popup is open.

### Environment Variables

| Variable | Required | Description |
| --- | --- | --- |
| `QUICKSHELL_HOME` | No | Overrides the home directory used for external user config paths. Falls back to `HOME` when unset. |

Example:

```sh
export QUICKSHELL_HOME="$HOME"
```

### Helper Scripts

Quickshell-owned helper scripts live in `scripts/`:

- `scripts/set-wallpaper` updates Hyprpaper for every Hyprland monitor.
- `scripts/set-rofi-theme` updates the `@theme` entry in the Rofi config.
- `scripts/set-kitty-theme` updates Kitty's Quickshell-managed theme include.

### Program Blocker

Press **Super+L** to open the Program Blocker. Enter an exact
executable/process name (for example, `firefox` or `discord`) and click **Disable**
or press Enter. Names are case sensitive; display names and launcher script names
can differ from the actual process name. Use the name shown by `ps -u "$USER" -o comm=`.
Disabled programs receive SIGTERM; instances still running after two seconds
receive SIGKILL. This can discard unsaved work. **Enable** allows an individual
program to run again, and **Enable all** clears the list. Programs are not
automatically reopened.

The **Frequently blocked** section remembers your five most frequently blocked
programs and provides a one-click **Disable** button for each. Counts increase
when you block an enabled program; repeated clicks on an already disabled program
do not increase its count. Enabling programs, including **Enable all**, keeps this
history. Ties are sorted alphabetically. Existing saved disabled lists are
automatically migrated, counting each currently disabled program once.

The QML singleton owns `scripts/program-blocker.py` and keeps it running while
Quickshell runs, including when the popup is closed. It requires Python 3 and
`psutil` (`python-psutil` on Arch/CachyOS). The disabled list is saved outside the
repository at `${XDG_STATE_HOME:-~/.local/state}/quickshell/program-blocker.json`
and restored when Quickshell starts. Blocking stops when Quickshell exits.
Only processes owned by your user are affected; core desktop/session processes
and shared interpreters are protected.

This is a process watcher: a relaunched program can run briefly before it is
closed (the scan interval is 250 ms). It does not change executable permissions
or provide an operating system security boundary. Script wrappers, Flatpak apps,
and Wine programs may need the name of their underlying process. A previous
`chmod`-based block, such as `firefox-toggle.sh off`, must be undone separately.

Open the popup or manage programs from a terminal:

```sh
qs ipc call popup toggleProgramBlocker
qs ipc call programBlocker status
qs ipc call programBlocker disable firefox
qs ipc call programBlocker enable firefox
qs ipc call programBlocker enableAll
```

Run the isolated behavior tests (they only close disposable test processes):

```sh
python3 -B -m unittest discover -s scripts -p 'test_program_blocker.py'
```

### Popup Shortcuts

Press **Super+H** to toggle the shortcut sheet. It lists **Super+R** (application
launcher), **Super+T** (theme changer), **Super+L** (program blocker),
**Super+I** (system stats), and
**Super+H** (the sheet itself). **Escape** also closes the sheet. It uses the
existing sidebar popup and has no taskbar button or application entry.

The shortcut is configured in `~/.config/hypr/hyprland.lua` and the legacy
`hyprland.conf` fallback. Keep the list in `modules/popups/ShortcutsConfig.qml`
in sync when adding popup shortcuts. To open it from a terminal:

```sh
qs ipc call popup toggleShortcuts
```

### SDDM Theme

The companion Qt 6 login theme lives in `sddm/themes/simple`. Its README includes
preview and installation instructions. `ThemeManager` regenerates its
`theme.conf` from the active palette whenever the Quickshell theme changes.

## Project Status

### Completed

- [x] Theme manager singleton
- [x] Functional volume popup
- [x] Functional connection manager popup
- [x] Dotfile backup via GitHub repo
- [x] Improved timer styling

### In Progress / Planned

- [ ] ~~Application launcher popup~~ (accomplished this by styling Rofi)
- [ ] Current application display in the task bar
- [ ] System stats display
- [ ] Power button
- [ ] Calendar popup
- [x] Shortcuts cheat sheet popup
- [ ] Theme changer popup improvements
- [ ] Transition effects and visual polish
- [ ] Notification manager
- [ ] Loading video while shell components initialize
- [ ] Audio player

## Roadmap Notes

### Application Launcher

The launcher may be handled by customizing Rofi instead of building a full native popup.

Potential native implementation:

- `applicationManager.qml`
  - Builds a list of applications
  - Tracks display name, icon, and optional launch command
- `applicationConfig.qml`
  - Displays available applications
  - Launches apps from icon clicks
  - Supports fuzzy filtering from a top search bar

### Current Application

This will probably use `hyprctl clients` to determine the active application.

### Shortcuts

The shortcuts popup could become dynamic by reading Hyprland configuration files.

### Theme Changer

Each theme in `config/themes.json` can set `kittyTextColor` independently of `defaultTextColor`, keeping terminal text readable without changing menu colours. It controls Kitty's default text, normal/bright white ANSI text, and cursor; omitted values fall back to `defaultTextColor`. Switch themes (or reselect your theme) to regenerate the Kitty include. Optional `kittyPrimaryColor` and `kittyQuaternaryColor` override ANSI text slots 6/14 and 2/10 respectively, without changing menu colours or terminal tab styling. PB uses these to keep its pink accent text legible. Background opacity still affects perceived contrast.

Theme changes now update Quickshell, wallpaper, terminal ASCII art, Rofi, and Kitty. Theme colors and each theme's optional `asciiPath` live in `config/themes.json`; the selected art is copied to `~/.cache/quickshell/current-ascii.txt` for Fastfetch. If the property is absent or its file does not exist, Fastfetch uses its original logo. Rofi and Kitty active theme files are generated under the user's config directory. Helper scripts live under `scripts`.

### Visual Polish

Reference:

- <https://youtu.be/UBgjcSc9QOw?t=8068>
