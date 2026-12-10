#!/usr/bin/env bash
set -euo pipefail
# Compile a Dolphin-scoped helper and create a local desktop entry.
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
lib="${HOME}/.local/lib/dolphin-matugen"
app="${XDG_DATA_HOME:-$HOME/.local/share}/applications/org.kde.dolphin.desktop"
if [[ -e "$app" || -e "$lib/dolphin-palette.so" ]]; then
    printf '%s\n' "Dolphin launcher or helper already exists. Back it up and move it aside before continuing." >&2
    exit 1
fi
mkdir -p "$lib" "$(dirname "$app")"
g++ -shared -fPIC -O2 -std=c++17 "$repo/src/dolphin-palette.cpp" -o "$lib/dolphin-palette.so" \
  -I/usr/include/KF6/KConfig -I/usr/include/KF6/KColorScheme -I/usr/include/KF6/KConfigCore \
  $(pkg-config --cflags --libs Qt6Widgets Qt6Gui Qt6Core) -lKF6ColorScheme -lKF6ConfigCore -ldl
python3 - "$app" "$lib/dolphin-palette.so" <<'PYCODE'
from pathlib import Path
import sys
target, helper = Path(sys.argv[1]), sys.argv[2]
base = Path('/usr/share/applications/org.kde.dolphin.desktop').read_text()
old = 'Exec=dolphin %u'
if base.count(old) != 1:
    raise SystemExit('Unexpected system Dolphin desktop entry; configure it manually.')
argument = ('LD_PRELOAD=' + helper).replace('\\','\\\\').replace('"','\\"').replace('`','\\`').replace('$','\\$')
new = 'Exec=env QT_QPA_PLATFORMTHEME=gtk3 "' + argument + '" /usr/bin/dolphin %u'
target.write_text(base.replace(old,new))
PYCODE
printf '%s\n' 'Dolphin helper built. Close all Dolphin windows and reopen from the app launcher.'
