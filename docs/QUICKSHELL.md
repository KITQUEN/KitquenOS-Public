# kitquenOS Quickshell integration

The taskbar includes pinned launchers and other running applications. A running
marker remains when an application is minimized. Clicking a single active app
minimizes it; clicking its minimized icon restores the existing window to its
original workspace. Multiple windows open a selection list. The context menu
offers Show/restore separately from New window, with pin/unpin where available.
Window state is kept in the user's runtime directory, and minimized processes
continue running. The icon desktop is excluded from application task groups.

Super+Space opens the original Quickshell Spotlight panel, with installed
applications above a separate Files section. Filename search covers visible
home folders, skips hidden folders and symlinks, and has bounded depth, time and
entry limits. Third-party Settings-category applications are hidden only from
Spotlight; kitquenOS Settings remains available there. The workspace plus button
still opens the complete application list, including the other settings tools.
The panel takes keyboard focus while open so typing works on the icon desktop.
It supports Up/Down/Enter, closes with Escape or its close button,
and toggles with the shortcut. Input and results remain immediately interactive
during a 150 ms opacity/scale/translation transition. Disabling animations in
Settings removes the transition. Rofi remains a fallback when shell IPC fails.

kitquenOS keeps workspace 1 for tiled applications and workspace 2 for its icon
desktop. The Quickshell top dock contains the kitquenOS logo, four configurable
application pins (up to eight), centered workspaces and system controls. Workspace 2 adds a
stacked clock, CPU/RAM/GPU cards and a calendar. Unsupported GPU readings display
an em dash. A CAVA visualizer runs only during MPRIS playback, using actual audio.
Each monitor follows its own workspace. Widgets do not take keyboard focus.

The shell, widgets and Start application are original kitquenOS implementations.
The kitquenOS Center uses horizontal navigation, a localized greeting, app search,
pin selection, widget controls and links to kitquenOS Settings. Super+U opens it.
The logo at the left end of the bar opens a separate searchable Start panel.
Super+Space opens application search.

Super+Shift+W toggles widget editing on desktop 2. Drag the outlined widgets and
press Done or repeat the shortcut. Positions persist per monitor. Clock and
calendar start visible; resource, note and media cards are optional. The music
visualizer is shown only during playback. The notes card keeps its text when
resetting the layout. The bar automatically hides on desktop 1 only while an
application window is active; the empty desktop keeps it visible. The
Personalize page provides a switch to keep it visible.
Desktop 2 keeps the bar visible. The clock has no background outside edit mode.
Plain Left/Right arrows switch from workspace 1 to workspace 2 only when no
windows are open on workspace 1. Otherwise the key is passed to the application.

The coast photograph is the new default. The blossom wallpaper remains in the
system appearance gallery. Both can be selected in kitquenOS Settings.

Right-click a pinned bar app for Open, Replace and Unpin. Unpin changes only the
saved shortcut list and does not uninstall the application. Task Manager is
available in the same menu, the application list and Ctrl+Shift+Escape. It shows
processes and resource use; ending a task requires confirmation.

The Frost login theme uses SDDM's existing authentication and session model.
All lock actions use `kitos-lock`: Swaylock with a file-backed wallpaper on
VirtualBox, and Hyprlock on other hardware. Both use the distribution's PAM
authentication. There is no custom password storage, automatic unlocking or
locker-killing unlock command. The SDDM login layout is unchanged.
The avatar and account name open SDDM's user list. The small More link beneath
the password reveals the session selector and manual username field.

## Files

- `config/quickshell/kitos/main.qml`: shell entry point; sibling QML files define
  the dock, widgets, Start, system menu and shared state.
- `scripts/shell-action`: argument-only action allowlist and persistent pins.
- `scripts/shell-audio`: CAVA stream, started only while media is playing.
- `scripts/shell-status`: read-only widget data from `/proc` and MPRIS/playerctl.
- `config/systemd/kitos-shell.service`: one supervised shell process per session.
- `config/sddm/kitos`: SDDM Frost theme.
- `scripts/lock`: one serialized lock entry point, selecting the VM backend.
- `config/hyprlock/swaylock.conf`: Cairo-based VirtualBox lock layout.
- `config/hyprlock/kitos.conf`: Hyprlock layout for other hardware.

Start or stop widgets using `systemctl --user start kitos-shell` or
`systemctl --user stop kitos-shell`. Hyprland starts the service on login.
An existing SDDM theme can be selected again through its configuration without
changing user accounts. Existing Hyprlock configuration is backed up in the test
guest before deployment.

## Icon desktop

Icons support drag positioning, rectangular selection and Ctrl/Shift selection.
Positions are keyed by launch command or file path and saved atomically in
`~/.config/kitos/desktop-icons.json`. Saved positions survive a refresh and are
clamped to the available viewport when restored.

This integration is being tested in the existing `Testinging` guest. No ISO
build or GitHub release is part of this change.
