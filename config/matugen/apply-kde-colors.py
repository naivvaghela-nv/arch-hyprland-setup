#!/usr/bin/env python3
"""Merge Matugen's KDE colors without overwriting unrelated KDE preferences."""
from pathlib import Path
import configparser, subprocess, sys
source=Path.home()/'.local/share/color-schemes/Matugen.colors'
p=configparser.ConfigParser(interpolation=None)
p.optionxform=str
try:
    with source.open() as f: p.read_file(f)
    if not p.sections() or any(not (section.startswith('Colors:') or section == 'General') for section in p.sections()):
        raise ValueError('Invalid KDE palette sections')
    for section in p.sections():
        if section == 'General': continue
        for key,value in p.items(section):
            parts=value.split(',')
            if len(parts)!=3 or any(not x.isdigit() or not 0 <= int(x) <= 255 for x in parts):
                raise ValueError('Invalid color '+section+'/'+key)
    for section in p.sections():
        if section == 'General': continue
        for key,value in p.items(section):
            subprocess.run(['kwriteconfig6','--file','kdeglobals','--group',section,'--key',key,value],check=True)
except (OSError, ValueError, configparser.Error, subprocess.CalledProcessError) as e:
    print('Could not apply KDE colors:',e,file=sys.stderr)
    sys.exit(1)
subprocess.run(['gdbus','emit','--session','--object-path','/KGlobalSettings','--signal','org.kde.KGlobalSettings.notifyChange','0','0'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,check=False)

# Notify Dolphin only after the KDE palette has been fully applied.
import os, time
cache = Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache"))) / "dolphin-matugen"
cache.mkdir(parents=True, exist_ok=True)
tmp = cache / ("reload." + str(os.getpid()))
tmp.write_text(str(time.time_ns()))
os.replace(tmp, cache / "reload")
