local function exists(path)
    local file = io.open(path)
    if file then file:close() end
    return file ~= nil
end

local hasBattery = exists("/sys/class/power_supply/BAT0") or exists("/sys/class/power_supply/BAT1")
local hasBluetooth = exists("/sys/class/bluetooth/hci0") or exists("/sys/class/bluetooth/hci1")

if exists("/dev/dri/amd-igpu") then
    hl.env("AQ_DRM_DEVICES", "/dev/dri/amd-igpu")
end

local monitorMode = "preferred"
local monitorScale = "auto"
local scaleFile = io.open(os.getenv("HOME") .. "/.local/state/hypr/scale")
if scaleFile then
    monitorScale = tonumber(scaleFile:read("*l")) or "auto"
    scaleFile:close()
end

local modeFile = io.open(os.getenv("HOME") .. "/.local/state/hypr/mode")
if modeFile then
    monitorMode = modeFile:read("*l") or monitorMode
    modeFile:close()
end

local input = { sensitivity = 0, accel_profile = "adaptive", repeat_rate = 25, repeat_delay = 600 }
local inputFile = io.open(os.getenv("HOME") .. "/.local/state/hypr/input")
if inputFile then
    for line in inputFile:lines() do
        local key, value = line:match("^(%S+) (%S+)$")
        if key and input[key] ~= nil then input[key] = tonumber(value) or value end
    end
    inputFile:close()
end

hl.monitor({
    output   = "",
    mode     = monitorMode,
    position = "auto",
    scale    = monitorScale,
})

local terminal    = "kitty"
local fileManager = "nautilus"
local browser     = "zen-browser"
local menu        = "qs ipc call launcher toggle"

hl.on("hyprland.start", function ()
  hl.exec_cmd("dbus-update-activation-environment --systemd GTK_THEME=Adwaita:dark && systemctl --user restart xdg-desktop-portal-gtk")
  hl.exec_cmd("hyprpaper")
  hl.exec_cmd(hasBattery and "hypridle" or "hypridle -c ~/.config/hypr/hypridle-desktop.conf")
  hl.exec_cmd("qs")
  hl.exec_cmd("corectrl --minimize-systray")
  hl.exec_cmd("keepassxc --minimized")
end)

hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("GTK_THEME", "Adwaita:dark")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QML_IMPORT_PATH", os.getenv("HOME") .. "/Projects/lampo")

hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = { top = 4, right = 6, bottom = 4, left = 6 },

        border_size = 2,

        resize_on_border = false,

        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 0,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 1,
            sharp        = true,
            offset       = { 2, 2 },
        },

        blur = {
            enabled   = true,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, dampening = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

hl.config({
    dwindle = {
        preserve_split = true,
    },
})

hl.config({
    master = {
        new_status = "master",
    },
})

hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

hl.config({
    misc = {
        force_default_wallpaper = -1,
        disable_hyprland_logo   = false,
        vrr                     = 1,
        allow_session_lock_restore = true,
    },
})

hl.config({
    input = {
        kb_layout  = "us,gr",
        kb_variant = "",
        kb_model   = "",
        kb_options = "grp:alt_shift_toggle",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity   = input.sensitivity,
        accel_profile = input.accel_profile,
        repeat_rate   = input.repeat_rate,
        repeat_delay  = input.repeat_delay,

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

local mainMod = "SUPER"

hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal), { description = "Apps: Terminal" })
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd("~/.cargo/bin/bobby --window"), { description = "Apps: Bobby" })
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager), { description = "Apps: File manager" })
hl.bind(mainMod .. " + K", hl.dsp.exec_cmd("keepassxc"), { description = "Apps: Passwords (KeePassXC)" })
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser), { description = "Apps: Browser" })
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }), { description = "Windows: Toggle floating" })
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu), { description = "Shell: App launcher" })
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.window.pseudo(), { description = "Windows: Pseudo-tile" })
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"), { description = "Windows: Toggle split" })

hl.bind(mainMod .. " + left",  hl.dsp.window.swap({ direction = "left" }), { description = "Windows: Move left" })
hl.bind(mainMod .. " + right", hl.dsp.window.swap({ direction = "right" }), { description = "Windows: Move right" })
hl.bind(mainMod .. " + up",    hl.dsp.window.swap({ direction = "up" }), { description = "Windows: Move up" })
hl.bind(mainMod .. " + down",  hl.dsp.window.swap({ direction = "down" }), { description = "Windows: Move down" })

hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.focus({ direction = "left" }), { description = "Windows: Focus left" })
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.focus({ direction = "right" }), { description = "Windows: Focus right" })
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.focus({ direction = "up" }), { description = "Windows: Focus up" })
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.focus({ direction = "down" }), { description = "Windows: Focus down" })

hl.bind(mainMod .. " + ESCAPE", hl.dsp.window.close(), { description = "Windows: Close" })

hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(menu), { description = "Shell: App launcher" })

local qsMenu = function(name) return hl.dsp.exec_cmd("qs ipc call menu toggle " .. name) end
hl.bind(mainMod .. " + W", qsMenu("weather"), { description = "Shell: Weather" })
hl.bind(mainMod .. " + S", qsMenu("audio"), { description = "Shell: Sound" })
hl.bind(mainMod .. " + D", qsMenu("display"), { description = "Shell: Display" })
hl.bind(mainMod .. " + C", qsMenu("calendar"), { description = "Shell: Calendar" })
hl.bind(mainMod .. " + T", qsMenu("timer"), { description = "Shell: Timers" })
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd("~/.local/bin/iris switch"), { description = "Shell: Themes" })
hl.bind(mainMod .. " + N", qsMenu("notifications"), { description = "Shell: Notifications" })
hl.bind(mainMod .. " + I", qsMenu("network"), { description = "Shell: Network (internet)" })
hl.bind(mainMod .. " + P", qsMenu("power"), { description = "Shell: Power menu" })
hl.bind(mainMod .. " + SHIFT + L", qsMenu("lamp"), { description = "Shell: Lamp" })
hl.bind(mainMod .. " + M", qsMenu("mouse"), { description = "Shell: Mouse" })
hl.bind(mainMod .. " + SHIFT + K", qsMenu("keyboard"), { description = "Shell: Keyboard" })
if hasBluetooth then
    hl.bind(mainMod .. " + SHIFT + B", qsMenu("bluetooth"), { description = "Shell: Bluetooth" })
end
if hasBattery then
    hl.bind(mainMod .. " + SHIFT + P", qsMenu("battery"), { description = "Shell: Battery" })
end
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("localsend"), { description = "Shell: Send files (LocalSend)" })
hl.bind(mainMod .. " + F1",    hl.dsp.exec_cmd("qs ipc call keybinds toggle"), { description = "Shell: Keybinds" })
hl.bind(mainMod .. " + L",     hl.dsp.exec_cmd("loginctl lock-session"),        { description = "Shell: Lock" })
hl.bind(mainMod .. " + SHIFT + A", hl.dsp.exec_cmd("qs ipc call awake toggle"), { description = "Shell: Keep awake on / off" })
hl.bind(mainMod .. " + SHIFT + Z", hl.dsp.exec_cmd("qs ipc call screensaver start"), { description = "Shell: Screensaver" })

for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i}),         { description = "Workspaces: Go to " .. i })
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }),  { description = "Workspaces: Move window to " .. i })
end

hl.bind(mainMod .. " + PAGE_DOWN", hl.dsp.workspace.toggle_special("magic"), { description = "Workspaces: Scratchpad" })
hl.bind(mainMod .. " + PAGE_UP",   hl.dsp.exec_cmd("~/.config/hypr/toggle-hide.sh"), { description = "Windows: Hide / show window" })

hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("d=~/Pictures/Screenshots; mkdir -p $d; f=$d/screenshot-$(date +%s).png; grim -g \"$(slurp)\" \"$f\" && wl-copy < \"$f\""), { description = "Apps: Screenshot region (copied)" })

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Workspaces: Next (scroll)" })
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }), { description = "Workspaces: Previous (scroll)" })

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { description = "Windows: Drag (mouse)", mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { description = "Windows: Resize (mouse)", mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { description = "Media: Volume up", locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { description = "Media: Volume down", locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { description = "Media: Mute", locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { description = "Media: Mute microphone", locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { description = "Media: Brightness up", locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { description = "Media: Brightness down", locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { description = "Media: Next track", locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { description = "Media: Play / pause", locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { description = "Media: Play / pause", locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { description = "Media: Previous track", locked = true })

hl.layer_rule({
    name  = "blur-quickshell",
    match = { namespace = "^quickshell-notifications$" },
    blur  = true,
    ignore_alpha = 0.3,
})

local suppressMaximizeRule = hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})
-- iris start
dofile(os.getenv("HOME") .. "/.config/iris/theme/hyprland-lua-iris.lua")
-- iris end
