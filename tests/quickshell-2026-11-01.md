# Quickshell and icon desktop validation

Test guest: `Testinging`. Original `KitOS-Test` left untouched.
Restore point: `before-quickshell-frost`, UUID
`cd801df7-b54f-41d8-a7aa-6318ec2f4767`.

## Verified

- Installed Quickshell 0.3.2 using a complete Arch package update. Guest rebooted
  into Linux 7.2.14 and Hyprland 0.57.0.
- Rebuilt hyprbars against the updated installed headers, using upstream plugin
  commit `d2427d4d15b36df40468f5a58bbd67cdba19835d`. Plugin loads successfully;
  Hyprland reports no configuration errors.
- Actual SDDM login with Frost theme succeeds for the existing account. The
  account, password authentication and session selection are retained.
- Quickshell user service starts automatically after login. One widget layer is
  present on workspace 2 and zero on workspace 1. Icons, Start and dock remain.
- CPU and memory figures are read from `/proc`; media data uses playerctl.
- Hyprlock initially failed when taking a GPU screenshot under VirtualBox.
  A file-backed background plus `disable_screencopy = true` resolves it.
  A lock remained active and PAM authenticated a normal password unlock.
  Removed the obsolete `general:grace` setting.
- Qt interaction tests pass for Ctrl selection, rectangular left-drag selection,
  moved icon position restoration and repeated refresh without duplicate files.
  Existing application-search/Trash/power action tests still pass.

## Evidence

Local evidence is under `work/logs/`: `frost-login-ready.png`,
`quickshell-widgets-boot.png`, `frost-lock-final.png`.
Test scripts: `work/test-icon-layout.py` and `work/test-home-update.py`.

## Scope and limitations

This is an initial KitOS Quickshell widget layer inspired by DarkShadowShell,
not its complete settings/dashboard/notification suite. The existing HyDE
animations and KitOS two-workspace workflow remain in place.
No ISO was rebuilt and nothing was published to GitHub in this task.
VirtualBox showed an intermittent CPU soft-lockup during the earlier update
session; successful reboot, login and lock tests do not establish long-duration
or physical-hardware stability.
