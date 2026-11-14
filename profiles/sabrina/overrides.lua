-- Host profile: Sabrina / Old ASUS (AMD A6-9225 2C, 12 GB RAM, Radeon R4 Stoney)
-- Copied to ~/.config/hypr/overrides.lua by setup.sh.
-- Disables expensive compositor effects and background daemons for low-power hardware.

return {
    terminal = "kitty",
    kbLauncher = "SUPER + D",
    kbCommunicationWs = "SUPER + SHIFT + D",
    kbMoveWinToWs = "SUPER + SHIFT",

    -- Lightweight compositor profile
    enableAnimations = false,
    blurEnabled = false,
    shadowEnabled = false,
    enableWaywallen = false,
    enableBitwarden = false,
    enableLaptopDisplayToggle = true,
    noHardwareCursors = true,
}
