# Kitquen Store For Linux

The store is a branded launcher for KDE Discover, using its Flatpak backend and
Flathub. KDE's About information, authors and license remain available in the
application. Discover is not original kitquenOS code.

Open it from the application search or the Updates page in Settings. On first
launch, the wrapper adds the official Flathub remote for the current user if
no Flathub remote exists. A working internet connection is required.
Applications are installed only after the user selects Install in Discover.
Arch system updates continue through pacman; the launcher does not enable
Discover's PackageKit backend for native Arch packages.

Upstream: https://apps.kde.org/discover/
Flatpak setup: https://flathub.org/en/setup/Arch
