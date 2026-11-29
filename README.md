# kitquenOS 1.7 Alpha

Custom Arch-based operating system. **Minimal. Sharp. Fast.**

Status: development; do not treat this repository as a tested release until
`docs/TEST-REPORT.md` records a real ISO build and installation test.

kitquenOS builds on Arch Linux and HyDE with its own desktop interface, graphical
installer and visual identity. It pairs a tiled workspace for applications with
an icon desktop, a compact dock and a custom Start menu. kitquenOS adds application
search, Trash access, power controls and tools for managing workspaces and windows.

kitquenOS is designed for x86_64 UEFI computers; VirtualBox is used for development
and testing. The live image uses Plasma for the installation environment, while
the installed system uses the customized HyDE desktop powered by Hyprland.
For upstream credits and kitquenOS changes, see
[HyDE attribution and modifications](docs/HYDE.md).

## Build

Use a dedicated Arch Linux x86_64 machine, 4 CPUs, 8 GiB RAM, 64 GiB disk:

```sh
sudo pacman -Syu --needed archiso base-devel git python pyside6 qt6-svg ttf-dejavu
sudo bash scripts/build.sh
```

Output: `dist/kitquenOS-1.7-alpha-x86_64.iso` and `dist/SHA256SUMS`.
The build copies the installed archiso releng profile into `build/profile`, adds
kitquenOS files, and uses `mkarchiso`. A new build must start in a fresh checkout or
with a new build directory. See [build notes](docs/BUILD.md).

## Live USB with saved changes

Writing the ISO in raw image mode replaces the partition table on the selected
USB drive. Back up that drive and double-check the target before flashing.

For persistent Live, boot the ISO in UEFI mode with a separate writable ext4
partition labeled `KITQUEN-LIVE` attached. Use a spare drive prepared for this
purpose. Formatting that partition erases its existing files. At the boot menu,
choose **KitquenOS Live (keep changes)**. Archiso writes the Live filesystem
changes, including files in the home folder and desktop settings, to that
partition. Shut down normally before disconnecting it. The standard
**KitquenOS Live** entry uses a temporary session.

Back up important files before updating the ISO. Treat each ISO build as a
separate Live system and copy your documents into the new session. The persistence
partition is unencrypted. [Archiso boot parameters](https://github.com/archlinux/mkinitcpio-archiso/blob/master/docs/README.bootparams)

## Install

Boot the ISO in UEFI mode and open **Zainstaluj kitquenOS**. Select a completely empty
disk (at least 32 GiB), enter the account details and type the exact device path.
The installer creates a 1 GiB EFI partition and an ext4 system partition. It blocks
disks with partitions or recognizable data signatures. This first implementation
does not support dual boot, encryption, existing partitions or BIOS installation.

The live account is `live`, with no password. It exists only in the Live session.
Installed users receive the password entered during installation; root is locked.
The release image does not contain development SSH keys.

## Desktop

The [desktop dotfiles](docs/DOTFILES.md) contain the Hyprland layout, Quickshell
panels and animations, and the neutral Qt color scheme used by kitquenOS.

Hyprland shortcuts: Super+Enter terminal, Super+D icon desktop, Super+E files,
Super+Space search, Super+U Center, Super+Shift+W widget editing,
Ctrl+Shift+Escape Task Manager, Super+1 applications, Super+2 icon desktop.
The Quickshell interface includes a configurable top bar, Start menu, quick
settings and movable widgets. Settings and desktop controls support Polish and
English. See [desktop interface notes](docs/QUICKSHELL.md).
**Kitquen Store For Linux** provides KDE Discover with Flatpak and Flathub;
see [store information](docs/STORE.md).
`kitfetch` prints actual uptime, shell, desktop and terminal data.

Update the installed system with `sudo pacman -Syu`. Arch Linux is a rolling
release: read Arch news before major upgrades and maintain backups.

Original scripts and configuration use GPL-3.0-or-later. Third-party packages
retain their own licenses. The supplied kitquenOS logo is not relicensed by this repo.
