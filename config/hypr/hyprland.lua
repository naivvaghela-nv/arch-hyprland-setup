-- Includes adaptations of Hyprland example configuration; see LICENSES/Hyprland-BSD-3-Clause.txt.
-- Hyprland 0.57.2
-- Migrated from the original configuration

local home = os.getenv("HOME")
local config = home .. "/.config/hypr/"
local terminal = "kitty"
local menu = "rofi -show drun"
local mod = "SUPER"

-- NVIDIA environment

hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "nouveau")
hl.env("WLR_NO_HARDWARE_CURSORS", "1")
hl.env("__GL_GSYNC_ALLOWED", "0")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")

-- Dynamic Matugen colours
-- Read the existing colors.conf without changing Matugen

local colors = {
    primary = "b2c5ffff",
    secondary = "c0c6ddff",
    inactive = "45464fff",
    shadow = "121318cc",
}

local file = io.open(config .. "colors.conf", "r")

if file then
    for line in file:lines() do
        local key, value = line:match(
            "^%s*%$([%w_]+)%s*=%s*rgba%((%x+)%)"
        )
        if key and colors[key] and #value == 8 then
            colors[key] = value
        end
    end
    file:close()
end

local function rgba(value)
    return "rgba(" .. value .. ")"
end

local shadow = tonumber(
    colors.shadow:sub(7, 8) ..
    colors.shadow:sub(1, 6), 16
)

-- Quiet glass by default across applications and desktop surfaces.
local glass_path = home .. "/.local/lib/hyprglass/hyprglass-local.so"
local glass_file = io.open(glass_path, "r")
if glass_file then
    glass_file:close()
    hl.plugin.load(glass_path)
end
if hl.plugin.hyprglass then
    local hg = hl.plugin.hyprglass
    hg.config({
        enabled = true,
        default_preset = "quiet_glass",
        skip_opaque_windows = true,
        subsurfaces = { enabled = true, preset = "quiet_glass" },
        layers = {
            enabled = true,
            preset = "quiet_glass",
            mask_threshold = 0.05,
            popups = { enabled = true },
        },
    })
    -- Include desktop surfaces, while keeping wallpaper and lock surfaces intact.
    hg.layer("*")
    hg.layer("awww-daemon", { exclude = true })
    hg.layer("mpvpaper", { exclude = true })
    hg.layer("hyprlock", { exclude = true })
    hg.layer("swaylock", { exclude = true })
    hg.layer("hyprpicker", { exclude = true })
    hg.preset("waybar_glass", {
        inherits = "pomme",
        edge_height = 28,
        edge_thickness_px = 13,
        refraction_strength = 1.1,
        fresnel_reflection = 0.35,
        noise_strength = 0.04,
    })
    hg.layer("waybar", {
        preset = "waybar_glass",
        shape = { radius = -1 },
    })

    -- Follow each panel's visible rounded shape, including calendar movement.
    hg.preset("panel_glass", {
        inherits = "pomme",
        edge_height = 28,
        edge_thickness_px = 14,
        refraction_strength = 1.1,
        fresnel_reflection = 0.35,
        noise_strength = 0.04,
    })
    -- Waybar-style refraction with restrained highlights for Rofi and Kitty.
    hg.preset("quiet_glass", {
        inherits = "waybar_glass",
        specular_strength = 0.12,
        bevel_strength = 0.20,
        fresnel_strength = 0.05,
    })
    hg.layer("rofi", {
        preset = "quiet_glass",
        mask_mode = "contour",
        mask_threshold = 0.10,
    })
    hg.preset("terminal_glass", {
        inherits = "quiet_glass",
        blur_strength = 1.5,
    })
    hg.layer("swaync-control-center", {
        preset = "quiet_glass",
        mask_mode = "contour",
        mask_threshold = 0.15,
    })
    hg.layer("swaync-notification-window", {
        preset = "quiet_glass",
        mask_mode = "contour",
        mask_threshold = 0.15,
    })
    -- Alpha masking tracks the reveal without contour's 30 Hz outline limit.
    hg.layer("waybar-calendar", {
        preset = "quiet_glass",
        mask_mode = "alpha",
        mask_threshold = 0.02,
        shape = { radius = 18 },
    })
end

-- Keep Kitty using its readability-tuned glass preset.
hl.window_rule({
    match = { class = "^kitty$" },
    tag = "+hyprglass_enabled",
})
hl.window_rule({
    match = { class = "^kitty$" },
    tag = "+hyprglass_preset_terminal_glass",
})

-- A fine, wallpaper-colored outline like the Waybar edge.
hl.window_rule({
    match = { class = "^kitty$" },
    border_size = 1,
    border_color = rgba(colors.primary:sub(1, 6) .. "52"),
})

-- Monitor

hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = 1,
})

-- Autostart

hl.on("hyprland.start", function()
    hl.exec_cmd("pgrep -x awww-daemon >/dev/null || awww-daemon")
    hl.exec_cmd("pgrep -x swaync >/dev/null || swaync")
    hl.exec_cmd("pgrep -x waybar >/dev/null || waybar")

    hl.exec_cmd([[
        sleep 1
        if [ -r ~/.config/hypr/.last-wallpaper ]; then
            ~/.config/hypr/apply-theme.sh
        fi
    ]])
end)

-- Appearance

hl.config({
    general = {
        gaps_in = 5,
        gaps_out = 10,
        border_size = 1,
        resize_on_border = true,
        layout = "dwindle",

        col = {
            active_border = rgba(colors.primary:sub(1, 6) .. "52"),
            inactive_border = rgba(colors.inactive:sub(1, 6) .. "52"),
        },
    },

    decoration = {
        rounding = 10,
        active_opacity = 0.94,
        inactive_opacity = 0.92,
        fullscreen_opacity = 1.0,

        blur = {
            enabled = true,
            size = 6,
            passes = 3,
            vibrancy = 0.2,
            new_optimizations = true,
        },

        shadow = {
            enabled = true,
            range = 15,
            render_power = 3,
            color = shadow,
        },
    },

    animations = {
        enabled = true,
    },

    input = {
        kb_layout = "us",
        follow_mouse = 1,
        touchpad = {
            natural_scroll = true,
        },
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        disable_hyprland_logo = true,
    },
})

-- Animation curves

hl.curve("smoothOut", {
    type = "bezier",
    points = {{0.36, 0}, {0.66, -0.56}},
})

hl.curve("smoothIn", {
    type = "bezier",
    points = {{0.25, 1}, {0.5, 1}},
})

hl.curve("overshot", {
    type = "bezier",
    points = {{0.05, 0.9}, {0.1, 1.05}},
})

-- Animations

hl.animation({
    leaf = "windows",
    enabled = true,
    speed = 5,
    bezier = "overshot",
    style = "slide",
})

hl.animation({
    leaf = "windowsOut",
    enabled = true,
    speed = 4,
    bezier = "smoothOut",
    style = "slide",
})

hl.animation({
    leaf = "border",
    enabled = true,
    speed = 10,
    bezier = "default",
})

hl.animation({
    leaf = "fade",
    enabled = true,
    speed = 7,
    bezier = "smoothIn",
})

hl.animation({
    leaf = "workspaces",
    enabled = true,
    speed = 6,
    bezier = "overshot",
    style = "slidevert",
})

-- Notification and logout blur

hl.layer_rule({
    match = { namespace = "swaync-control-center" },
    blur = true,
    ignore_alpha = 0.3,
})

hl.layer_rule({
    match = { namespace = "swaync-notification-window" },
    blur = true,
    ignore_alpha = 0.5,
})

hl.layer_rule({
    match = { namespace = "logout_dialog" },
    blur = true,
})

-- Frosted wallpaper gallery and Rofi menus
hl.layer_rule({
    match = { namespace = "rofi" },
    blur = true,
    ignore_alpha = 0.1,
})

-- Calendar popover
hl.layer_rule({
    match = { namespace = "waybar-calendar" },
    blur = true,
    ignore_alpha = 0.1,
    no_anim = true,
})

-- Main keyboard shortcuts

hl.bind(mod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + E", hl.dsp.exec_cmd("gtk-launch org.kde.dolphin"))
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + M", hl.dsp.exit())
hl.bind(mod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + W", hl.dsp.exec_cmd("~/.config/rofi/wallpaper-gallery.py"))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({
    mode = "fullscreen",
    action = "toggle",
}))
hl.bind(mod .. " + V", hl.dsp.window.float({
    action = "toggle",
}))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())


-- Window focus

for _, direction in ipairs({
    "left", "right", "up", "down"
}) do
    hl.bind(
        mod .. " + " .. direction,
        hl.dsp.focus({ direction = direction })
    )
end

-- Move windows

hl.bind(mod .. " + SHIFT + H",
    hl.dsp.window.move({ direction = "left" }))

hl.bind(mod .. " + SHIFT + right",
    hl.dsp.window.move({ direction = "right" }))

hl.bind(mod .. " + SHIFT + K",
    hl.dsp.window.move({ direction = "up" }))

hl.bind(mod .. " + SHIFT + J",
    hl.dsp.window.move({ direction = "down" }))

-- Workspaces

for i = 1, 5 do
    hl.bind(
        mod .. " + " .. i,
        hl.dsp.focus({ workspace = i })
    )

    hl.bind(
        mod .. " + SHIFT + " .. i,
        hl.dsp.window.move({
            workspace = i,
            follow = true,
        })
    )
end

-- Mouse bindings

hl.bind(
    mod .. " + mouse:272",
    hl.dsp.window.drag(),
    { mouse = true }
)

hl.bind(
    mod .. " + mouse:273",
    hl.dsp.window.resize(),
    { mouse = true }
)

-- Volume and brightness

hl.bind("XF86AudioRaiseVolume",
    hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"))

hl.bind("XF86AudioLowerVolume",
    hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))

hl.bind("XF86AudioMute",
    hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))

hl.bind("XF86MonBrightnessUp",
    hl.dsp.exec_cmd("brightnessctl set 5%+"))

hl.bind("XF86MonBrightnessDown",
    hl.dsp.exec_cmd("brightnessctl set 5%-"))

-- Power menu and lock screen

hl.bind(mod .. " + Escape", hl.dsp.exec_cmd("wlogout"))
hl.bind(mod .. " + SHIFT + L", hl.dsp.exec_cmd("~/.config/hypr/lock-screen.sh"))

-- Screenshots

hl.bind("Print", hl.dsp.exec_cmd([[
    mkdir -p ~/Pictures/Screenshots &&
    grim ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png &&
    notify-send "Screenshot" "Full screen saved"
]]))

hl.bind("SHIFT + Print", hl.dsp.exec_cmd([[
    mkdir -p ~/Pictures/Screenshots &&
    grim -g "$(slurp)" ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png &&
    notify-send "Screenshot" "Selection saved"
]]))

hl.bind("CTRL + Print", hl.dsp.exec_cmd([[
    grim -g "$(slurp)" - | wl-copy &&
    notify-send "Screenshot" "Selection copied to clipboard"
]]))


require("animations-test")
