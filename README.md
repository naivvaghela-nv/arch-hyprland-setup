# Arch Hyprland setup

A customizable Arch Linux and Hyprland desktop with a Waybar calendar, Rofi wallpaper gallery, dynamic Matugen colors, optional HyprGlass refraction and optional mpvpaper video wallpapers.

## Desktop preview

A look at the full setup with wallpaper-matched colors and the optional glass effects. The exact appearance depends on the profile and wallpaper you choose.

**Dolphin and Kitty**

![Dolphin and terminal windows using the wallpaper-matched glass theme](system-preview-images/file_manager-terminal.png)

**Wallpaper gallery and notification center**

![Rofi wallpaper gallery and the SwayNC notification center](system-preview-images/notification-wallpaper_window.png)

**Purple wallpaper and matching desktop colors**

![Purple sunset wallpaper and matching Waybar](system-preview-images/new-wallpaper.png)

![Purple theme applied to Dolphin and terminal windows](system-preview-images/changed_wallpaper.png)

**Waybar calendar**

![Waybar calendar open over a system monitor](system-preview-images/calendar-task_manager.png)

## Choose your profile

| Profile | Features |
| --- | --- |
| `basic` | Core desktop, fixed colors and still wallpaper gallery; HyprGlass and Hyprland blur disabled |
| `dynamic` | Basic desktop plus Matugen wallpaper colors and still-image transitions |
| `glass` | Dynamic profile plus HyprGlass presets, when a compatible plugin is installed |
| `live` | Glass profile plus mpvpaper videos in the gallery |

The profiles install configurations, **not packages**. The glass and live profiles need their optional programs installed separately, as explained below. If HyprGlass is absent, the desktop runs with normal Hyprland blur. The basic profile disables Hyprland's blur and makes ordinary windows opaque, although app styles may still have transparent colors.

## Compatibility

These configs target **Hyprland 0.57.2 with Lua configuration** on Arch Linux. The original machine uses NVIDIA and a laptop; review `config/hypr/hyprland.lua` for GPU environment variables and monitor settings, and `config/swaync/config.json` for your backlight device. Check the upstream documentation for other versions and GPUs. Always use a full Arch system update when installing packages; do not perform partial upgrades.

## Download only the setup files

A regular clone includes the repository's wallpapers and Git history. For a smaller initial download, use a partial, sparse clone (requires Git and server support):

```sh
git clone --filter=blob:none --sparse https://github.com/naivvaghela-nv/arch-hyprland-setup.git
cd arch-hyprland-setup
git sparse-checkout set config scripts src LICENSES
```

Root files such as this README and `install.py` are included. This skips checkout of the `wallpapers`, preview and `builds` folders and requests their contents only if needed. To get the wallpaper collection later, run `git sparse-checkout add wallpapers`. The repository retains its existing files and history.

## Dependencies

Start with a working Hyprland session. All profiles use Hyprland, Waybar, Kitty, Rofi, SwayNC, Hyprlock, awww, Python, Pillow, ImageMagick, libnotify, GTK 3 and gtk-layer-shell. The animated calendar also requires a C compiler and pkg-config. `Super+E` opens Dolphin; install Dolphin if you want that shortcut. The font is JetBrainsMono Nerd Font.

Dynamic, glass and live also require **Matugen 4.x**. The live profile additionally needs **FFmpeg** and **mpvpaper** on `PATH`. Install these from sources appropriate for your Arch system; check package availability before installing. The SwayNC controls use PipeWire/WirePlumber, NetworkManager, `rfkill`, `brightnessctl` and a polkit agent. Screenshot shortcuts use `grim`, `slurp` and `wl-clipboard`; the power menu uses `wlogout`.

HyprGlass needs a build that matches your exact Hyprland and library versions. Follow the [upstream HyprGlass build instructions](https://github.com/hyprnux/hyprglass), then install its compatible plugin to `~/.local/lib/hyprglass/hyprglass-local.so`. Rebuild it after relevant updates. The tracked binary in `builds/` was built for the original machine and is **not automatically installed**.

For live wallpapers, install [mpvpaper](https://github.com/GhostNaN/mpvpaper) from a trusted package or build it from source. Ensure `command -v mpvpaper` returns its location, and keep `mpvpaper-holder` alongside it if your build uses it. The `builds/` files are examples from the original machine, not portable binaries. FFmpeg extracts a video frame for Matugen colors; playback is muted and configured to pause for fullscreen windows when supported by the compositor.

## Install a profile

First inspect the target files. Preview the chosen profile without writing:

```sh
./install.py --profile basic --dry-run
```

Then run `./install.py` to choose interactively, or select directly:

```sh
./install.py --profile live
```

The installer lists each file, asks for confirmation, backs up every existing file it will overwrite to a timestamped `~/.desktop-profile-backup-*` directory, then copies the selected configs. It leaves unrelated files in place and does not install packages, launch apps, or reload your desktop. Use `--yes` only for a reviewed noninteractive install. Restart or reload your Hyprland session after reviewing the installed configuration. Changing profiles does not uninstall previously installed software or delete old configuration files; restart the session when switching away from an active glass plugin.

To restore overwritten files, copy the relevant files from the printed backup directory into `~/.config/` with their directory structure. Files that did not previously exist are not included in the backup and can be removed manually if desired.

## Wallpaper and controls

Put still images in `~/Pictures/wallpapers/`, then press **Super + W**. Select a color group and a thumbnail; Escape returns from a group to the list. The live profile also lists MP4, WebM, MKV, MOV and M4V videos under **Live wallpapers** and their detected color groups. The gallery caches thumbnails; the live profile also caches extracted frames. Basic uses fixed theme colors; other profiles generate colors with Matugen.

| Action | Control |
| --- | --- |
| Wallpaper gallery | `Super + W` |
| App launcher | `Super + R` |
| Terminal | `Super + Enter` |
| Dolphin | `Super + E` |
| Calendar | Click the Waybar date |
| Lock | `Super + Shift + L` |

Matugen regenerates files from `~/.config/matugen/templates/` when a wallpaper is selected. The optional `scripts/build-dolphin-helper.sh` adds live KDE palette refreshes; read it first. `shell/` contains optional Zsh and Starship configuration, which the installer does not copy.

## Attribution

Original configuration and scripts are [MIT licensed](LICENSE). Hyprland configuration includes adaptations covered by [its BSD notice](LICENSES/Hyprland-BSD-3-Clause.txt). HyprGlass, mpvpaper, their bundled artifacts and other third-party components retain their upstream licenses. Wallpapers and previews have their own respective rights.
