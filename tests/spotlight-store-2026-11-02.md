# Spotlight, store and beta identity

- Terminal greeting now displays kitquenOS, with a new compact text mark and
  version 0.1 Beta. Settings, installer and future build identity use the same
  beta version. Existing technical kitos paths remain compatible.
- Quickshell parses the new Spotlight component in the actual Hyprland session.
  The panel uses a 150 ms opacity/scale/translation transition and the existing
  animation preference; search results do not animate individually.
- A native focus test exposed premature dismissal by HyprlandFocusGrab. The
  final panel uses ordinary keyboard focus, Escape and an explicit close button.
- Discover 6.8.2-1 and Flatpak 1:1.18.4-2 were installed in Testinging. The official
  Flathub remote was added, and Discover displayed the application catalogue.
  Its launcher is named Kitquen Store For Linux and selects flatpak-backend.
  No third-party application was installed as part of the test.
- Eight installer guard tests and the PL/EN settings test passed.
- A resumed VirtualBox saved state exhibited broken graphics and guest tools.
  Recovery required restarting the guest. This is not a claim that saved-state
  stability has been fixed. No new ISO was built or installation-tested.
