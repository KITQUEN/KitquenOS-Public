#!/usr/bin/env python3
"""Install the live filesystem on an explicitly confirmed EMPTY UEFI disk.

No shell interpolation; passwords only enter chpasswd on stdin. Never accepts
a disk with partitions, signatures, mounts or less than 32 GiB.
"""
import json, os, pathlib, re, shutil, subprocess, sys

def run(args, **kw):
    print('+ '+ ' '.join(args), flush=True)
    return subprocess.run(args, check=True, **kw)

def disks():
    data=json.loads(subprocess.check_output(['lsblk','--json','--bytes','--output','PATH,TYPE,SIZE,MODEL,MOUNTPOINTS,RO,RM']))
    return data['blockdevices']

def validate(request):
    if os.geteuid()!=0: raise ValueError('Installer must run as root.')
    if not pathlib.Path('/sys/firmware/efi').exists(): raise ValueError('Uruchom ISO w trybie UEFI.')
    if 'archisobasedir=' not in pathlib.Path('/proc/cmdline').read_text(): raise ValueError('Instalator działa wyłącznie w sesji Live.')
    user=request.get('username',''); hostname=request.get('hostname','')
    if not re.fullmatch(r'[a-z][a-z0-9_-]{0,30}',user) or user in ('root','live'): raise ValueError('Nieprawidłowa nazwa użytkownika.')
    if not re.fullmatch(r'[a-z][a-z0-9-]{0,62}',hostname): raise ValueError('Nieprawidłowa nazwa komputera.')
    password=request.get('password','')
    if len(password)<8 or any(c in password for c in '\r\n\x00'): raise ValueError('Hasło musi mieć co najmniej 8 znaków i nie może zawierać nowej linii.')
    disk=request.get('disk','')
    if request.get('confirmation')!=disk: raise ValueError('Brak dokładnego potwierdzenia dysku.')
    matches=[d for d in disks() if d['path']==disk and d['type']=='disk']
    if len(matches)!=1: raise ValueError('Nie znaleziono dysku.')
    d=matches[0]
    if d.get('ro') or d.get('children') or any(d.get('mountpoints') or []) or int(d['size'])<32*1024**3:
        raise ValueError('Wymagany pusty, niezamontowany dysk o pojemności co najmniej 32 GiB.')
    sig=json.loads(subprocess.check_output(['wipefs','--json',disk]))
    if sig.get('signatures'): raise ValueError('Dysk zawiera sygnatury danych. Instalacja została zablokowana.')
    return disk,user,hostname,password

def install(request):
    disk,user,hostname,password=validate(request)
    source=pathlib.Path('/run/archiso/airootfs')
    if not (source/'usr').is_dir(): raise ValueError('Nie znaleziono bazowego systemu Live.')
    target=pathlib.Path('/mnt/kitos-target')
    target.mkdir(parents=True,exist_ok=True)
    if any(target.iterdir()) or os.path.ismount(target): raise ValueError('Katalog docelowy jest zajęty.')
    sep='p' if disk[-1].isdigit() else ''
    esp=f'{disk}{sep}1'; root=f'{disk}{sep}2'
    run(['sgdisk','--clear','--new=1:0:+1G','--typecode=1:ef00','--new=2:0:0','--typecode=2:8300',disk])
    run(['udevadm','settle'])
    run(['mkfs.fat','-F','32','-n','KITOS_EFI',esp])
    run(['mkfs.ext4','-F','-L','kitquenOS',root])
    run(['mount',root,str(target)])
    try:
        (target/'boot').mkdir(); run(['mount',esp,str(target/'boot')])
        run(['rsync','-aHAX','--numeric-ids','--info=progress2',str(source)+'/',str(target)+'/'])
        def write(name,text):
            p=target/name; p.parent.mkdir(parents=True,exist_ok=True)
            if p.is_symlink(): p.unlink()
            p.write_text(text)
        def remove(name):
            p=target/name
            if p.is_symlink() or p.is_file(): p.unlink()
        for name in ['etc/mkinitcpio.conf.d/archiso.conf','etc/systemd/system/getty@tty1.service.d/autologin.conf','etc/systemd/system/sshd.service','etc/systemd/system/multi-user.target.wants/sshd.service','etc/sudoers.d/10-kitos-live','etc/sddm.conf.d/10-live.conf','etc/systemd/system/multi-user.target.wants/kitos-live.service','etc/systemd/system/multi-user.target.wants/pacman-init.service','etc/systemd/system/multi-user.target.wants/choose-mirror.service','etc/systemd/system/etc-pacman.d-gnupg.mount','root/.automated_script.sh','root/.zlogin']:
            remove(name)
        # The immutable live source has no login sessions or temporary SSH keys.
        for p in (target/'etc/ssh').glob('ssh_host_*'): p.unlink()
        write('etc/hostname',hostname+'\n')
        write('etc/motd','Witaj w kitquenOS 1.7 Alpha.\n')
        write('etc/locale.conf','LANG=pl_PL.UTF-8\n')
        write('etc/vconsole.conf','KEYMAP=pl\n')
        write('etc/mkinitcpio.conf','HOOKS=(base systemd autodetect microcode modconf kms keyboard sd-vconsole block filesystems fsck)\n')
        for preset in (target/'etc/mkinitcpio.d').glob('*.preset'): preset.unlink()
        kernels=list((target/'usr/lib/modules').glob('*/vmlinuz'))
        if len(kernels)!=1: raise ValueError('Nie znaleziono jednoznacznego jądra systemu.')
        shutil.copyfile(kernels[0],target/'boot/vmlinuz-linux')
        write('etc/mkinitcpio.d/linux.preset',"ALL_config='/etc/mkinitcpio.conf'\nALL_kver='/boot/vmlinuz-linux'\nPRESETS=('default')\ndefault_image='/boot/initramfs-linux.img'\n")
        write('etc/machine-id','')
        write('etc/sudoers.d/10-wheel','%wheel ALL=(ALL:ALL) ALL\n'); (target/'etc/sudoers.d/10-wheel').chmod(0o440)
        with (target/'etc/fstab').open('w') as f: run(['genfstab','-U',str(target)],stdout=f)
        run(['arch-chroot',str(target),'useradd','-m','-G','wheel,video,audio','-s','/bin/zsh',user])
        if (target/'usr/local/bin/kitos-user-init').is_file():
            run(['arch-chroot',str(target),'/usr/local/bin/kitos-user-init','/home/'+user])
        run(['arch-chroot',str(target),'chpasswd'],input=f'{user}:{password}\n',text=True)
        run(['arch-chroot',str(target),'passwd','-l','root'])
        run(['arch-chroot',str(target),'locale-gen'])
        run(['arch-chroot',str(target),'pacman-key','--init'])
        run(['arch-chroot',str(target),'pacman-key','--populate','archlinux'])
        run(['arch-chroot',str(target),'systemctl','enable','NetworkManager','sddm','systemd-timesyncd'])
        subprocess.run(['arch-chroot',str(target),'systemctl','disable','systemd-networkd','systemd-resolved','sshd'],check=False)
        write('etc/resolv.conf','# Managed by NetworkManager\n')
        remove('etc/polkit-1/rules.d/49-kitos-live.rules')
        run(['arch-chroot',str(target),'mkinitcpio','-P'])
        run(['arch-chroot',str(target),'bootctl','--esp-path=/boot','install'])
        uuid=subprocess.check_output(['blkid','-s','UUID','-o','value',root],text=True).strip()
        write('boot/loader/entries/kitos.conf',f'title kitquenOS 1.7 Alpha\nlinux /vmlinuz-linux\ninitrd /initramfs-linux.img\noptions root=UUID={uuid} rw quiet\n')
        write('boot/loader/loader.conf','default kitos.conf\ntimeout 3\neditor no\n')
        run(['sync'])
        print('KITOS_INSTALL_OK',flush=True)
    finally:
        subprocess.run(['umount','-R',str(target)],check=False)

if __name__=='__main__':
    try: install(json.load(sys.stdin))
    except Exception as e: print('BŁĄD: '+str(e),flush=True); sys.exit(1)
