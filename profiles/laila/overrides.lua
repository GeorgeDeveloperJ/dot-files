-- Host profile: Laila / OptiPlex (i5-8400, 24 GB RAM, Intel UHD 630 + Windows VM)
-- Copied to ~/.config/hypr/overrides.lua by setup.sh.

return {
    terminal = "kitty",
    kbLauncher = "SUPER + D",
    kbCommunicationWs = "SUPER + SHIFT + D",
    kbMoveWinToWs = "SUPER + SHIFT",

    -- Full visual effects; desktop has no internal laptop panel
    enableAnimations = true,
    blurEnabled = true,
    shadowEnabled = true,
    enableWaywallen = true,
    enableBitwarden = false,
    enableLaptopDisplayToggle = false,
}
