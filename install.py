#!/usr/bin/env python3
"""Install a selected desktop profile without installing packages or starting apps."""
import argparse
from datetime import datetime
from pathlib import Path
import re
import shutil
import sys

ROOT = Path(__file__).resolve().parent
PROFILES = {
    'basic': 'Static colors, still wallpapers, Hyprlock',
    'dynamic': 'Matugen colors and Hyprlock',
    'glass': 'Matugen, HyprGlass and optional DeckLock',
    'live': 'Glass profile with DeckLock support and mpvpaper videos',
}
ADVANCED = ('glass', 'live')
BASE = ('hypr', 'waybar', 'rofi', 'kitty', 'swaync', 'wlogout',
        'gtk-3.0', 'gtk-4.0', 'fontconfig', 'fastfetch', 'dolphinrc', 'starship.toml')

STATIC_SCRIPT = '''#!/bin/bash
# Still wallpapers with the profile's fixed colors.
wallpaper="${1:-$(cat "$HOME/.config/hypr/.last-wallpaper" 2>/dev/null)}"
[ -f "$wallpaper" ] || { echo "Choose a readable wallpaper first" >&2; exit 1; }
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/wallpaper-theme.lock"
flock 9 || exit 1
awww img "$wallpaper" --transition-type any --transition-duration 1.6 \\
    --transition-fps 60 --transition-bezier 0.42,0,0.58,1 || exit 1
python3 "$HOME/.config/hypr/lock-image.py" "$wallpaper" ||
    notify-send "Lock screen" "Could not refresh the lock wallpaper."
printf '%s\\n' "$wallpaper" > "$HOME/.config/hypr/.last-wallpaper"
'''

def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f'Expected one matching config section: {old[:60]!r}')
    return text.replace(old, new, 1)

def render(relative, content, profile):
    text = content.decode('utf-8')
    if profile not in ADVANCED and str(relative) in ('hypr/hyprland.lua', 'wlogout/layout'):
        text = replace_once(text, '~/.config/hypr/lock-screen.sh', 'hyprlock --grace 0')
    if str(relative) == 'hypr/hyprland.lua' and profile in ('basic', 'dynamic'):
        start = text.index('-- Quiet glass by default across applications and desktop surfaces.')
        end = text.index('-- A fine, wallpaper-colored outline like the Waybar edge.', start)
        text = text[:start] + '-- HyprGlass is disabled for this profile.\n\n' + text[end:]
        if profile == 'basic':
            text = replace_once(text, 'active_opacity = 0.94,', 'active_opacity = 1.0,')
            text = replace_once(text, 'inactive_opacity = 0.92,', 'inactive_opacity = 1.0,')
            text = replace_once(text, 'blur = {\n            enabled = true,', 'blur = {\n            enabled = false,')
    if str(relative) == 'rofi/wallpaper-gallery.py' and profile != 'live':
        text = replace_once(text, 'video_formats = {".mp4", ".webm", ".mkv", ".mov", ".m4v"}', 'video_formats = set()')
    if str(relative) == 'hypr/apply-theme.sh':
        if profile == 'basic':
            text = STATIC_SCRIPT
        else:
            text = replace_once(text, 'mpvpaper="$HOME/.local/bin/mpvpaper"', 'mpvpaper="$(command -v mpvpaper 2>/dev/null || true)"\n[ -z "$mpvpaper" ] || mpvpaper="$(readlink -f "$mpvpaper")"')
            if profile != 'live':
                text = replace_once(text, 'THEME_IMAGE="$WALLPAPER"', 'if $is_video; then notify-send "Wallpaper" "Video wallpapers require the live profile."; exit 1; fi\nTHEME_IMAGE="$WALLPAPER"')
    if str(relative) == 'matugen/config.toml':
        text, count = re.subn(r'\n\[templates\.walker\]\n.*?(?=\n\[templates\.)', '\n', text, count=1, flags=re.S)
        if count != 1:
            raise ValueError('Walker template block not found')
        if profile not in ADVANCED:
            text, count = re.subn(r'\n\[templates\.decklock\]\n.*?(?=\n\[|\Z)', '\n', text, flags=re.S)
            if count != 1:
                raise ValueError('DeckLock template block not found')
    return text.encode('utf-8')

def source_files(profile):
    names = BASE + (() if profile == 'basic' else ('matugen',))
    if profile in ADVANCED:
        names += ('decklock',)
    for name in names:
        src = ROOT / 'config' / name
        if not src.exists():
            raise FileNotFoundError(src)
        if src.is_file():
            yield src
        else:
            for path in sorted(path for path in src.rglob('*') if path.is_file()):
                if profile not in ADVANCED and path.name in ('lock-screen.sh', 'decklock.css'):
                    continue
                yield path

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--profile', choices=PROFILES)
    p.add_argument('--home', type=Path, default=Path.home(), help='target home directory (useful for testing)')
    p.add_argument('--dry-run', action='store_true', help='show files without writing')
    p.add_argument('--yes', action='store_true', help='install without interactive confirmation')
    a = p.parse_args()
    profile = a.profile
    if not profile:
        if not sys.stdin.isatty():
            p.error('choose --profile when running without a terminal')
        for i, (name, description) in enumerate(PROFILES.items(), 1):
            print(f'{i}. {name}: {description}')
        selection = input('Choose a profile [1-4]: ').strip()
        if selection not in ('1', '2', '3', '4'):
            p.error('invalid profile')
        profile = list(PROFILES)[int(selection)-1]
    home = a.home.expanduser().resolve()
    config = home / '.config'
    files = []
    for src in source_files(profile):
        rel = src.relative_to(ROOT / 'config')
        content = render(rel, src.read_bytes(), profile)
        files.append((src, rel, content))
    print(f'Profile: {profile} — {PROFILES[profile]}')
    print(f'Target: {config} ({len(files)} files)')
    for _, rel, _ in files:
        print(f'  {rel}')
    print('No packages are installed by this program. See README for dependencies.')
    if profile in ADVANCED:
        print('Optional DeckLock is experimental. Test its preview and authentication. Keep Hyprlock installed.')
        print('HyprGlass must be built separately for the target Hyprland version; otherwise it will be skipped.')
    if profile == 'live':
        print('mpvpaper must be installed separately and available in PATH.')
    if a.dry_run:
        return 0
    if not a.yes:
        if not sys.stdin.isatty() or input('Back up overwritten files and install? [y/N] ').strip().lower() not in ('y', 'yes'):
            print('Cancelled.'); return 1
    for _, rel, _ in files:
        dest = config / rel
        if dest.is_symlink() or (dest.exists() and not dest.is_file()):
            raise RuntimeError(f'Refusing to overwrite non-regular file: {dest}')
        for parent in dest.parents:
            if parent == home:
                break
            if parent.is_symlink():
                raise RuntimeError(f'Refusing to write through symlinked directory: {parent}')
    stamp = datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    backup = home / ('.desktop-profile-backup-' + stamp)
    for _, rel, _ in files:
        dest = config / rel
        if dest.exists() or dest.is_symlink():
            saved = backup / rel
            saved.parent.mkdir(parents=True, exist_ok=True)
            if dest.is_dir() and not dest.is_symlink():
                raise RuntimeError(f'Expected a file, found directory: {dest}')
            if dest.is_symlink():
                saved.symlink_to(dest.readlink())
            else:
                shutil.copy2(dest, saved)
    # Preflight destinations before writing; replace symlinks themselves, not their targets.
    for src, rel, content in files:
        dest = config / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        if dest.is_symlink():
            raise RuntimeError(f'Refusing to overwrite symlink: {dest}; backup: {backup}')
        dest.write_bytes(content)
        dest.chmod(src.stat().st_mode & 0o777)
    (home / 'Pictures/wallpapers').mkdir(parents=True, exist_ok=True)
    if profile != 'basic':
        (home / '.local/share/color-schemes').mkdir(parents=True, exist_ok=True)
    print(f'Installed {profile}. Backup of overwritten files: {backup if backup.exists() else "not needed"}')
    print('Review hardware settings and reload Hyprland in the target session yourself.')
    return 0

if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, RuntimeError, ValueError) as e:
        print(f'Install failed: {e}', file=sys.stderr)
        sys.exit(1)
