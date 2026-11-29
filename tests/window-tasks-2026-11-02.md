# Taskbar minimization and restoration

Three unit tests passed for grouping minimized/unpinned windows, preserving the
original workspace, and restoring an existing window without launching a copy.
The Spotlight filename tests and dock tooltip interaction test also passed.

Native testing in Testinging used two disposable Kitty windows with a unique
class and no user documents. It verified that minimization keeps the process
alive; the task group reports two windows and one minimized window; restoration
keeps the same PID, address, original workspace and floating mode; and repeated
activation minimizes/restores a single window without creating a duplicate.
All test windows were closed and workspace 2 selected at the end.

Terminal close confirmation was disabled only for those test windows. The
ordinary terminal configuration was not changed. A temporary sleep inhibitor
was removed after testing. VirtualBox required a restart during deployment;
these checks do not establish long-term guest stability or ISO compatibility.
