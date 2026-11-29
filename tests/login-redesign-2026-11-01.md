# Account picker and hidden session selection

The local Qt Quick test (`work/test-login-redesign.py` in the working folder)
uses a two-user model and a mock SDDM authentication interface. It passed:

- Default account resolves to its display name.
- Clicking the avatar/name opens the account list.
- Selecting another account updates the username/name and closes the list.
- Username and session fields start hidden; More reveals both.
- Login passes the selected account, password and session index to SDDM.
- Failed authentication clears the password and permits retry.

The changed theme was deployed to Testinging. After a VirtualBox display freeze
and cold start, the real SDDM greeter displayed the account avatar/name and More
link correctly. Signing in as adminix succeeded; the Hyprland session and KitOS
shell started with no Hyprland configuration errors. The fixture additionally
covers two-account selection without creating a system user.
