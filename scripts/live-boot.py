#!/usr/bin/env python3
"""Add an opt-in persistent Live entry to the KitquenOS UEFI boot menus."""
from pathlib import Path
import re
import sys

profile = Path(sys.argv[1])
loader = profile / "efiboot/loader/entries"
if loader.is_dir():
    normal = loader / "01-archiso-linux.conf"
    config = normal.read_text(encoding="utf-8")
    normal.write_text(re.sub(r"(?m)^title\s+.*$", "title   KitquenOS Live", config), encoding="utf-8")
    persistent, options = re.subn(r"(?m)^options\s+[^\n]+", r"\g<0> cow_label=KITQUEN-LIVE", config)
    if options != 1:
        raise SystemExit("Unexpected Archiso systemd-boot kernel options")
    (loader / "01-kitquenos-persistent.conf").write_text(
        re.sub(r"(?m)^title\s+.*$", "title   KitquenOS Live (keep changes)", persistent),
        encoding="utf-8",
    )
path = profile / "grub/grub.cfg"
if not path.is_file() and loader.is_dir():
    sys.exit(0)
config = path.read_text(encoding="utf-8")
if "--id 'kitquenos-persistent'" not in config:
    entry = re.search(r"(?m)^menuentry [^\n]*--id 'archlinux' \{\n.*?^\}", config, re.S | re.M)
    if entry is None:
        raise SystemExit("Could not find the normal Archiso GRUB entry")
    original = entry.group()
    lines = original.splitlines()
    lines[0] = 'menuentry "KitquenOS Live (keep changes)" --id \'kitquenos-persistent\' {'
    kernel = [index for index, line in enumerate(lines) if line.lstrip().startswith("linux ")]
    if len(kernel) != 1:
        raise SystemExit("Unexpected Archiso GRUB kernel command")
    lines[kernel[0]] += " cow_label=KITQUEN-LIVE"
    replacement = original.replace("Arch Linux install medium", "KitquenOS Live")
    path.write_text(config[:entry.start()] + replacement + "\n\n" +
                    "\n".join(lines) + config[entry.end():], encoding="utf-8")
