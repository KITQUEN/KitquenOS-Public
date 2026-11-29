# kitquenOS validation

## 1.7 Alpha public Live image

- Booted the final image in VirtualBox using UEFI and opened the Plasma desktop.
- Selected **KitquenOS Live (keep changes)** and verified that Archiso mounted
  the writable ext4 volume labeled `KITQUEN-LIVE`.
- Created a file on the desktop and changed a Dolphin setting. After a clean
  reboot into the same Live entry, both values matched.
- Ran 14 automated tests successfully.
- Physical USB boot and a clean full installation were not retested on this image.

ISO SHA-256: `3ce3ba576d463f57b8797b635dc04a5622e948cf715a613240204a26d18c8a63`.

## Earlier development checks

- [x] VirtualBox 7.2.10 accessible.
- [x] Dedicated build VM and new 64 GiB disk created.
- [x] Official Arch ISO downloaded; SHA-256 matches Arch Linux publication.
- [x] Arch Linux installer boots in UEFI VirtualBox.
- [x] Build environment installed and boots from its virtual disk.
- [x] First kitquenOS ISO built; second candidate with fixes is building.
- [x] First candidate Live graphical session boots in UEFI VirtualBox.
- [ ] Hyprland rendering separately verified.
- [x] KDE Plasma fallback rendering; initial wallpaper requires the new first-login fix.
- [x] Kitty and dynamic kitfetch in Hyprland with VirtualBox client software rendering.
- [ ] Network, DNS, audio and settings.
- [ ] Graphical installer on a second empty virtual disk.
- [ ] Installed system boots without ISO.
- [ ] User login and reboot.
- [ ] Update check.
- [ ] Private GitHub repository and release v1.0.

Passing Plasma is not evidence of passing Hyprland.

## 2026-10-14 development checks

First ISO SHA-256: `b7d0922e91d01b882e041d26aa530ebc93ee5e79c90c3da94944d443e8338c86`.
Live UEFI boot reached Plasma in about 2m12s on the initial 30-port SATA VM.
NetworkManager connected and DNS resolved archlinux.org.
The immutable installer source is mounted at `/run/archiso/airootfs`.

The Live session was patched for development tests (these are not claims about
the unmodified first ISO): Hyprland 0.56 accepted the Lua configuration and HyDE
Fast animations; the island-style Waybar rendered, Super+Enter opened Kitty,
and Super+S opened the eight-page settings app.  VirtualBox accelerated Wayland clients failed with invalid
buffer errors. Kitty works with `LIBGL_ALWAYS_SOFTWARE=1`; the wallpaper works
with swaybg. The configuration now selects these workarounds on VirtualBox.
Hyprpaper remains the default outside VirtualBox; physical GPU testing is pending.

Eight installer guard tests pass. Installation, installed-system boot and release
publication are still pending. A failing systemd-loop unit for the optical drive
was observed in the first Live image and remains under investigation.
