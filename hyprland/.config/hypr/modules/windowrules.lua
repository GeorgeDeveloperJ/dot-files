-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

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

-- Noctalia Settings Window Rule
hl.window_rule({
    name  = "noctalia-settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = { 1080, 920 },
})

-- Noctalia Layer Rule (Blur & Disable Hyprland Layer Animations)
hl.layer_rule({
    name         = "noctalia",
    match        = {
        namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
    },
    no_anim      = true,
    ignore_alpha = 0.5,
    blur         = true,
    blur_popups  = true,
})

-- Noctalia Persistent Workspaces
hl.workspace_rule({ workspace = "1", persistent = true, default_name = "web" })
hl.workspace_rule({ workspace = "2", persistent = true, default_name = "code" })
hl.workspace_rule({ workspace = "3", persistent = true, default_name = "chat" })
hl.workspace_rule({ workspace = "4", persistent = true, default_name = "game" })
hl.workspace_rule({ workspace = "5", persistent = true, default_name = "design" })

-- Application Workspace Assignments
local workspace_apps = {
    [1] = {
        "firefox",
        "Chromium",
        "google-chrome",
        "brave-browser",
        "zen-browser",
        "floorp",
    },
    [2] = {
        "antigravity",
        "Antigravity",
        "dev%.antigravity.*",
        "kitty",
        "code",
        "Code",
        "vscodium",
        "cursor",
        "dbeaver",
        "DBeaver",
    },
    [3] = {
        "zapzap",
        "ZapZap",
        "com%.rtosta%.zapzap",
        "discord",
        "vesktop",
        "Vesktop",
        "dev%.vencord%.Vesktop",
        "WebCord",
        "Slack",
        "slack",
        "telegram-desktop",
        "Signal",
        "whatsapp-for-linux",
    },
    [4] = {
        "sober",
        "Sober",
        "org%.vinegarhq%.Sober",
        "steam",
        "Steam",
        "steam_app_.*",
        "Brawlhalla",
        "lutris",
        "heroic",
        "gamescope",
    },
    [5] = {
        "super-productivity",
        "superProductivity",
        "SuperProductivity",
        "com%.super%-productivity.*",
        "obs",
        "obs-studio",
        "com%.obsproject%.Studio",
        "gimp.*",
        "inkscape",
        "blender",
        "obsidian",
        "Spotify",
        "spotify",
        "mpv",
        "gpu-screen-recorder.*",
    },
}

for ws, apps in pairs(workspace_apps) do
    hl.window_rule({
        name      = "auto-workspace-" .. ws,
        match     = { class = "^(" .. table.concat(apps, "|") .. ")$" },
        workspace = ws,
    })
end

