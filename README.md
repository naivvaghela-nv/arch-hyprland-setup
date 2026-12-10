# Arch Hyprland setup

A dark, wallpaper-aware Hyprland desktop with a visual wallpaper picker, animated Waybar calendar, frosted glass effects and a matching Dolphin file manager. These are real configurations adapted from a daily-use Arch Linux setup.

## What is included

- **Wallpaper and colors:** `Super + W` opens a Rofi thumbnail gallery. Choose a color theme, pick an image, and awww transitions the wallpaper while Matugen generates a dark palette for the desktop. `Esc` goes back from the gallery to the theme list.
- **Glass:** Hyprland blur and optional [HyprGlass](https://github.com/hyprnux/hyprglass) edge refraction for windows, Waybar, calendar, Rofi and notifications.
- **Calendar:** click the Waybar date to open a compact GTK calendar with smooth entry and exit.
- **Notifications:** SwayNC panel with media, volume, brightness and quick controls.
- **Dolphin:** wallpaper-matched dark colors and an optional helper that refreshes open windows when the palette changes. Image thumbnails stay enabled; folder-content previews are disabled so folder icons match.
- **Other components:** Kitty, Hyprlock, GTK 3/4 colors, Rofi, Walker, Wlogout, Fastfetch and a JetBrainsMono font configuration.

## Compatibility

The original system used Arch Linux, **Hyprland 0.57.2 with Lua configuration**, NVIDIA graphics and a laptop display. The exact installed versions included Waybar 0.16.0, Rofi 2.1.2, SwayNC 0.12.6, awww 0.12.1, Matugen 4.1.0, Dolphin 26.08.3 and Kitty 0.51.1. This is a starting point for other machines, not a tested installer for every GPU or monitor.

Review `config/hypr/hyprland.lua`: its NVIDIA environment variables, monitor scale, opacity and autostart are personal choices. Non-NVIDIA users should remove or adjust the NVIDIA settings. Set the backlight device in `config/swaync/config.json` to a device listed under `/sys/class/backlight/`, or adjust the widget for your hardware. The examples use standard `~/.config`, `~/.local/share` and `~/.cache` locations.

No wallpapers are redistributed here. Add images you have permission to use to `~/Pictures/wallpapers/`. The shareable lock-screen configuration uses a blurred screenshot rather than an author-specific image. Private backups, bookmarks, account data and compiled plugins are deliberately excluded.

## 1. Install dependencies

Start with a current Arch installation and a working Hyprland session. The core components are available from Arch repositories at the time this was prepared:

```sh
sudo pacman -Syu hyprland hyprlock waybar rofi swaync awww matugen \
  kitty dolphin python python-pillow imagemagick gtk3 gtk-layer-shell \
  libnotify kconfig kcolorscheme git base-devel pkgconf xdg-utils \
  ttf-jetbrains-mono-nerd xdg-desktop-portal-hyprland
```

Matugen 4.x is required for the included templates; the original setup used the AUR package `matugen-bin`. Use one Matugen package, not both. Install a matching GTK theme and icons if you want the original look: the settings refer to **Catppuccin Mocha** and **Papirus**. Walker and Wlogout are optional AUR applications; review their build files before installation. The SwayNC controls also use PipeWire/WirePlumber, `pactl`, NetworkManager, `rfkill` and `brightnessctl`; screenshot shortcuts use `grim`, `slurp` and `wl-clipboard`. A polkit authentication agent is needed for actions that request authorization.

Do a full system update when installing packages; avoid partial Arch upgrades. [Hyprland setup documentation](https://wiki.hypr.land/) and the respective projects are authoritative for package and driver details.

## 2. Back up and copy the configuration

Read the files first. The copy below overwrites files with the same names. This example backs up the affected configuration directories and Dolphin settings before copying:

```sh
git clone https://github.com/naivvaghela-nv/arch-hyprland-setup.git
cd arch-hyprland-setup

backup="$HOME/desktop-config-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup" "$HOME/.config" "$HOME/Pictures/wallpapers" \
  "$HOME/.local/share/color-schemes"
for item in hypr waybar rofi matugen kitty swaync walker wlogout \
            gtk-3.0 gtk-4.0 fontconfig fastfetch dolphinrc starship.toml; do
    if [ -e "$HOME/.config/$item" ]; then
        cp -a "$HOME/.config/$item" "$backup/"
    fi
done
printf 'Backup: %s\n' "$backup"
cp -a config/. "$HOME/.config/"
```

Review the monitor, GPU, backlight and autostart settings before restarting Hyprland. Choose your own wallpaper, then apply it from a Hyprland session:

```sh
mkdir -p "$HOME/Pictures/wallpapers"
~/.config/hypr/apply-theme.sh "$HOME/Pictures/wallpapers/your-wallpaper.jpg"
```

The gallery scans that folder recursively and groups images by dominant color; a picture may appear in more than one group. Its thumbnails are cached under `~/.cache/wallpaper-gallery`. The animation and color change require a running `awww-daemon`, which the Hyprland config starts at login.

## 3. Optional: build HyprGlass

Hyprland plugins must match the **exact running Hyprland build**. Follow the [HyprGlass installation and compatibility guide](https://github.com/hyprnux/hyprglass) and use the branch or release for your Hyprland version. On the original 0.57 setup a local build was placed here:

```text
~/.local/lib/hyprglass/hyprglass-local.so
```

For example, after installing HyprGlass build requirements and checking the appropriate upstream branch:

```sh
git clone https://github.com/hyprnux/hyprglass.git
cd hyprglass
git checkout hyprland-0.57
make
install -Dm755 hyprglass.so "$HOME/.local/lib/hyprglass/hyprglass-local.so"
```

Rebuild the plugin when Hyprland changes. If the file is missing, this configuration skips loading it and retains Hyprland's regular blur. Check `hyprctl configerrors` after reloading. This repository does not bundle the plugin or bypass its version checks.

## 4. Optional: live Dolphin colors

The included C++ helper uses the installed Qt 6 and KDE libraries, and is loaded **only when Dolphin is launched via its desktop entry**. It listens for the Matugen hook to finish, then refreshes the open application's palette. Build it after copying the configs:

```sh
./scripts/build-dolphin-helper.sh
xdg-mime default org.kde.dolphin.desktop inode/directory
```

The script refuses to overwrite an existing user Dolphin desktop entry or helper. Back those up and move them aside yourself if you want to use this version. Close all Dolphin windows once and reopen through the application launcher. Plain `dolphin` commands bypass the launcher and therefore the live helper. When selecting a wallpaper, the existing Matugen hook also updates KDE color groups in `~/.config/kdeglobals`; other KDE applications may inherit those colors.

The helper uses `LD_PRELOAD` and Qt/KDE APIs. Test it after system updates; it may need rebuilding when those libraries or Dolphin change. Restore the earlier desktop entry and remove the optional helper configuration if it does not suit your setup.

## Optional: Zsh and Starship

`shell/zshrc` and `shell/zprofile` contain the shell appearance, shortcuts and Starship prompt from this setup, with personal paths removed. Install `zsh`, `starship`, `fastfetch`, `zsh-autosuggestions` and `zsh-syntax-highlighting` if you want those features. Review and back up your existing `~/.zshrc` and `~/.zprofile` before copying these optional files; do not overwrite your shell settings blindly. The included `hacker-mode` command uses the bundled Kitty and Fastfetch profiles.

## Controls and customization

| Action | Control |
| --- | --- |
| Open wallpaper gallery | `Super + W` |
| Open app launcher | `Super + R` |
| Open terminal | `Super + Enter` |
| Open Dolphin | `Super + E` |
| Show calendar | Click the Waybar date |
| Split Dolphin view | `F3` in Dolphin |
| Lock | `Super + Shift + L` |

Edit files under `~/.config/matugen/templates/` to change generated app colors; generated output is replaced next time you change wallpaper. The calendar is built from `calendar.c` on first launch with GTK 3 and gtk-layer-shell. Kitty remote control is enabled in this configuration to support live color changes; review that option if it is not appropriate for your environment.

## Attribution and license

The original configuration and scripts in this repository are available under the [MIT License](LICENSE). `config/hypr/hyprland.lua` includes adaptations of the Hyprland example configuration; its upstream BSD 3-Clause notice is retained in [LICENSES/Hyprland-BSD-3-Clause.txt](LICENSES/Hyprland-BSD-3-Clause.txt).

Built around [Hyprland](https://github.com/hyprwm/Hyprland), [HyprGlass](https://github.com/hyprnux/hyprglass), [Matugen](https://github.com/InioX/matugen), [awww](https://codeberg.org/LGFae/awww), [Waybar](https://github.com/Alexays/Waybar), [Rofi](https://github.com/davatorium/rofi), [SwayNotificationCenter](https://github.com/ErikReider/SwayNotificationCenter), [Dolphin](https://apps.kde.org/dolphin/) and [Catppuccin](https://github.com/catppuccin/catppuccin). Those projects and their separately installed assets retain their own licenses.
