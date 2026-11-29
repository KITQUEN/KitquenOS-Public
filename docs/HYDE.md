# HyDE integration in kitquenOS

## Current requirement

The installed desktop must use the complete HyDE environment and its themes.
The user replaced the original Kit Dark palette requirement on 2026-10-14.
kitquenOS branding applies to the system name, logo and terminal greeting. Preserve
the approved graphical installer. See `DESKTOP-REQUIREMENTS.md`.

Full HyDE integration is in progress, not yet included in a validated ISO.
The description below records the older candidates, not the final target.

## Source export

Use `python scripts/export-hyde.py /path/to/HyDE /path/to/HyDE-source.tar`.
This exports pinned Git objects and preserves Linux line endings and executable
permissions. Do not archive a Windows checkout with ordinary file-copy tools:
CRLF bytes in Zsh startup files broke shell startup in the test VM.

## Earlier candidates

kitquenOS uses and modifies components from [HyDE](https://github.com/HyDE-Project/HyDE),
formerly Hyprdots, with attribution to the HyDE contributors.

Pinned source revision: `fa2fd57afc7203b1b5653d3271f3a57ea3873f97`.
License: GNU GPL version 3; included in `LICENSES/HyDE-GPL-3.0.txt`.

## Included component

`config/hyprland/animations.lua` derives from
`Configs/.local/share/hypr/lua/animations/fast.lua` in that revision.
kitquenOS removes the dependency on `hyde.config.anim.duration_scale` and uses a
fixed scale of 1. Its window, workspace and fade animations retain the upstream
curves and timing. The kitquenOS Lua configuration loads this file at startup.

`config/waybar/style.css` adapts the rounded islands and workspace-button
styling from `Configs/.local/share/waybar/styles/defaults.css` and
`Configs/.local/share/waybar/styles/groups/pill.css`. kitquenOS replaces dynamic
theme imports with its own palette, uses named hardware/audio/connectivity
groups, and places workspaces in the center, following the user's reference.

kitquenOS supplies its own colors, wallpaper, logo, settings and installer.
The HyDE installation script is not part of the kitquenOS build process.
This integration does not imply that the complete HyDE framework is installed.
