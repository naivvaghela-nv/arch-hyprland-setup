#!/bin/sh
# Prefer the Wayland locker, with Hyprlock available if startup fails.
config="$HOME/.config/decklock/config.toml"
locker=$(command -v decklock) || locker="$HOME/.local/bin/decklock"
if [ ! -e "$HOME/.config/hypr/use-hyprlock" ] && [ -x "$locker" ] && [ -r "$config" ] && [ -n "$WAYLAND_DISPLAY" ] &&
   [ -s "$HOME/.config/hypr/lock-wallpaper.jpg" ] &&
   "$locker" --config "$config" --check-config >/dev/null; then
    GDK_BACKEND=wayland "$locker" --config "$config" --lock && exit 0
fi
exec hyprlock --grace 0
