#!/usr/bin/env python3
"""Small, privacy-conscious Hyprlock status labels."""
import html
import shutil
import subprocess
import sys

def run(*args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=1.5, check=True).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""

def clean(value, maximum):
    value = " ".join(value.split())
    if len(value) > maximum:
        value = value[:maximum - 1] + "…"
    return html.escape(value)

mode = sys.argv[1] if len(sys.argv) > 1 else ""
if mode == "title":
    print(clean(run("playerctl", "metadata", "--format", "{{title}}"), 22) or "Nothing playing")
elif mode == "artist":
    print(clean(run("playerctl", "metadata", "--format", "{{artist}}"), 24) or "Your music appears here")
elif mode == "play":
    print("" if run("playerctl", "status") == "Playing" else "")
elif mode == "notifications":
    count = run("swaync-client", "--count")
    print("󰂚  " + (count + (" notification" if count == "1" else " notifications") if count.isdecimal() else "Unavailable"))
