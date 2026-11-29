-- kitquenOS 1.0 / Kit Dark — Hyprland 0.56 Lua configuration.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "kde")
-- VirtualBox's accelerated client buffers fail for some Wayland applications.
local product = io.open('/sys/class/dmi/id/product_name', 'r')
if product then
    if product:read('*a'):find('VirtualBox', 1, true) then
        hl.env('LIBGL_ALWAYS_SOFTWARE', '1')
    end
    product:close()
end
hl.config({
    input = { kb_layout = "pl", follow_mouse = 1, touchpad = { natural_scroll = true } },
    general = {
        gaps_in = 4, gaps_out = 10, border_size = 2, layout = "dwindle",
        col = { active_border = "rgba(a7aacbee)", inactive_border = "rgba(53586cbb)" },
    },
    decoration = {
        rounding = 9, active_opacity = 1.0, inactive_opacity = 0.94,
        blur = { enabled = true, size = 5, passes = 2 },
    },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = { disable_hyprland_logo = true, force_default_wallpaper = 0 },
})
hl.on("hyprland.start", function()
    for _, command in ipairs({
        "waybar", "swaync", "kitos-wallpaper", "hypridle",
        "/usr/lib/polkit-kde-authentication-agent-1", "nm-applet --indicator",
        "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
        "xdg-user-dirs-update",
    }) do hl.exec_cmd(command) end
end)
for key, command in pairs({ RETURN="kitty", D="rofi -show drun", E="thunar", S="kitos-settings", L="kitos-lock" }) do
    hl.bind("SUPER + " .. key, hl.dsp.exec_cmd(command))
end
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + P", hl.dsp.window.pseudo())
hl.bind("SUPER + SHIFT + E", hl.dsp.exit())
for _, direction in ipairs({"left","right","up","down"}) do
    hl.bind("SUPER + " .. direction, hl.dsp.focus({ direction = direction }))
end
for i=1,5 do
    hl.bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked=true, repeating=true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked=true, repeating=true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked=true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set +5%"), { locked=true, repeating=true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked=true, repeating=true })
hl.bind("PRINT", hl.dsp.exec_cmd([[sh -c 'mkdir -p "$HOME/Pictures"; grim -g "$(slurp)" "$HOME/Pictures/kitquenOS-$(date +%s).png"']]))
local config_dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/"
for _, file in ipairs({"animations.lua", "input.lua", "monitors.lua"}) do
    local handle = io.open(config_dir .. file, "r")
    if handle then handle:close(); dofile(config_dir .. file) end
end
