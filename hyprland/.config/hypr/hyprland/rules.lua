local vars = require("variables")

-- Tags an array of window matches. If `field` is given, matches should be an
-- array of strings. Otherwise, it should be an array of tables.
local function tagged_rule(tag, matches, field)
    for _, match in ipairs(matches) do
        if field then
            local table = {}
            table[field] = match
            match = table
        end
        hl.window_rule({ match = match, tag = "+" .. tag })
    end
end

local function create_tag(tag, rules)
    local rule = { match = { tag = tag } }
    for k, v in pairs(rules) do
        rule[k] = v
    end
    hl.window_rule(rule)
end

-- Style tags
local opaque_tag = "opaque"
local float_tag = "float"
local float_60_70_tag = "float_60_70"
local float_70_80_tag = "float_70_80"
local float_50_60_tag = "float_50_60"
local game_tag = "game"
local xwl_popup_tag = "xwl_popup"

-- Numbered Workspace tags
local ws_browser_tag  = "ws_browser"   -- Workspace 1: Web Browsers
local ws_code_tag     = "ws_code"      -- Workspace 2: Code IDEs
local ws_office_tag   = "ws_office"    -- Workspace 3: Office & Documents
local ws_agent_tag    = "ws_agent"     -- Workspace 4: Antigravity Agent GUI & Claude Desktop
local ws_game_tag     = "ws_game"      -- Workspace 5: Running Games
local ws_chat_tag     = "ws_chat"      -- Workspace 6: Primary Chat (Vesktop + ZapZap)
local ws_social_tag   = "ws_social"    -- Workspace 7: Secondary Chat (Telegram, Signal, Slack)
local ws_remote_tag   = "ws_remote"    -- Workspace 8: Remote Desktop & Virtualization
local ws_media_tag    = "ws_media"     -- Workspace 9: Media & Audio Players
local ws_launcher_tag = "ws_launcher"  -- Workspace 10: Game Launchers

-- Special scratchpad tags
local system_monitor_tag = "system_monitor"
local todo_app_tag = "todo_app"


----------------------
---- Window rules ----
----------------------

-- Apply default opacity to all windows except fullscreen
hl.window_rule({ match = { fullscreen = false }, opacity = vars.windowOpacity .. " override" })

-- Keep Kitty text crisp; translucency is handled via Kitty's background_opacity
hl.window_rule({ match = { class = "kitty" }, opacity = "1.0 override" })

-- Center all floating windows except xwayland windows (xwayland popups count as windows)
hl.window_rule({ match = { float = true, xwayland = false }, center = true })

-- Floating translucent Cava visualizer strip (placed after float-center rule)
hl.window_rule({
    match            = { class = "cava_strip" },
    float            = true,
    pin              = true,
    no_initial_focus = true,
    border_size      = 0,
    no_shadow        = true,
    opacity          = "1.0 override",
    size             = "(monitor_w*0.52) (monitor_h*0.18)",
    move             = "((monitor_w-window_w)/2) (monitor_h-window_h-24)",
})

-- Picture in picture (move and resize done via resizer in execs.lua)
hl.window_rule({
    match             = { title = "Picture(-| )in(-| )[Pp]icture" },
    move              = "(monitor_w*0.98-window_w) (monitor_h*0.97-window_h)",
    pin               = true,
    float             = true,
    keep_aspect_ratio = true,
})


-----------------------------------
---- Workspace Assignment Tags ----
-----------------------------------

-- Workspace 1: Web Browsers
tagged_rule(ws_browser_tag, {
    "firefox|zen|zen-browser|chromium|google-chrome|brave-browser|floorp",
}, "class")

-- Workspace 2: Code IDEs
tagged_rule(ws_code_tag, {
    "antigravity-ide|Antigravity-ide|code|code-oss|vscodium|cursor|jetbrains-.*",
}, "class")

-- Workspace 3: Office & Documents
tagged_rule(ws_office_tag, {
    "DesktopEditors|onlyoffice-desktopeditors|libreoffice.*",
    "org.pwmt.zathura|zathura",
}, "class")

-- Workspace 9: Media & Audio Players
tagged_rule(ws_media_tag, {
    "feishin|Supersonic|Plexamp",
    "Spotify|Cider",
    "com.github.th-ch.youtube-music|com-maxrave-simpmusic-MainKt",
    "vlc|mpv",
}, "class")
tagged_rule(ws_media_tag, {
    "Spotify|Spotify Free",
}, "initial_title")

-- Workspace 5: Running Games
tagged_rule(ws_game_tag, {
    "steam_app_[0-9]+|steam_app_default",
    "gamescope",
    "org.vinegarhq.Sober|sober",
}, "class")

-- Workspace 6: Primary Chat (Vesktop + ZapZap)
tagged_rule(ws_chat_tag, {
    "discord|equibop|vesktop",
    "whatsapp|com.rtosta.zapzap|zapzap",
}, "class")

-- Workspace 7: Secondary Chat
tagged_rule(ws_social_tag, {
    "org.telegram.desktop|TelegramDesktop|Signal|Slack",
}, "class")

-- Workspace 8: Remote Desktop & Virtualization
tagged_rule(ws_remote_tag, {
    "org.remmina.Remmina|remmina",
    "virt-manager",
    "xfreerdp|wlfreerdp|sdl-freerdp",
}, "class")

-- Workspace 4: Antigravity Agent GUI & Claude Desktop
tagged_rule(ws_agent_tag, {
    "antigravity|Antigravity",
    "com.anthropic.Claude",
}, "class")

-- Workspace 10: Game Launchers
tagged_rule(ws_launcher_tag, {
    "steam",
    "net.lutris.Lutris|com.heroicgameslauncher.hgl",
    "org.prismlauncher.PrismLauncher|com-atlauncher-App|PandoraLauncher",
}, "class")


----------------------
---- Tagged rules ----
----------------------

-- Opaque apps (Code editors, Terminals, Office suites, Image/Video/3D editors)
tagged_rule(opaque_tag, {
    "foot|footclient|kitty|scratchpad_term",               -- Terminals
    "antigravity.*|Antigravity.*|code|code-oss|vscodium",  -- Code Editors
    "com.anthropic.Claude",                                -- Claude Desktop
    "DesktopEditors|onlyoffice-desktopeditors|org.pwmt.zathura|zathura", -- Office & Documents
    "equibop|discord|vesktop|com.rtosta.zapzap|zapzap|org.telegram.desktop|TelegramDesktop|Signal|Slack", -- Communication
    "feh|imv|swappy",                                      -- Image viewers
    "krita|gimp|inkscape|darktable",                       -- Image editors
    "resolve|kdenlive|shotcut",                            -- Video editors
    "blender|godot",                                       -- 3D editors
    "org.remmina.Remmina|remmina|virt-manager|xfreerdp|wlfreerdp|sdl-freerdp", -- Remote Desktop & VMs
}, "class")


-- Floating apps
tagged_rule(float_tag, {
    "guifetch",                                            -- System info
    "yad|zenity",                                          -- Dialogs
    "wev",                                                 -- Input detector
    "org.gnome.FileRoller|file-roller",                    -- Archive manager
    "blueman-manager",                                     -- Bluetooth GUI
    "feh|imv|swappy",                                      -- Image viewers
    "gcr-prompter|pinentry.*",                             -- Credential / GPG Prompts
    "thunar-bulk-rename|thunar-settings",                  -- Thunar Dialogs
}, "class")
tagged_rule(float_tag, {
    "File (Operation|Upload)( Progress)?",                 -- File manager operation progress
    ".* Properties",                                       -- File properties
    "Confirm to replace files",                            -- File conflict dialog
}, "title")


-- Sized floaters
-- 60% x 70%
tagged_rule(float_60_70_tag, {
    "(Select|Open)( a)? (File|Folder)(s)?",                -- File dialogs
    "Save As",                                             -- Save dialogs
    "Library",                                             -- Library pickers
}, "title")
tagged_rule(float_60_70_tag, {
    { title = "(Save|Export) Image", class = "gimp" },     -- GIMP export/save
})
tagged_rule(float_60_70_tag, {
    "org.pulseaudio.pavucontrol|com.saivert.pwvucontrol|pavucontrol", -- Audio control
    "yad-icon-browser",                                               -- GTK icon browser
    "cmake-gui|CMakeSetup",                                           -- CMake GUI
    "kcm_darklydecoration|darklystyleconfig",                         -- Darkly config
}, "class")

-- 70% x 80%
tagged_rule(float_70_80_tag, {
    "org.gnome.Settings",                                  -- System settings
    "io.github.bluemancz.hyprmod",                         -- HyprMod GUI
}, "class")

-- 50% x 60%
tagged_rule(float_50_60_tag, {
    "nwg-look",                                            -- GTK theme manager
    "system-config-printer",                               -- Printer config
    "bitwarden|Bitwarden",                                 -- Bitwarden Password Manager
}, "class")


-- Games (Optimization: opaque, immediate tearing, inhibit idle sleep)
tagged_rule(game_tag, {
    "steam_app_[0-9]+",                                    -- Steam games (e.g. Brawlhalla)
    "steam_app_default",                                   -- Lutris games
    "gamescope",                                           -- Gamescope
    "org.vinegarhq.Sober|sober",                           -- Sober (Roblox Flatpak)
}, "class")


-- Xwayland popups
tagged_rule(xwl_popup_tag, {
    { xwayland = true, title = "win[0-9]+" },
    { xwayland = true, title = "", class = "", initial_title = "", initial_class = "" }
})


-- Special scratchpads
tagged_rule(system_monitor_tag, { "btm", "btop" }, "class")
tagged_rule(todo_app_tag, { "md.obsidian.Obsidian" }, "class")

-- Quake-style dropdown scratchpad terminal
hl.window_rule({
    match     = { class = "scratchpad_term" },
    float     = true,
    size      = "(monitor_w*0.75) (monitor_h*0.55)",
    center    = true,
    workspace = "special:scratchpad",
})


-----------------------
---- Per app rules ----
-----------------------

-- Steam
tagged_rule(float_tag, { { class = "steam", title = "Friends List" } })
tagged_rule(xwl_popup_tag, { { class = "steam", title = "" } })

-- Ueberzugpp
hl.window_rule({ match = { class = "ueberzugpp_.*" }, float = true, no_initial_focus = true })

-- Autodesk Fusion 360
hl.window_rule({ match = { class = "fusion360.exe", title = "Fusion360|(Marking Menu)" }, no_blur = true })

-- Minecraft launcher consoles
tagged_rule(float_tag, {
    { class = "com-atlauncher-App", title = "ATLauncher Console" },
    { class = "PandoraLauncher",    title = "Minecraft Game Output" },
    { class = "org.prismlauncher.PrismLauncher", title = ".* - Prism Launcher" },
})


-------------------------
---- Tag definitions ----
-------------------------
-- These have to come after all uses of window tagging.

-- Numbered Workspace Routing
create_tag(ws_browser_tag,  { workspace = "1" })
create_tag(ws_code_tag,     { workspace = "2" })
create_tag(ws_office_tag,   { workspace = "3" })
create_tag(ws_agent_tag,    { workspace = "4" })
create_tag(ws_game_tag,     { workspace = "5" })
create_tag(ws_chat_tag,     { workspace = "6" })
create_tag(ws_social_tag,   { workspace = "7" })
create_tag(ws_remote_tag,   { workspace = "8" })
create_tag(ws_media_tag,    { workspace = "9" })
create_tag(ws_launcher_tag, { workspace = "10" })

-- Style & Behavior Tags
create_tag(opaque_tag, { opaque = true })
create_tag(float_tag, { float = true })
create_tag(float_50_60_tag, { float = true, size = "(monitor_w*0.5) (monitor_h*0.6)", center = true })
create_tag(float_60_70_tag, { float = true, size = "(monitor_w*0.6) (monitor_h*0.7)", center = true })
create_tag(float_70_80_tag, { float = true, size = "(monitor_w*0.7) (monitor_h*0.8)", center = true })
create_tag(game_tag, {
    opaque = true,
    fullscreen = true,
    idle_inhibit = "always",
    no_blur = true,
    no_shadow = true,
    no_anim = true,
})
create_tag(xwl_popup_tag, {
    no_dim = true,
    no_shadow = true,
    no_blur = true,
    opaque = true,
    rounding = math.min(10, vars.windowRounding),
})

-- Special Workspaces
create_tag(system_monitor_tag, { workspace = "special:sysmon" })
create_tag(todo_app_tag, { workspace = "special:todo" })


-------------------------
---- Workspace rules ----
-------------------------

hl.workspace_rule({ workspace = "w[tv1]s[false]", gaps_out = vars.singleWindowGapsOut })
hl.workspace_rule({ workspace = "f[1]s[false]", gaps_out = vars.singleWindowGapsOut })

-- Host-specific workspace-to-monitor routing (optional, configured in overrides.lua)
if type(vars.workspaceMonitors) == "table" then
    for _, rule in ipairs(vars.workspaceMonitors) do
        hl.workspace_rule(rule)
    end
end


---------------------
---- Layer rules ----
---------------------

hl.layer_rule({ match = { namespace = "hyprpicker" }, animation = "fade" })                 -- Colour picker out animation
hl.layer_rule({ match = { namespace = "selection" }, animation = "fade" })                  -- slurp

-- Noctalia surfaces
hl.layer_rule({ match = { namespace = "noctalia.*" }, blur = vars.blurEnabled, ignore_alpha = 0.5 })
hl.window_rule({ match = { class = "dev.noctalia.Noctalia" }, float = true })
