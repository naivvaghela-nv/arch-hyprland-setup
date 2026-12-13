#!/usr/bin/env python3
"""Choose an image and apply the existing wallpaper theme."""
from pathlib import Path
import colorsys
import hashlib
import os
import subprocess
import sys

from PIL import Image, UnidentifiedImageError

home = Path.home()
wallpaper_dir = home / "Pictures/wallpapers"
cache_dir = Path(os.environ.get("XDG_CACHE_HOME", home / ".cache")) / "wallpaper-gallery"
theme = home / ".config/rofi/wallpaper-gallery.rasi"
apply_theme = home / ".config/hypr/apply-theme.sh"
supported = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
video_formats = {".mp4", ".webm", ".mkv", ".mov", ".m4v"}


def notify(message):
    subprocess.run(["notify-send", "Wallpaper gallery", message], check=False)


def moods_for_image(thumbnail):
    """Classify visible colors, allowing a wallpaper to appear in several moods."""
    counts = {"Purple & blue": 0, "Green": 0, "Warm": 0, "Neutral": 0}
    try:
        with Image.open(thumbnail) as image:
            image = image.convert("RGB")
            image.thumbnail((48, 48))
            for red, green, blue in image.get_flattened_data():
                hue, saturation, value = colorsys.rgb_to_hsv(red / 255, green / 255, blue / 255)
                if value < 0.09:
                    continue
                if saturation < 0.20:
                    mood = "Neutral"
                elif 0.18 <= hue < 0.47:
                    mood = "Green"
                elif 0.47 <= hue < 0.82:
                    mood = "Purple & blue"
                else:
                    mood = "Warm"
                counts[mood] += 1
    except (OSError, UnidentifiedImageError):
        return {"Neutral"}
    largest = max(counts.values())
    if largest == 0:
        return {"Neutral"}
    return {name for name, count in counts.items() if count >= largest * 0.4 and count > 0}


def main():
    if not wallpaper_dir.is_dir():
        notify(f"Wallpaper folder not found: {wallpaper_dir}")
        return 1
    images = sorted(
        (p for p in wallpaper_dir.rglob("*")
         if p.is_file() and p.suffix.lower() in supported | video_formats
         and "\n" not in str(p) and "\x00" not in str(p) and "\x1f" not in str(p)),
        key=lambda p: str(p.relative_to(wallpaper_dir)).casefold(),
    )
    if not images:
        notify(f"No supported images found in {wallpaper_dir}")
        return 1
    cache_dir.mkdir(parents=True, exist_ok=True)
    entries = []
    for path in images:
        stat = path.stat()
        key = hashlib.sha256(f"{path}\0{stat.st_mtime_ns}\0{stat.st_size}".encode()).hexdigest()
        thumbnail = cache_dir / f"{key}.png"
        if not thumbnail.exists():
            if path.suffix.lower() in video_formats:
                command = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(path),
                           "-frames:v", "1", "-vf", "scale=300:180:force_original_aspect_ratio=increase,crop=300:180", str(thumbnail)]
            else:
                command = ["magick", str(path) + "[0]", "-auto-orient", "-thumbnail", "300x180^",
                           "-gravity", "center", "-extent", "300x180", str(thumbnail)]
            result = subprocess.run(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if result.returncode:
                if path.suffix.lower() in video_formats:
                    continue
                thumbnail = path
        entries.append((path, thumbnail, moods_for_image(thumbnail)))

    groups = {"All wallpapers": entries}
    live = [entry for entry in entries if entry[0].suffix.lower() in video_formats]
    if live:
        groups["Live wallpapers"] = live
    for name in ("Purple & blue", "Green", "Warm", "Neutral"):
        group = [entry for entry in entries if name in entry[2]]
        if group:
            groups[name] = group
    while True:
        names = list(groups)
        mood_rows = "".join(f"{name}  ({len(groups[name])})\n" for name in names)
        mood_menu = subprocess.run(
            ["rofi", "-dmenu", "-i", "-no-show-icons", "-format", "i", "-no-custom", "-p", "Theme",
             "-theme", str(theme), "-theme-str",
             "window { width: 480px; } listview { columns: 1; lines: 6; } "
             "element { children: [ element-text ]; orientation: horizontal; padding: 12px; } "
             "element-text { horizontal-align: 0.0; } entry { placeholder: \"Choose a theme\"; }"],
            input=mood_rows.encode(), stdout=subprocess.PIPE,
        )
        if mood_menu.returncode:
            return 0
        try:
            mood_index = int(mood_menu.stdout.strip())
            if not 0 <= mood_index < len(names):
                raise ValueError("invalid mood")
        except ValueError:
            notify("Could not read the selected theme")
            return 1
        selected_mood = names[mood_index]
        entries = groups[selected_mood]
        rows = []
        for path, thumbnail, _ in entries:
            label = ("▶ " if path.suffix.lower() in video_formats else "") + str(path.relative_to(wallpaper_dir))
            rows.append(f"{label}\0icon\x1f{thumbnail}\n")
        result = subprocess.run(
            ["rofi", "-dmenu", "-i", "-show-icons", "-format", "i", "-no-custom",
             "-p", selected_mood, "-theme", str(theme)],
            input="".join(rows).encode(), stdout=subprocess.PIPE,
        )
        if result.returncode:
            continue
        try:
            index = int(result.stdout.strip())
            if not 0 <= index < len(entries):
                raise ValueError("invalid selection")
        except ValueError:
            notify("Could not read the selected wallpaper")
            return 1
        return subprocess.run([str(apply_theme), str(entries[index][0])]).returncode


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, subprocess.SubprocessError) as error:
        notify(str(error))
        sys.exit(1)
