local vars = require("variables")
local fn   = require("utils.functions")


-- Flags
local locked           = { locked = true }
local mouse            = { mouse = true }
local release          = { release = true }
local repeating        = { repeating = true }
local locked_repeating = { locked = true, repeating = true }

local function normalise_keybind(key)
    return key:gsub("%s+", ""):lower()
end

local function repeating_unless_mouse(key)
    return not normalise_keybind(key):find("mouse", 1, true) and repeating or nil
end

local function flatten_keybinds(keybinds, keys)
    keys = keys or {}

    if type(keybinds) == "table" then
        for _, keybind in ipairs(keybinds) do
            flatten_keybinds(keybind, keys)
        end
    elseif keybinds ~= nil then
        keys[#keys + 1] = keybinds
    end

    return keys
end

local function create_bind(keybinds, action, flags)
    local get_flags = type(flags) == "function" and flags or function()
        return flags
    end

    for _, key in ipairs(flatten_keybinds(keybinds)) do
        hl.bind(key, action, get_flags(key))
    end
end

-- Launcher
local launcher_release_keys = {
    [normalise_keybind("SUPER + d")] = true,
    [normalise_keybind("SUPER + SUPER_L")] = true,
}
create_bind(
    vars.kbLauncher,
    hl.dsp.exec_cmd("noctalia msg panel-toggle launcher"),
    function(key)
        return launcher_release_keys[normalise_keybind(key)] and release or nil
    end
)

-- Misc
create_bind(vars.kbSettings, hl.dsp.exec_cmd("noctalia msg settings-toggle"))
create_bind(vars.kbSession, hl.dsp.exec_cmd("noctalia msg panel-toggle session"))
create_bind(vars.kbShowSidebar, hl.dsp.exec_cmd("noctalia msg panel-toggle control-center"))
create_bind(vars.kbClearNotifs, hl.dsp.exec_cmd("noctalia msg notification-clear-history"), locked)
create_bind(vars.kbShowPanels, hl.dsp.exec_cmd("noctalia msg bar-toggle"))
create_bind(vars.kbLock, hl.dsp.exec_cmd("noctalia msg session lock"))

-- Restore lock
create_bind(vars.kbRestoreLock, function()
    hl.dispatch(hl.dsp.exec_cmd("noctalia -d; sleep 1; noctalia msg session lock"))
end)

-- Shell config reload
create_bind(
    "CTRL + SUPER + ALT + R",
    hl.dsp.exec_cmd("noctalia msg config-reload"),
    release
)

for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    create_bind(vars.kbGoToWs .. " + " .. key, fn.wsaction("focus", "", i))
    create_bind(vars.kbMoveWinToWs .. " + " .. key, fn.wsaction("move", "", i))
    create_bind(vars.kbGoToWsGroup .. " + " .. key, fn.wsaction("focus", "group", i))
    create_bind(vars.kbMoveWinToWsGroup .. " + " .. key, fn.wsaction("move", "group", i))
end

-- Go to workspace -1/+1
create_bind(vars.kbPrevWs, hl.dsp.focus({ workspace = "-1" }), repeating_unless_mouse)
create_bind(vars.kbNextWs, hl.dsp.focus({ workspace = "+1" }), repeating_unless_mouse)

-- Go to workspace group -1/+1
create_bind(vars.kbPrevWsGroup, hl.dsp.focus({ workspace = "-10" }), repeating_unless_mouse)
create_bind(vars.kbNextWsGroup, hl.dsp.focus({ workspace = "+10" }), repeating_unless_mouse)

-- Move window to workspace -1/+1
create_bind(vars.kbMoveWinToWsNext, hl.dsp.window.move({ workspace = "+1" }), repeating_unless_mouse)
create_bind(vars.kbMoveWinToWsPrev, hl.dsp.window.move({ workspace = "-1" }), repeating_unless_mouse)

-- Move window to/from special workspace
create_bind(vars.kbMoveWinToWsSpecial, hl.dsp.window.move({ workspace = "special:special" }))
create_bind(vars.kbMoveWinFromWsSpecial, hl.dsp.window.move({ workspace = "e+0" }))

-- Window groups
create_bind(vars.kbWindowCycleNext, hl.dsp.window.cycle_next(), repeating)
create_bind(vars.kbWindowCyclePrev, hl.dsp.window.cycle_next({ next = false }), repeating)
create_bind(vars.kbWindowGroupCycleNext, hl.dsp.group.next(), repeating)
create_bind(vars.kbWindowGroupCyclePrev, hl.dsp.group.prev(), repeating)
create_bind(vars.kbToggleGroup, hl.dsp.group.toggle())
create_bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }))
create_bind(vars.kbGroupLockActive, hl.dsp.group.lock())

-- Window actions (arrows + vim hjkl)
local dir_keys = {
    { "left", "h" },
    { "right", "l" },
    { "up", "k" },
    { "down", "j" },
}
for _, pair in ipairs(dir_keys) do
    local dir, vim_key = pair[1], pair[2]
    create_bind({ "SUPER + " .. dir, "SUPER + " .. vim_key }, hl.dsp.focus({ direction = dir }))
    create_bind({ "SUPER + SHIFT + " .. dir, "SUPER + SHIFT + " .. vim_key }, hl.dsp.window.move({ direction = dir }))
end

create_bind(vars.kbWindowDecreaseWidth, fn.resize_active_window(-10, 0), repeating)
create_bind(vars.kbWindowIncreaseWidth, fn.resize_active_window(10, 0), repeating)
create_bind(vars.kbWindowDecreaseHeight, fn.resize_active_window(0, -10), repeating)
create_bind(vars.kbWindowIncreaseHeight, fn.resize_active_window(0, 10), repeating)

create_bind({ vars.kbMoveWindow, "SUPER + mouse:272" }, hl.dsp.window.drag(), mouse)
create_bind({ vars.kbResizeWindow, "SUPER + mouse:273" }, hl.dsp.window.resize(), mouse)
create_bind(vars.kbCenterWindow, hl.dsp.window.center())
create_bind(vars.kbNormalizeWindow, function()
    hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(55, 70)))
    hl.dispatch(hl.dsp.window.center())
end)
create_bind(vars.kbWindowPip, function()
    local a = hl.get_active_window()
    if a then
        local pip = fn.move_actions(a) or {}
        if not a.floating then table.insert(pip, 1, hl.dsp.window.float()) end
        table.insert(pip, hl.dsp.window.pin({ action = "on", window = "address:" .. a.address }))

        for _, x in ipairs(pip) do
            hl.dispatch(x)
        end
    end
end)
create_bind(vars.kbPinWindow, hl.dsp.window.pin())
create_bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }))
create_bind(vars.kbWindowBorderedFullscreen, hl.dsp.window.fullscreen({ mode = "maximized" }))
create_bind(vars.kbToggleWindowFloating, hl.dsp.window.float())
create_bind(vars.kbCloseWindow, hl.dsp.window.close())
create_bind(vars.kbForceKillWindow, hl.dsp.window.kill())

-- Special workspace toggles
create_bind(vars.kbSpecialWs, fn.toggle("specialws"))
create_bind(vars.kbSystemMonitorWs, fn.toggle("sysmon"))
create_bind(vars.kbTodoWs, fn.toggle("todo"))

-- Apps
create_bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal))
create_bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser))
create_bind(vars.kbEditor, hl.dsp.exec_cmd(vars.terminal .. " -e " .. vars.editor))
create_bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer))
create_bind(vars.kbAudioSettings, hl.dsp.exec_cmd(vars.audioSettings))
create_bind(vars.kbBitwarden, hl.dsp.exec_cmd(vars.bitwarden))
create_bind(vars.kbAntigravity, hl.dsp.exec_cmd(vars.antigravity))
create_bind(vars.kbAntigravityIde, hl.dsp.exec_cmd(vars.antigravityIde))
create_bind(vars.kbAntigravityCli, hl.dsp.exec_cmd(vars.antigravityCli))

-- Focus existing window by class, or launch command if not running
local function focus_or_launch(class_name, cmd)
    return function()
        local clients = hl.get_windows() or {}
        for _, w in ipairs(clients) do
            if w.class == class_name then
                if w.workspace and w.workspace.id then
                    hl.dispatch(hl.dsp.focus({ workspace = w.workspace.id }))
                end
                if w.address then
                    hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
                else
                    hl.dispatch(hl.dsp.focus({ window = w }))
                end
                return
            end
        end
        hl.dispatch(hl.dsp.exec_cmd(cmd))
    end
end

create_bind(vars.kbClaude, focus_or_launch("com.anthropic.Claude", vars.claude))
create_bind(vars.kbClaudeNewChat, hl.dsp.exec_cmd(vars.claudeNewChat))
create_bind(vars.kbClaudeNewCode, hl.dsp.exec_cmd(vars.claudeNewCode))

-- Scratchpad Dropdown Terminal
create_bind(vars.kbScratchpad, function()
    local clients = hl.get_windows() or {}
    local found = false
    for _, w in ipairs(clients) do
        if w.class == "scratchpad_term" then
            found = true
            break
        end
    end
    if not found then
        hl.dispatch(hl.dsp.exec_cmd("kitty --class scratchpad_term", { workspace = "special:scratchpad" }))
    end
    hl.dispatch(hl.dsp.workspace.toggle_special("scratchpad"))
end)

-- Floating translucent Cava strip toggle
create_bind(vars.kbCavaStrip, function()
    local clients = hl.get_windows() or {}
    for _, w in ipairs(clients) do
        if w.class == "cava_strip" then
            if w.address then
                hl.dispatch(hl.dsp.window.close({ window = "address:" .. w.address }))
            else
                hl.dispatch(hl.dsp.window.close({ window = w }))
            end
            return
        end
    end
    hl.dispatch(hl.dsp.exec_cmd("kitty --class cava_strip -T cava_strip -o background_opacity=0.65 -o window_padding_width=8 -o confirm_os_window_close=0 -o tab_bar_style=hidden -o remember_window_size=no cava"))
end)

-- Hyprland Config Hot-Reload
create_bind(vars.kbReload, hl.dsp.exec_cmd("hyprctl reload && notify-send -u low -i preferences-system 'Hyprland' 'Configuration reloaded'"))

-- Utilities
create_bind(vars.kbScreenshot, hl.dsp.exec_cmd("noctalia msg screenshot-fullscreen"), locked)
create_bind(vars.kbScreenshotFreeze, hl.dsp.exec_cmd("noctalia msg screenshot-annotate"))
create_bind(vars.kbScreenshotRegion, hl.dsp.exec_cmd("noctalia msg screenshot-region"))
create_bind(vars.kbRecord, hl.dsp.exec_cmd("bash ~/.config/hypr/scripts/record.sh"))
create_bind(vars.kbRecordSound, hl.dsp.exec_cmd("bash ~/.config/hypr/scripts/record.sh audio"))
create_bind(vars.kbRecordRegion, hl.dsp.exec_cmd("bash ~/.config/hypr/scripts/record.sh region"))
create_bind(vars.kbColorPicker, hl.dsp.exec_cmd("hyprpicker -a"))

-- Brightness
create_bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("noctalia msg brightness-up"), locked)
create_bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("noctalia msg brightness-down"), locked)

-- Media
create_bind({ vars.kbMediaToggle, "XF86AudioPlay", "XF86AudioPause" }, hl.dsp.exec_cmd("noctalia msg media toggle"), locked)
create_bind({ vars.kbMediaNext, "XF86AudioNext" }, hl.dsp.exec_cmd("noctalia msg media next"), locked)
create_bind({ vars.kbMediaPrev, "XF86AudioPrev" }, hl.dsp.exec_cmd("noctalia msg media previous"), locked)
create_bind({ vars.kbMediaStop, "XF86AudioStop" }, hl.dsp.exec_cmd("noctalia msg media stop"), locked)

-- Volume
create_bind({ vars.kbVolumeMute, "XF86AudioMute" }, hl.dsp.exec_cmd("noctalia msg volume-mute"), locked)
create_bind("XF86AudioMicMute", hl.dsp.exec_cmd("noctalia msg mic-mute"), locked)
create_bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("noctalia msg volume-up " .. vars.volumeStep), locked_repeating)
create_bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("noctalia msg volume-down " .. vars.volumeStep), locked_repeating)

-- Sleep
create_bind(vars.kbSleep, hl.dsp.exec_cmd(vars.sleepGestureCmd), locked)

-- Clipboard and emoji picker
create_bind(vars.kbClipboard, hl.dsp.exec_cmd("noctalia msg panel-toggle clipboard"))
create_bind(vars.kbClipboardDel, hl.dsp.exec_cmd("noctalia msg clipboard-clear"))
create_bind(vars.kbEmoji, hl.dsp.exec_cmd("noctalia msg panel-toggle launcher /emo"))
create_bind(
    vars.kbClipboardPasteLatest,
    hl.dsp.exec_cmd('sleep 0.5s && ydotool type -d 1 -- "$(noctalia msg clipboard-text)"'),
    locked
)

-- Testing
create_bind(
    "SUPER + ALT + F12",
    hl.dsp.exec_cmd(
        "notify-send -u low -i dialog-information-symbolic 'Test notification' " ..
        [["Here's a really long message to test truncation and wrapping\nYou can middle click or flick this notification to dismiss it!"]] ..
        " -a 'Shell' -A 'Test1=I got it!' -A 'Test2=Another action'"
    )
)

-- Display toggle (Laptop screen eDP-1)
if vars.enableLaptopDisplayToggle then
    local function toggle_edp()
        local monitors = hl.get_monitors()
        local edp_active = false
        for _, m in ipairs(monitors) do
            if m.name == "eDP-1" then
                edp_active = true
                break
            end
        end
        if edp_active then
            hl.monitor({ output = "eDP-1", disabled = true })
            os.execute('notify-send -u low -i video-display-symbolic "Display" "Laptop screen disabled" &')
        else
            local edp_cfg = { output = "eDP-1", mode = "preferred", position = "0x0", scale = 1, disabled = false }
            if type(vars.monitors) == "table" then
                for _, m in ipairs(vars.monitors) do
                    if m.output == "eDP-1" then
                        edp_cfg = {
                            output = m.output,
                            mode = m.mode or "preferred",
                            position = m.position or "0x0",
                            scale = m.scale or 1,
                            disabled = false,
                        }
                        break
                    end
                end
            end
            hl.monitor(edp_cfg)
            os.execute('notify-send -u low -i video-display-symbolic "Display" "Laptop screen enabled" &')
        end
    end
    create_bind({ "SUPER + F7", "XF86Display" }, toggle_edp)
end
