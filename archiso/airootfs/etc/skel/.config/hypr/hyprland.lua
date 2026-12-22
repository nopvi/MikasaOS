-- Hyprland 0.57+ Lua config for MikasaOS.

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("WLR_NO_HARDWARE_CURSORS", "1")
hl.env("LIBVA_DRIVER_NAME", "mesa")

local home = os.getenv("HOME") or "/home/arch"
local wallpaper = home .. "/.config/hypr/assets/wallpaper.jpg"

hl.on("hyprland.start", function()
    hl.exec_cmd("/usr/local/bin/mikasa-firstboot")
    hl.exec_cmd("swaybg -i " .. wallpaper .. " -m fill")
    hl.exec_cmd("waybar")
    hl.exec_cmd("polkit-gnome-authentication-agent-1")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("sudo -n /usr/local/bin/mikasa-waydroid-init || true")
end)

hl.config({
    general = {
        gaps_in     = 6,
        gaps_out    = 12,
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(6ba0ffee)", "rgba(3a7bd5ee)" }, angle = 45 },
            inactive_border = "rgba(1a2b4daa)",
        },
        layout = "dwindle",
    },
    decoration = {
        rounding = 12,
        shadow = {
            enabled      = true,
            range        = 20,
            render_power = 3,
            color        = 0xcc050a14,
        },
        blur = {
            enabled = true,
            size    = 8,
            passes  = 2,
        },
    },
    animations = {
        enabled = true,
    },
    dwindle = {
        preserve_split = true,
    },
    master = {
        new_status = "master",
    },
    misc = {
        vrr                  = 2,
        disable_hyprland_logo = true,
        enable_swallow       = true,
        swallow_regex        = "^(kitty)$",
    },
    input = {
        kb_layout   = "us",
        follow_mouse = 1,
        touchpad = {
            natural_scroll = true,
        },
    },
})

local mainMod = "SUPER"

hl.bind(mainMod .. " + space",  hl.dsp.exec_cmd("wofi --show drun"))
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + Q",      hl.dsp.window.close())
hl.bind(mainMod .. " + E",      hl.dsp.exit())
hl.bind(mainMod .. " + L",      hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mainMod .. " + P",      hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind(mainMod .. " + M",      hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset" }))
hl.bind(mainMod .. " + F",      hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind(mainMod .. " + V",      hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + N",      hl.dsp.exec_cmd("wofi --show drun"))

for i = 1, 6 do
    local ws = tostring(i)
    hl.bind(mainMod .. " + " .. ws,             hl.dsp.focus({ workspace = ws }))
    hl.bind(mainMod .. " + SHIFT + " .. ws,     hl.dsp.window.move({ workspace = ws, follow = true }))
    hl.workspace_rule({ workspace = ws, default_name = ws })
end

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),       { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),      { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl set +10%"),                         { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl set 10%-"),                         { locked = true, repeating = true })

hl.window_rule({
    name  = "mikasa-wofi-float",
    match = { class = "^wofi$" },
    float = true,
})

hl.layer_rule({
    name  = "mikasa-waybar-blur",
    match = { namespace = "^waybar$" },
    blur  = true,
})
