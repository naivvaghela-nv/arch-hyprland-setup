#!/bin/bash
# Apply a still image or video; preserve a still frame as the theme source.
WALLPAPER="${1:-$(cat "$HOME/.config/hypr/.last-wallpaper" 2>/dev/null)}"
[ -n "$WALLPAPER" ] || { echo "No wallpaper specified"; exit 1; }
exec 9>"${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/wallpaper-theme.lock"
flock 9 || { notify-send "Wallpaper" "Could not lock the theme update."; exit 1; }
[ -f "$WALLPAPER" ] && [ -r "$WALLPAPER" ] || { notify-send "Wallpaper" "The selected wallpaper cannot be read."; exit 1; }

runtime="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}"
pidfile="$runtime/wallpaper-mpvpaper.pid"
mpvpaper="$HOME/.local/bin/mpvpaper"
old_pid=""
if [ -r "$pidfile" ]; then
    read -r candidate < "$pidfile"
    if [[ "$candidate" =~ ^[0-9]+$ ]] && [ "$(readlink -f "/proc/$candidate/exe" 2>/dev/null)" = "$mpvpaper" ]; then
        old_pid="$candidate"
    fi
fi

is_video=false
case "${WALLPAPER,,}" in *.mp4|*.webm|*.mkv|*.mov|*.m4v) is_video=true ;; esac
THEME_IMAGE="$WALLPAPER"
if $is_video; then
    if [ ! -x "$mpvpaper" ]; then notify-send "Wallpaper" "mpvpaper is not installed."; exit 1; fi
    cache="${XDG_CACHE_HOME:-$HOME/.cache}/live-wallpaper"
    mkdir -p "$cache" || exit 1
    key=$(printf '%s\0%s\0%s' "$WALLPAPER" "$(stat -c %Y "$WALLPAPER")" "$(stat -c %s "$WALLPAPER")" | sha256sum | cut -d' ' -f1)
    THEME_IMAGE="$cache/$key.png"
    if [ ! -s "$THEME_IMAGE" ]; then
        temp="$cache/$key.$$.png"
        if ! ffmpeg -hide_banner -loglevel error -y -i "$WALLPAPER" -frames:v 1 "$temp"; then
            notify-send "Wallpaper" "Could not extract a frame from the video."
            exit 1
        fi
        mv -f "$temp" "$THEME_IMAGE" || exit 1
    fi
fi

# Keep awww as the still wallpaper and a fallback underneath the video layer.
if ! awww img "$THEME_IMAGE" --transition-type any --transition-duration 1.6 \
    --transition-fps 165 --transition-bezier 0.42,0,0.58,1; then
    notify-send "Wallpaper" "The wallpaper could not be applied."
    exit 1
fi
if $is_video; then
    "$mpvpaper" -l bottom -p -a full -o 'no-audio loop hwdec=auto-safe' ALL "$WALLPAPER" >"$runtime/wallpaper-mpvpaper.log" 2>&1 9>&- &
    new_pid=$!
    sleep 1
    if ! kill -0 "$new_pid" 2>/dev/null; then
        notify-send "Wallpaper" "Video playback failed; a still frame or the previous video remains visible."
        exit 1
    fi
    printf '%s\n' "$new_pid" > "$pidfile"
else
    : > "$pidfile"
fi
if [ -n "$old_pid" ]; then kill "$old_pid" 2>/dev/null || true; fi
printf '%s\n' "$WALLPAPER" > "$HOME/.config/hypr/.last-wallpaper"
python3 "$HOME/.config/hypr/lock-image.py" "$THEME_IMAGE" ||
    notify-send "Lock screen" "Could not refresh the lock wallpaper."
sleep 0.65
if ! matugen image "$THEME_IMAGE" --mode dark --source-color-index 0; then
    notify-send "Wallpaper" "The wallpaper changed, but theme generation failed."
    exit 1
fi
hyprctl reload
kitty @ set-colors --all --configured "$HOME/.config/kitty/kitty.conf"
