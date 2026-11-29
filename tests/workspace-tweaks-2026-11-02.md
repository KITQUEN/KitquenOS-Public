# Workspace behavior verified in Testinging

- Logo is the first control at the left of the bar, followed by application pins.
- Start panel is anchored below the left corner.
- Clock renders without its glass background outside edit mode.
- Initial behavior: workspace 1 collapsed the bar to a four-pixel activation edge.
- Workspace 2 keeps the bar at its normal 34-pixel height.
- A physical Right-arrow scancode switched empty workspace 1 to workspace 2.
- With a temporary Kitty window open on workspace 1, Right did not switch it.
- After closing only that test window, Left switched empty workspace 1 to 2.
- Hyprland reported no configuration errors. The VM was left running on workspace 2.

The conditional Lua binds use `auto_consuming`: unsuccessful conditions pass the
key through to the focused application, without launching a subprocess in the
compositor callback.

Follow-up: autohide now additionally requires an active application toplevel on
workspace 1. The empty workspace keeps the bar visible. This QML change was
installed and the shell restarted successfully. The follow-up interaction test
was interrupted by VirtualBox guest-control timeouts; do not treat the earlier
empty-workspace collapse check as the current expected behavior.
