# Dock, icon labels and process viewer

Local checks passed:

- Unpinning removes only the saved bar shortcut, preserves its installed desktop
  entry and unrelated preferences, supports an empty bar and re-pinning.
- Desktop Ctrl/rubber-band selection, bounded group movement, position restore,
  refresh and collision repair still pass after enforcing labels below icons.
- Process snapshots parse names containing parentheses, skip exited/inaccessible
  processes, compute resident memory and populate/filter the graphical table.
- Polish/English settings still expose all 13 existing pages.

The task manager confirms before sending SIGTERM, restricts ending tasks to the
current user's processes and rechecks process start time to avoid PID reuse.

Driver check: the current source includes graphics/kernel packages and hardware
settings, but no separate driver installation application was found or added.

Runtime checks passed in Testinging:

- Shell loaded the updated QML and the settings pin displayed a standard settings icon.
- After hovering a pinned app, a real guest pointer right-click opened the menu
  below the bar, including Unpin, Replace and Task Manager.
- Clicking Task Manager in that menu launched the graphical process viewer,
  showing 171 real processes and live CPU/RAM readings.
- Qt's offscreen interaction check confirms the tooltip is below its button
  (`y=40`, button height `32`) and a click after hovering still reaches the button.

The VM was left running with Task Manager open for user testing.
