#!/usr/bin/env bash
set -euo pipefail
source_file="$HOME/.config/waybar/calendar.c"
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/waybar-calendar"
binary="$cache_dir/calendar"
mkdir -p "$cache_dir"
if [[ ! -x "$binary" || "$source_file" -nt "$binary" ]]; then
    temp_binary="$cache_dir/calendar.$$"
    if ! gcc -std=c11 -O2 -Wall -Wextra "$source_file" -o "$temp_binary" $(pkg-config --cflags --libs gtk+-3.0 gtk-layer-shell-0); then
        notify-send "Calendar" "Could not build the calendar"
        exit 1
    fi
    mv -f "$temp_binary" "$binary"
fi
exec "$binary"
