hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

local igpuLink = io.open("/dev/dri/amd-igpu")
if igpuLink then
    igpuLink:close()
    hl.env("AQ_DRM_DEVICES", "/dev/dri/amd-igpu")
end

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

local monitors = io.open("/var/lib/iris-greeter/monitors")
if monitors then
    for line in monitors:lines() do
        local output, mode, scale = line:match("^(%S+) (%S+) (%S+)$")
        if output then
            hl.monitor({ output = output, mode = mode, position = "auto", scale = tonumber(scale) or "auto" })
        end
    end
    monitors:close()
end

local runtime = os.getenv("XDG_RUNTIME_DIR")
hl.env("XDG_CACHE_HOME", runtime .. "/cache")
hl.env("XDG_STATE_HOME", runtime .. "/state")
hl.env("XDG_DATA_HOME", runtime .. "/data")
hl.env("XCURSOR_SIZE", "24")
hl.env("GREETER_DATA", "/var/lib/iris-greeter")
hl.env("GREETER_STATE", "/var/cache/iris-greeter")

hl.on("hyprland.start", function ()
    hl.exec_cmd("qs -p /etc/greetd/greeter/greeter.qml; hyprctl dispatch 'hl.dsp.exit()'")
end)

hl.config({
    general = {
        border_size = 0,
        gaps_in = 0,
        gaps_out = 0,
    },

    animations = {
        enabled = false,
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        disable_watchdog_warning = true,
        force_default_wallpaper = 0,
        enable_anr_dialog = false,
    },

    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },

    xwayland = {
        enabled = false,
    },

    input = {
        kb_layout  = "us,gr",
        kb_options = "grp:alt_shift_toggle",
    },
})
