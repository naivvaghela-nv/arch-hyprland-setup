#!/bin/bash
# Usage: apply-theme.sh /path/to/wallpaper.jpg
# If no argument given, uses the last set wallpaper

WALLPAPER="${1:-$(cat ~/.config/hypr/.last-wallpaper 2>/dev/null)}"
if [ -z "$WALLPAPER" ]; then
    echo "No wallpaper specified"
    exit 1
fi

# Serialize wallpaper and palette updates so rapid selections apply in order.
exec 9>"${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/wallpaper-theme.lock"
if ! flock 9; then
    notify-send "Wallpaper" "Could not lock the theme update."
    exit 1
fi

if [ ! -f "$WALLPAPER" ] || [ ! -r "$WALLPAPER" ]; then
    notify-send "Wallpaper" "The selected image cannot be read."
    exit 1
fi

# AWWW's random-origin circular reveal, with a smooth ease-in and ease-out.
if ! awww img "$WALLPAPER" --transition-type any --transition-duration 1.6 \
    --transition-fps 165 --transition-bezier 0.42,0,0.58,1; then
    notify-send "Wallpaper" "The wallpaper could not be applied."
    exit 1
fi

# Remember only a wallpaper that AWWW accepted.
printf '%s\n' "$WALLPAPER" > ~/.config/hypr/.last-wallpaper

# Start the palette update while the reveal is in progress.
sleep 0.65

# Generate colors with Matugen and run the configured application hooks.
if ! matugen image "$WALLPAPER" --mode dark --source-color-index 0; then
    notify-send "Wallpaper" "The wallpaper changed, but theme generation failed."
    exit 1
fi

# Reload Hyprland itself (picks up colors.conf, hyprlock.conf changes)
hyprctl reload

# Reload kitty's colors live
kitty @ set-colors --all --configured ~/.config/kitty/kitty.conf