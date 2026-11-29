# Full HyDE integration checkpoint — 2026-10-14

KitOS-Test now runs the full upstream HyDE core, extra desktop configuration,
Zsh environment and Catppuccin Mocha theme, with kitquenOS terminal branding.
The Windows CRLF startup failure has been repaired. Approval review works again
following the user's limit reset.

Verified in the actual VirtualBox graphical session:
- Hyprland starts through UWSM, with no reported configuration errors.
- HyDE Waybar, Dunst and awww run; upstream wallpaper selection works.
- Kitty starts with the VirtualBox client-rendering workaround exported through
  UWSM, displays kitquenOS and reads the active HyDE theme for its greeting.
- Zsh starts without the earlier history/plugin warnings. Oh My Zsh and its
  missing zsh-256color plugin were added; upstream license files remain present.
- Caskaydia Cove, JetBrains Mono, Mononoki and Maple Mono fonts are installed.
- HyDE Fast animations report enabled. Their smoothness needs further checking.
- The numbered bar shows workspaces 1–6. Workspace 6 holds the icon desktop,
  with file-manager, terminal and settings shortcuts. Super+D switches to it.
- The icon desktop is transparent without blurring the wallpaper. It reads the
  real Desktop folder and watches file changes. Offscreen Qt checks passed for
  file listing, file-open dispatch, app shortcuts, folder creation and rejection
  of folder names that escape the Desktop directory. Full mouse-flow checks remain.
- Breeze cursor size 24 is configured. Reference styling uses upstream
  evening_sky.png, rounded islands, thin borders and translucent terminals.

Source components are under apps/kitos-desktop and config/hyde. These changes
are not yet integrated into a rebuilt, validated full-HyDE ISO.

Pinned HyDE revision: fa2fd57afc7203b1b5653d3271f3a57ea3873f97.
Corrected LF archive SHA256:
b8709fd1192d1397228ed02e828b55f5fd60f77cc073d045413944ef846c8aae.
Oh My Zsh revision: 964ddf789b022b6958b27d02d7fa54f552de21e9.
zsh-256color revision: 559fee48bb74b75cec8b9887f8f3e046f01d5d8f.

Remaining work:
1. Package the full environment and assets with portable paths for fresh users,
   preserving upstream licenses and excluding test credentials/history.
2. Finish desktop icon interaction checks and test session restart/login.
3. Build a fresh ISO and repeat installation, reboot and networking checks.
   First-boot IPv4 on the previous candidate required reconnecting the network
   device; this remains unresolved.
4. Update private GitHub sources and final release documentation.

Candidates 1–3 are older images. The approved installer appearance is unchanged.
The new kitquenOS MOTD replacement has not yet been tested in a rebuilt installation.
