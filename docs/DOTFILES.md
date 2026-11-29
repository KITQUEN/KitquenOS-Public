# kitquenOS desktop dotfiles

| Configuration | Location |
| --- | --- |
| Hyprland session, shortcuts and default workspace | [config/hyde/kitos.lua](../config/hyde/kitos.lua) |
| QML shell, dock, dashboard and control center | [config/quickshell/kitos](../config/quickshell/kitos) |
| Neutral Qt and Dolphin colors | [config/kde/KitquenNeutral.colors](../config/kde/KitquenNeutral.colors) |
| Shell commands for settings, windows and workspaces | [scripts](../scripts) |

The build profile installs the QML shell under `/usr/share/kitos/quickshell`
and seeds the Hyprland overrides for new accounts. The dotfiles depend on
kitquenOS commands, fonts and assets installed by the [build](BUILD.md).

On an existing kitquenOS Hyprland session, check the installed shell with
`systemctl --user status kitos-shell`. After updating the installed QML files,
reload them with `systemctl --user restart kitos-shell`. On desktop 2, move the
pointer to the middle of the bottom edge to open the dashboard.
