# Build and reproducibility

The initial build host is a dedicated VirtualBox VM (`KitOS-Build`) with UEFI,
4 virtual CPUs, 8192 MiB RAM, VMSVGA, 128 MiB VRAM and a new dynamic 64 GiB VDI.
The host source ISO is Arch Linux 2026.10.01, obtained from the official mirror:
https://fastly.mirror.pkgbuild.com/iso/2026.10.01/archlinux-2026.10.01-x86_64.iso

Verified SHA-256:
`684ded26c63240ff4a41e8c25ee84ea6da233f557364821f13d12c2b0a9059a5`

Current package repositories are rolling. The source repository reproduces the
build procedure, but does not promise byte-identical outputs against future
repositories. `dist/builder-packages.txt`, the image package list and build log
record the versions used. For long-term reproduction, retain the package cache
and a matching Arch Linux Archive snapshot, and verify its package signatures.

The build creates `kitos-release` with makepkg as the unprivileged `nobody`
account and installs it through a temporary local pacman repository. The package
owns the kitquenOS desktop files, settings application, identity and update hook.
The builder repository is temporary. See [KitquenOS updates](UPDATES.md) for
signing and configuring an update repository.

When using the desktop seed, set `KITOS_HYPRBARS` to a Hyprbars library compiled
against the exact Hyprland package selected for the image. Verify that the
installed compositor loads the plugin after a clean login.

For VirtualBox use a SATA controller with two ports (disk and optical drive).
The default 30-port controller substantially delayed the tested Live boot.
Use VMSVGA with 128 MiB of video memory and 3D acceleration for Hyprland. The
VMSVGA configuration with acceleration off produced an intermittent black desktop
after login in the VirtualBox test. The Plasma session is available in the greeter.
In VirtualBox Hyprland uses the VMSVGA renderer while Quickshell uses software
OpenGL. The wallpaper launcher uses awww when available and falls back to swaybg.

The builder must not have the user's physical disks attached. NAT is sufficient.
Development SSH port forwarding is bound to 127.0.0.1. SSH keys are kept outside
the source repository and are not copied into the ISO.

The custom installer copies the immutable live root, creates an installed-system
initramfs and systemd-boot configuration, and removes live autologin privileges.
It is deliberately limited to empty disks. Calamares is not packaged in the
official repositories used for this build; this repository uses its own small
PySide6 installer instead of relying on an unaudited AUR binary.
