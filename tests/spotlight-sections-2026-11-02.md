# Spotlight application and file sections

- Verified in Testinging: applications appear above a distinct Files heading.
- Searching for settings shows kitquenOS Settings; other Settings-category
  launchers are filtered only in Spotlight. HomeWindow's full application model,
  used by the workspace plus button, is unchanged.
- A temporary text file in the home directory was found by filename and displayed
  in the lower Files section. The test file was removed afterward.
- Two automated tests pass: visible filename search with hidden/symlink exclusion,
  and argument-based file opening confined to the home directory.
- Quickshell loads the configuration. Exclusive keyboard focus while the panel
  is open was checked on the icon desktop; closing releases that focus.
- Guest timing stalls during testing were recovered using VirtualBox pause/resume.
  No data disks were formatted, and no ISO was built.
