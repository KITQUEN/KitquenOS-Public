#!/usr/bin/env python3
"""Use KitquenOS artwork in the bundled HyDE themes."""
from pathlib import Path
import shutil
import sys

root = Path(sys.argv[1]).resolve()
artwork = root / "usr/share/backgrounds/kitos"
themes = root / "etc/skel/.config/hyde/themes"

if themes.is_symlink():
    raise SystemExit(f"Unexpected theme directory symlink: {themes}")
for theme in themes.iterdir() if themes.is_dir() else ():
    wallpapers = theme / "wallpapers"
    if theme.is_symlink() or wallpapers.is_symlink():
        raise SystemExit(f"Unexpected theme directory symlink: {theme}")
    if not theme.is_dir():
        continue
    if wallpapers.is_dir():
        shutil.rmtree(wallpapers)
    wallpapers.mkdir()
    for name in ("kitos-coast.png", "kitos-blossom.png"):
        shutil.copyfile(artwork / name, wallpapers / name)
    for name in ("wall.awww.png", "wall.hyprlock.png", "wall.set"):
        link = theme / name
        link.unlink(missing_ok=True)
        link.symlink_to("wallpapers/kitos-coast.png")

fallback = root / "etc/skel/.config/hypr/wallpaper.png"
if fallback.exists() or fallback.is_symlink():
    fallback.unlink()
    fallback.symlink_to("/usr/share/backgrounds/kitos/kitos-coast.png")
