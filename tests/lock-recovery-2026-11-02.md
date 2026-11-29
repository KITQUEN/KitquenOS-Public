# VirtualBox lock recovery

The reported screen was Hyprland's fail-closed sentinel after its Hyprlock
client exited. The journal showed the Hyprlock client configuring/resizing an
EGL surface. The installed HyDE idle configuration also had an unlock command
that forcibly killed the selected lock process. No coredump established a
single definitive crash cause.

All supported lock entry points now use kitos-lock. VirtualBox selects Swaylock,
which uses Cairo/shared-memory rendering; other hardware retains Hyprlock.
The destructive unlock command was removed from the running user's idle config.
Existing idle timeouts were preserved there. Future profiles use the project's
idle config. PAM authentication and automatic locking remain enabled.

Native tests in Testinging:

- Swaylock took over the crashed-lock state without clearing/unlocking it.
- One deliberately incorrect password was rejected; the lock stayed active.
- Correct password authentication ended the lock normally.
- The same lock processes survived DPMS off/on and a resolution change and return.
- loginctl lock-session triggered the new locker through hypridle.
- A duplicate kitos-lock call did not spawn another Swaylock instance.
- Correct authentication again restored access; one hypridle process remained.
- The temporary test sleep inhibitor was removed and workspace 2 selected.

The backend-selection unit test and the window-task tests passed. The SDDM login
screen was not replaced. No ISO build, physical GPU test or prolonged kernel
suspend/resume endurance test is included in these results.
