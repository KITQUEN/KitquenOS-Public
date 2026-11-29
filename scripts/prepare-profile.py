#!/usr/bin/env python3
import pathlib, shutil, sys, re
root=pathlib.Path(__file__).resolve().parents[1]
profile=root/'build/profile'
if profile.exists(): raise SystemExit('Profile already exists. Use a fresh build directory; keep logs of previous builds.')
shutil.copytree('/usr/share/archiso/configs/releng',profile,symlinks=True)
fs=profile/'airootfs'
def write(name,text,mode=0o644):
    p=fs/name.lstrip('/'); p.parent.mkdir(parents=True,exist_ok=True)
    if p.is_symlink(): p.unlink()
    p.write_text(text); p.chmod(mode)
def copy(src,dest,mode=0o644):
    p=fs/dest.lstrip('/'); p.parent.mkdir(parents=True,exist_ok=True); shutil.copyfile(root/src,p); p.chmod(mode)
def link(name,target):
    p=fs/name.lstrip('/'); p.parent.mkdir(parents=True,exist_ok=True)
    if p.exists() or p.is_symlink(): p.unlink()
    p.symlink_to(target)

packages=set((profile/'packages.x86_64').read_text().splitlines())
# The graphical desktop uses PipeWire and NetworkManager.
packages.discard('pulseaudio'); packages.discard('wireless_tools'); packages.discard('virtualbox-guest-utils-nox')
packages.discard('grml-zsh-config')
packages.update((root/'archiso/packages.extra').read_text().splitlines())
(profile/'packages.x86_64').write_text('\n'.join(sorted(x for x in packages if x and not x.startswith('#')))+'\n')
definition=(profile/'profiledef.sh').read_text()
definition=re.sub(r'^iso_name=.*$', 'iso_name="kitquenOS"', definition, flags=re.M)
definition=re.sub(r'^iso_label=.*$', 'iso_label="KITQUEN_17_ALPHA"', definition, flags=re.M)
definition=re.sub(r'^iso_version=.*$', 'iso_version="1.7-alpha"', definition, flags=re.M)
definition=re.sub(r'^iso_publisher=.*$', 'iso_publisher="kitquenOS"', definition, flags=re.M)
definition=re.sub(r'^iso_application=.*$', 'iso_application="kitquenOS 1.7 Alpha Live and Installer"', definition, flags=re.M)
definition=re.sub(r'^airootfs_image_tool_options=.*$', "airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')",definition,flags=re.M)
for src,dest in [('scripts/kitfetch','usr/local/bin/kitfetch'),('scripts/live-setup','usr/local/bin/kitos-live-setup'),('apps/kitos-settings/main.py','usr/local/bin/kitos-settings'),('installer/main.py','usr/local/bin/kitos-installer'),('installer/backend.py','usr/local/lib/kitos/installer-backend')]:
    copy(src,dest,0o755); definition+=f'\nfile_permissions["/{dest}"]="0:0:755"\n'
(profile/'profiledef.sh').write_text(definition)
copy('apps/kitos_i18n.py','usr/local/bin/kitos_i18n.py')
copy('scripts/store','usr/local/bin/kitos-store',0o755)
definition+='\nfile_permissions["/usr/local/bin/kitos-store"]="0:0:755"\n'
copy('config/applications/org.kde.discover.desktop','usr/local/share/applications/org.kde.discover.desktop')
copy('apps/kitos-task-manager/main.py','usr/local/bin/kitos-task-manager',0o755)
definition+='\nfile_permissions["/usr/local/bin/kitos-task-manager"]="0:0:755"\n'
write('usr/share/applications/kitos-task-manager.desktop','[Desktop Entry]\nType=Application\nName=Menedżer zadań kitquenOS\nName[en]=kitquenOS Task Manager\nExec=kitos-task-manager\nIcon=utilities-system-monitor\nTerminal=false\nCategories=System;Monitor;\n')
copy('scripts/shell','usr/local/bin/kitos-shell',0o755)
copy('scripts/shell-status','usr/local/lib/kitos/shell-status',0o755)
shutil.copytree(root/'config/quickshell/kitos',fs/'usr/share/kitos/quickshell',dirs_exist_ok=True)
for helper in ['home','shell-action','session-wallpaper','spotlight-files']:
    copy('scripts/'+helper,'usr/local/bin/kitos-'+helper,0o755)
    definition+='\nfile_permissions["/usr/local/bin/kitos-'+helper+'"]="0:0:755"\n'
copy('scripts/shell-audio','usr/local/lib/kitos/shell-audio',0o755)
definition+='\nfile_permissions["/usr/local/lib/kitos/shell-audio"]="0:0:755"\n'
copy('assets/wallpapers/kitos-blossom.png','usr/share/backgrounds/kitos/kitos-blossom.png')
copy('assets/wallpapers/kitos-coast.png','usr/share/backgrounds/kitos/kitos-coast.png')
copy('config/systemd/kitos-shell.service','usr/lib/systemd/user/kitos-shell.service')
copy('config/hyde/empty-workspace-arrows.lua','usr/share/kitos/empty-workspace-arrows.lua')
copy('config/hyprlock/kitos.conf','usr/share/kitos/hyprlock.conf')
copy('config/hyprlock/swaylock.conf','usr/share/kitos/swaylock.conf')
copy('config/hyprland/hypridle.conf','usr/share/kitos/hypridle.conf')
copy('scripts/lock','usr/local/bin/kitos-lock',0o755)
definition+='\nfile_permissions["/usr/local/bin/kitos-lock"]="0:0:755"\n'
definition+='\nfile_permissions["/usr/local/bin/kitos-shell"]="0:0:755"\nfile_permissions["/usr/local/lib/kitos/shell-status"]="0:0:755"\n'
copy('scripts/desktop-setup','usr/local/bin/kitos-desktop-setup',0o755)
copy('apps/kitos-desktop/main.py','usr/local/bin/kitos-desktop',0o755)
for helper in ['workspace', 'add-app', 'launch', 'window-action', 'spotlight', 'app-window']:
    copy('scripts/'+helper, 'usr/local/bin/kitos-'+helper, 0o755)
    definition+='\nfile_permissions["/usr/local/bin/kitos-'+helper+'"]="0:0:755"\n'
copy('assets/logos/KitOS_logo_dock.png','usr/share/kitos/logo-dock.png')
copy('config/hyde/spotlight.rasi','usr/share/kitos/spotlight.rasi')
definition+='\nfile_permissions["/usr/local/bin/kitos-desktop"]="0:0:755"\n'
copy('scripts/wallpaper','usr/local/bin/kitos-wallpaper',0o755)
definition+='\nfile_permissions["/usr/local/bin/kitos-wallpaper"]="0:0:755"\n'
definition+='\nfile_permissions["/usr/local/bin/kitos-desktop-setup"]="0:0:755"\n'
write('etc/xdg/autostart/kitos-desktop.desktop','[Desktop Entry]\nType=Application\nName=kitquenOS desktop setup\nExec=/usr/local/bin/kitos-desktop-setup\nOnlyShowIn=KDE;\nX-KDE-autostart-phase=2\nNoDisplay=true\n')
copy('LICENSES/HyDE-GPL-3.0.txt','usr/share/licenses/kitos/HyDE-GPL-3.0.txt')
copy('docs/HYDE.md','usr/share/doc/kitos/HYDE.md')
for name in ['hyprland','waybar','kitty','fastfetch','rofi','swaync']:
    dest='hypr' if name=='hyprland' else name
    shutil.copytree(root/'config'/name,fs/'etc/skel/.config'/dest,dirs_exist_ok=True)
copy('config/zshrc','etc/skel/.zshrc')
write('etc/skel/.config/hypr/input.conf','# User keyboard overrides\n')
write('etc/skel/.config/hypr/monitors.conf','# User display overrides\n')
write('etc/skel/.config/hypr/input.lua','-- User keyboard overrides\n')
write('etc/skel/.config/hypr/monitors.lua','-- User display overrides\n')
with (fs/'etc/skel/.config/hypr/hyprland.conf').open('a') as f: f.write('\nsource = ~/.config/hypr/input.conf\nsource = ~/.config/hypr/monitors.conf\n')
copy('assets/logos/KitOS_logo_oryginal.png','usr/share/kitos/logo.png')
copy('assets/wallpapers/kit-dark.png','usr/share/backgrounds/kitos/kit-dark.png')
copy('assets/logos/KitOS_logo_oryginal.png','usr/share/pixmaps/kitos.png')
logo=(root/'scripts/kitfetch').read_text().split("LOGO = '''",1)[1].split("'''",1)[0]
write('usr/share/kitos/ascii.txt',logo+'\n')
write('etc/locale.gen','en_US.UTF-8 UTF-8\npl_PL.UTF-8 UTF-8\n')
write('etc/locale.conf','LANG=pl_PL.UTF-8\n')
write('etc/vconsole.conf','KEYMAP=pl\n')
write('etc/hostname','kitos\n')
link('etc/localtime','/usr/share/zoneinfo/Europe/Warsaw')
write('usr/lib/kitos/os-release','NAME="kitquenOS"\nPRETTY_NAME="kitquenOS 1.7 Alpha"\nID=kitos\nID_LIKE=arch\nVERSION="1.7 Alpha"\nVERSION_ID="1.7"\nBUILD_ID=rolling\nHOME_URL="https://archlinux.org/"\nDOCUMENTATION_URL="https://wiki.archlinux.org/"\nLOGO=kitos\n')
# Run after filesystem package updates to preserve branding and its Arch lineage.
write('usr/local/bin/kitos-release-update','#!/bin/sh\nset -e\ninstall -m644 /usr/lib/kitos/os-release /etc/os-release.kitos\nmv -f /etc/os-release.kitos /etc/os-release\n',0o755)
definition+='\nfile_permissions["/usr/local/bin/kitos-release-update"]="0:0:755"\n'
(profile/'profiledef.sh').write_text(definition)
write('etc/pacman.d/hooks/zz-kitos-release.hook','[Trigger]\nOperation = Install\nOperation = Upgrade\nType = Package\nTarget = filesystem\n\n[Action]\nDescription = Applying kitquenOS identity...\nWhen = PostTransaction\nExec = /usr/local/bin/kitos-release-update\n')
write('etc/skel/.config/kdeglobals','[General]\nColorScheme=KitquenNeutral\nName=kitquenOS\n[Icons]\nTheme=Papirus-Dark\n[KDE]\nwidgetStyle=Breeze\n'+(root/'config/kde/KitquenNeutral.colors').read_text())
write('etc/skel/.config/gtk-3.0/settings.ini','[Settings]\ngtk-theme-name=Breeze-Dark\ngtk-icon-theme-name=Papirus-Dark\ngtk-font-name=DejaVu Sans 10\ngtk-application-prefer-dark-theme=1\n')
write('etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc','[Containments][1]\nactivityId=\nformfactor=0\nimmutability=1\nlastScreen=0\nlocation=0\nplugin=org.kde.plasma.folder\nwallpaperplugin=org.kde.image\n\n[Containments][1][Wallpaper][org.kde.image][General]\nImage=file:///usr/share/backgrounds/kitos/kitos-coast.png\n')
write('etc/systemd/system/kitos-live.service','[Unit]\nDescription=Prepare kitquenOS live session\nBefore=display-manager.service\nConditionKernelCommandLine=archisobasedir\n[Service]\nType=oneshot\nExecStart=/usr/local/bin/kitos-live-setup\nRemainAfterExit=yes\n[Install]\nWantedBy=multi-user.target\n')
link('etc/systemd/system/multi-user.target.wants/kitos-live.service','/etc/systemd/system/kitos-live.service')
for unit in ['NetworkManager','sddm','systemd-timesyncd','vboxservice']:
    link(f'etc/systemd/system/multi-user.target.wants/{unit}.service',f'/usr/lib/systemd/system/{unit}.service')
link('etc/systemd/system/display-manager.service','/usr/lib/systemd/system/sddm.service')
link('etc/systemd/system/default.target','/usr/lib/systemd/system/graphical.target')
# Avoid competing network managers and unsolicited SSH in the distributable ISO.
for name in ['systemd-networkd','systemd-resolved','sshd']:
    for p in (fs/'etc/systemd/system').rglob(name+'.service'):
        if p.is_symlink(): p.unlink()
for name in ['systemd-networkd.socket','systemd-networkd-wait-online.service','dbus-org.freedesktop.network1.service','dbus-org.freedesktop.resolve1.service']:
    for p in (fs/'etc/systemd/system').rglob(name):
        if p.is_symlink(): p.unlink()
write('etc/resolv.conf','# Managed by NetworkManager\n')
write('etc/NetworkManager/conf.d/20-kitos.conf','[main]\ndhcp=internal\n')
write('etc/sddm.conf.d/10-live.conf','[Autologin]\nUser=live\nSession=plasma.desktop\nRelogin=false\n')
write('etc/sddm.conf.d/20-kitos.conf','[Theme]\nCurrent=kitos\n[General]\nDisplayServer=x11\n')
write('usr/share/sddm/themes/kitos/metadata.desktop','[SddmGreeterTheme]\nName=Kit Dark\nDescription=kitquenOS login\nAuthor=kitquenOS\nType=sddm-theme\nVersion=1.0\nMainScript=Main.qml\nTheme-Id=kitos\nTheme-API=2.0\nQtVersion=6\n')
write('usr/share/sddm/themes/kitos/Main.qml','''import QtQuick
import QtQuick.Controls
Rectangle {
 width: 1280; height: 720; color: "#08080c"
 Image { anchors.fill: parent; source: "/usr/share/backgrounds/kitos/kit-dark.png"; fillMode: Image.PreserveAspectCrop; opacity: 0.45 }
 Column {
  anchors.centerIn: parent; spacing: 16; width: 320
  Image { anchors.horizontalCenter: parent.horizontalCenter; width: 100; height: 100; source: "/usr/share/kitos/logo.png"; fillMode: Image.PreserveAspectFit }
  Label { text: "kitquenOS"; color: "white"; font.pixelSize: 32; anchors.horizontalCenter: parent.horizontalCenter }
  TextField { id: user; width: parent.width; placeholderText: "Użytkownik"; text: userModel.lastUser }
  TextField { id: password; width: parent.width; placeholderText: "Hasło"; echoMode: TextInput.Password; onAccepted: login.clicked() }
  ComboBox { id: sessions; width: parent.width; model: sessionModel; textRole: "name"; currentIndex: sessionModel.lastIndex }
  Button { id: login; width: parent.width; text: "Zaloguj"; onClicked: sddm.login(user.text,password.text,sessions.currentIndex) }
  Label { id: error; color: "#f0a0b0"; width: parent.width; wrapMode: Text.Wrap }
  Row { spacing: 12; Button { text: "Wyłącz"; onClicked: sddm.powerOff() } Button { text: "Uruchom ponownie"; onClicked: sddm.reboot() } }
 }
 Connections { target: sddm; function onLoginFailed() { error.text="Nieprawidłowy użytkownik lub hasło"; password.text="" } }
}
''')
for theme_file in ['Main.qml', 'metadata.desktop']:
    copy('config/sddm/kitos/'+theme_file,'usr/share/sddm/themes/kitos/'+theme_file)
for name,title,comment in [('settings','Ustawienia kitquenOS','Wygląd i ustawienia systemu'),('installer','Zainstaluj kitquenOS','Instalacja kitquenOS na pustym dysku')]:
    icon='preferences-system' if name=='settings' else 'kitos'
    write(f'usr/share/applications/kitos-{name}.desktop',f'[Desktop Entry]\nType=Application\nName={title}\nComment={comment}\nExec=kitos-{name}\nIcon={icon}\nTerminal=false\nCategories=System;Settings;\n')
write('usr/share/polkit-1/actions/org.kitos.install.policy','''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE policyconfig PUBLIC "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN" "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
<policyconfig><action id="org.kitos.install"><description>Install kitquenOS on an empty disk</description><message>Authentication is required to install kitquenOS</message><defaults><allow_any>no</allow_any><allow_inactive>no</allow_inactive><allow_active>auth_admin</allow_active></defaults><annotate key="org.freedesktop.policykit.exec.path">/usr/local/lib/kitos/installer-backend</annotate></action></policyconfig>
''')
write('etc/polkit-1/rules.d/49-kitos-live.rules','''polkit.addRule(function(action, subject) {
 if (action.id == "org.kitos.install" && subject.user == "live" && subject.local && subject.active) return polkit.Result.YES;
});
''')
# Live uses a small Plasma profile. The full HyDE template is reserved for
# installed accounts; copying it at boot exhausts Archiso's RAM overlay.
for name in ['.config/kdeglobals', '.config/gtk-3.0/settings.ini', '.config/plasma-org.kde.plasma.desktop-appletsrc', '.zshrc']:
    dest=fs/'usr/share/kitos/live-skel'/name
    dest.parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(fs/'etc/skel'/name,dest)
for p in (profile/'efiboot').rglob('*.conf'):
    p.write_text(p.read_text().replace('Arch Linux install medium','kitquenOS 1.7 Alpha Live / Installer'))
print(profile)
