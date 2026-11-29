#!/usr/bin/env python3
"""Overlay an audited desktop-only seed on a fresh Archiso profile."""
import json,os,pathlib,shutil,subprocess
root=pathlib.Path(__file__).resolve().parents[1]
seed=pathlib.Path(os.environ['KITOS_DESKTOP_SEED']).resolve()
profile=root/'build/profile'; fs=profile/'airootfs'
assert (seed/'etc/skel/.local/share/hypr/hyde.lua').is_file()
assert (seed/'opt/kitos/python_env/bin/python').exists()
# Only generated profile content is replaced. Never copy a user account tree.
skel=fs/'etc/skel'
assert skel.resolve().is_relative_to(profile.resolve())
shutil.rmtree(skel)
for name in ['etc/skel','opt/kitos','usr/lib/kitos']:
    shutil.copytree(seed/name,fs/name,symlinks=True,dirs_exist_ok=True)
if plugin := os.environ.get('KITOS_HYPRBARS'):
    shutil.copyfile(plugin, fs/'usr/lib/kitos/hyprbars.so')
    (fs/'usr/lib/kitos/hyprbars.so').chmod(0o755)
preferences=skel/'.config/kitos/preferences.json'
preferences.parent.mkdir(parents=True,exist_ok=True)
try: values=json.loads(preferences.read_text())
except (OSError,ValueError): values={}
values.update(unified_shell=True,home_on_login=True)
preferences.write_text(json.dumps(values,ensure_ascii=False))
for name in ['workspace','launch','add-app','window-action','spotlight','user-init']:
    dest=fs/'usr/local/bin'/('kitos-'+name)
    dest.write_bytes((root/'scripts'/name).read_bytes().replace(b'\r\n',b'\n')); dest.chmod(0o755)
dest=fs/'usr/local/bin/kitos-desktop'
dest.write_bytes((root/'apps/kitos-desktop/main.py').read_bytes().replace(b'\r\n',b'\n')); dest.chmod(0o755)
lua=(root/'config/hyde/kitos.lua').read_text().replace('hyprpm reload && hyprctl reload','hyprctl plugin load /usr/lib/kitos/hyprbars.so && hyprctl reload')
(skel/'.config/hypr/kitos.lua').write_text(lua)
entry = skel/'.config/hypr/hyprland.lua'
# Older desktop seeds force software EGL inside the compositor, conflicting
# with the VMSVGA DRM renderer during some logins.
entry.write_text(''.join(line for line in entry.read_text().splitlines(keepends=True)
                         if 'LIBGL_ALWAYS_SOFTWARE' not in line))
vbox_env = skel/'.config/uwsm/env-hyprland.d/90-kitos-vbox.sh'
vbox_env.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(root/'config/hyde/90-kitos-vbox.sh', vbox_env)
palette = skel/'.config/hypr/lua_state/colors.lua'
palette.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(root/'config/hyde/colors.lua', palette)
(skel/'.config/hypr/hyprlock.conf').write_text('source = /usr/share/kitos/hyprlock.conf\n')
(skel/'.config/hypr/hypridle.conf').write_text((root/'config/hyprland/hypridle.conf').read_text())
for name in ['layouts/kitos.jsonc','config.jsonc']:
    (skel/'.config/waybar'/name).write_text((root/'config/hyde/waybar-layout.jsonc').read_text())
(skel/'.config/waybar/user-style.css').write_text((root/'config/hyde/waybar-user.css').read_text())
(fs/'usr/share/kitos/spotlight.rasi').write_text((root/'config/hyde/spotlight.rasi').read_text())
# Installed users default to HyDE; keep the approved Plasma live installer.
(fs/'etc/sddm.conf.d/30-installed-desktop.conf').write_text('[Users]\nRememberLastSession=true\n')
state=fs/'var/lib/sddm'; state.mkdir(parents=True,exist_ok=True)
(state/'state.conf').write_text('[Last]\nSession=/usr/share/wayland-sessions/hyprland-uwsm.desktop\n')
definition=profile/'profiledef.sh'
with definition.open('a') as f:
    for path in sorted(fs.rglob('*')):
        if path.is_file() and not path.is_symlink() and path.stat().st_mode & 0o111:
            f.write('\nfile_permissions["/'+str(path.relative_to(fs))+'"]="0:0:755"\n')
    f.write('\nfile_permissions["/var/lib/sddm"]="0:0:755"\nfile_permissions["/var/lib/sddm/state.conf"]="0:0:644"\n')
tmpfiles = fs/'etc/tmpfiles.d'
tmpfiles.mkdir(parents=True, exist_ok=True)
(tmpfiles/'kitos-sddm.conf').write_text('z /var/lib/sddm 0750 sddm sddm -\nz /var/lib/sddm/state.conf 0644 sddm sddm -\n')
print('Full desktop seed integrated')
