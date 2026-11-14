local home   = os.getenv("HOME")
local hypr   = home .. "/.config/hypr"
package.path = package.path .. ";" .. hypr .. "/?.lua;" .. hypr .. "/?/init.lua"

-- Create a file if it doesn't exist, optionally with initial content
local function maybe_create(file, content)
    local f = io.open(file)

    if f then
        f:close()
        return
    end

    f = io.open(file, "w")
    if f then
        if content then f:write(content) end
        f:close()
    end
end

-- Copy src to dst, but only if dst doesn't already exist
local function maybe_copy(src, dst)
    local out = io.open(dst)
    if out then
        out:close()
        return
    end

    local input = io.open(src, "r")
    if not input then return end

    out = io.open(dst, "w")
    if out then
        out:write(input:read("*a"))
        out:close()
    end
    input:close()
end

-- Maybe set current colours to defaults
maybe_copy(hypr .. "/scheme/default.lua", hypr .. "/scheme/current.lua")

-- User variables
local vars = require("variables")
maybe_create(hypr .. "/overrides.lua", "return {}\n")
local overrides = require("overrides")
if type(overrides) == "table" then
    for k, v in pairs(overrides) do
        vars[k] = v
    end
end

-- Monitors (host-specific list from overrides.lua, plus generic fallback)
if type(vars.monitors) == "table" then
    for _, m in ipairs(vars.monitors) do
        hl.monitor(m)
    end
end
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-- Configs
require("hyprland.env")
require("hyprland.general")
require("hyprland.input")
require("hyprland.misc")
require("hyprland.animations")
require("hyprland.decoration")
require("hyprland.group")
require("hyprland.execs")
require("hyprland.rules")
require("hyprland.gestures")
require("hyprland.keybinds")

-- User configs
maybe_create(hypr .. "/user.lua")
require("user")

-- HyprMod managed settings
require("hyprland-gui")

-- For Noctalia Color templates (safe no-op if noctalia.lua hasn't been generated yet)
local noctalia_ok, noctalia = pcall(require, "noctalia")
if noctalia_ok and type(noctalia) == "table" and type(noctalia.apply_theme) == "function" then
    noctalia.apply_theme()
end
