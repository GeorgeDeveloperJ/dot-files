-- Host profile: Valentina / HP ZBook 14 (i5-1135G7, 16 GB RAM, Intel Iris Xe)
-- Copied to ~/.config/hypr/overrides.lua by setup.sh (not overwritten if already customized).

return {
    terminal = "kitty",
    kbLauncher = "SUPER + D",
    kbCommunicationWs = "SUPER + SHIFT + D",
    kbMoveWinToWs = "SUPER + SHIFT",

    -- Full visual effects & daemons
    enableAnimations = true,
    blurEnabled = true,
    shadowEnabled = true,
    enableWaywallen = true,
    enableBitwarden = true,
    enableLaptopDisplayToggle = true,

    -- Dual-monitor layout (External KTC + laptop panel)
    monitors = {
        { output = "HDMI-A-1", mode = "1920x1080@99.65", position = "1920x0", scale = 1 },
        { output = "eDP-1", mode = "preferred", position = "0x0", scale = 1 },
    },

    -- Dual-monitor workspace routing
    workspaceMonitors = {
        { workspace = "1", monitor = "HDMI-A-1", default = true },
        { workspace = "2", monitor = "HDMI-A-1" },
        { workspace = "3", monitor = "HDMI-A-1" },
        { workspace = "4", monitor = "HDMI-A-1" },
        { workspace = "5", monitor = "HDMI-A-1" },
        { workspace = "6", monitor = "eDP-1", default = true },
        { workspace = "7", monitor = "eDP-1" },
        { workspace = "8", monitor = "eDP-1" },
        { workspace = "9", monitor = "eDP-1" },
        { workspace = "10", monitor = "eDP-1" },
    },
}
