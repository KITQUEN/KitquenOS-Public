-- kitquenOS overrides: upstream HyDE remains the desktop and theme provider.
-- kitquenOS owns the visible shell; keep compositor services and existing bindings.
hyde.config.start.bar = ''
hyde.config.start.wallpaper = ''
hyde.config.start.notifications = 'swaync'
hyde.config.ui.cursor_theme = 'breeze_cursors'
hyde.config.ui.cursor_size = 24
hl.env('XCURSOR_THEME', 'breeze_cursors')
hl.env('XCURSOR_SIZE', '24')
hl.env('HYPRCURSOR_SIZE', '24')
hl.env('HYDE_LOCKSCREEN', 'kitos-lock')
-- Use the same standard Xcursor in clients and the compositor.
hl.config({cursor={enable_hyprcursor=false}})
hl.exec_cmd('hyprctl setcursor breeze_cursors 24')
hl.config({general={gaps_in=4, gaps_out=8, border_size=2}, decoration={rounding=9, active_opacity=0.90, inactive_opacity=0.85}})
dofile(os.getenv('HOME') .. '/.local/share/hypr/lua/animations/fast.lua')
hl.window_rule({name='kitos_icon_desktop',match={class='org.kitos.desktop'},workspace='2 silent',border_size=0,no_blur=true})
hl.bind('SUPER + D', hl.dsp.exec_cmd('kitos-workspace select 2'), {description='[kitquenOS] Pulpit z ikonami'})
hl.bind('SUPER + 1', hl.dsp.exec_cmd('kitos-workspace select 1'), {description='[kitquenOS] Okna'})
hl.bind('SUPER + 2', hl.dsp.exec_cmd('kitos-workspace select 2'), {description='[kitquenOS] Pulpit'})
for _, key in ipairs({'code:64', 'code:108'}) do
    hl.bind(key, hl.dsp.exec_cmd('kitos-app-window alt-tap'), {
        ignore_mods=true, non_consuming=true, description='[kitquenOS] Dwa razy Alt'
    })
end
hl.bind('SUPER + SPACE', hl.dsp.exec_cmd('kitos-spotlight'), {description='[kitquenOS] Szukaj aplikacji'})
hl.bind('SUPER + U', hl.dsp.exec_cmd('kitos-home'), {description='[kitquenOS] Start'})
hl.bind('SUPER + SHIFT + W', hl.dsp.exec_cmd('quickshell ipc -p /usr/share/kitos/quickshell/main.qml call widgets toggle'), {description='[kitquenOS] Przesuwanie widgetów'})
hl.bind('CTRL + SHIFT + Escape', hl.dsp.exec_cmd('kitos-launch kitos-task-manager'), {description='[kitquenOS] Menedżer zadań'})
dofile('/usr/share/kitos/empty-workspace-arrows.lua')
hl.window_rule({name='kitos_home_float',match={title='^kitquenOS Start$'},float=true})
hl.window_rule({name='kitos_home_border',match={title='^kitquenOS Start$'},border_size=0})
hl.on('hyprland.start', function() hl.exec_cmd('kitos-desktop') end)
hl.on('hyprland.start', function() hl.exec_cmd('kitos-session-wallpaper') end)
hl.on('hyprland.start', function() hl.exec_cmd('kitos-workspace select 2') end)
hl.on('hyprland.start', function() hl.exec_cmd('systemctl --user start kitos-shell.service') end)
hl.bind('SUPER + ALT + L', hl.dsp.exec_cmd('kitos-lock'), {description='[kitquenOS] Zablokuj ekran'})
-- Keep blur affordable in a virtual machine while retaining HyDE animations.
hl.config({decoration={blur={size=3,passes=1}}})
local dmi = io.open('/sys/class/dmi/id/product_name', 'r')
if dmi then
    local machine = dmi:read('*a'); dmi:close()
    if machine:find('VirtualBox') then
        hl.config({cursor={no_hardware_cursors=1}})
        hl.monitor({output='',mode='1600x900@60',position='auto',scale=1})
        hl.config({decoration={active_opacity=1,inactive_opacity=1,blur={enabled=false},shadow={enabled=false}}})
    end
end
hl.config({general={col={active_border='rgba(e7e7ebbb)',inactive_border='rgba(77777b33)'}},decoration={rounding=14}})
-- User preferences from kitquenOS Settings take precedence over the defaults.
local user_settings = os.getenv('HOME') .. '/.config/hypr/kitos-user.lua'
local user_file = io.open(user_settings, 'r')
if user_file then user_file:close(); dofile(user_settings) end
local shortcuts = os.getenv('HOME') .. '/.config/hypr/kitlean-shortcuts.lua'
local shortcut_file = io.open(shortcuts, 'r')
if shortcut_file then shortcut_file:close(); dofile(shortcuts) end
hl.on('hyprland.start', function() hl.exec_cmd('hyprpm reload && hyprctl reload') end)
if hl.plugin and hl.plugin.hyprbars then
    hl.config({plugin={hyprbars={bar_height=28,bar_text_size=11,bar_buttons_alignment='right',bar_part_of_window=true}}})
    for _, button in ipairs({{'×','close'},{'□','maximize'},{'−','minimize'}}) do
        hl.plugin.hyprbars.add_button({bg_color='rgb(313244)',fg_color='rgb(cdd6f4)',size=18,icon=button[1],action='kitos-window-action '..button[2]})
    end
    hl.window_rule({name='kitos_desktop_no_titlebar',match={class='org.kitos.desktop'},['hyprbars:no_bar']=true})
    hl.window_rule({name='kitos_home_no_bar',match={title='^kitquenOS Start$'},['hyprbars:no_bar']=true})
end
