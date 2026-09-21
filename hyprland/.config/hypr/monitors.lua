-- ~/.config/hypr/monitors.lua
-- Dual Monitor Profile (Template for dual-monitor branch)

-- Connector identifiers
PRIMARY_MONITOR = "DP-1"
SECONDARY_MONITOR = "DP-2"

-- Monitor Topology (Connector, Resolution@Rate, Offset, Scale)
-- Primary at origin (0x0); Secondary automatically placed to the right
monitor = PRIMARY_MONITOR .. ", preferred, 0x0, 1"
monitor = SECONDARY_MONITOR .. ", preferred, auto-right, 1"

-- Single-monitor fallback (uncomment when borrowed monitor is unplugged)
-- monitor = SECONDARY_MONITOR .. ", disable"

-- Workspace Partitioning
-- Primary Monitor (DP-1) handles Workspaces 1-5
workspace = "1, monitor:" .. PRIMARY_MONITOR
workspace = "2, monitor:" .. PRIMARY_MONITOR
workspace = "3, monitor:" .. PRIMARY_MONITOR
workspace = "4, monitor:" .. PRIMARY_MONITOR
workspace = "5, monitor:" .. PRIMARY_MONITOR

-- Secondary Monitor (DP-2) handles Workspaces 6-10
workspace = "6, monitor:" .. SECONDARY_MONITOR
workspace = "7, monitor:" .. SECONDARY_MONITOR
workspace = "8, monitor:" .. SECONDARY_MONITOR
workspace = "9, monitor:" .. SECONDARY_MONITOR
workspace = "10, monitor:" .. SECONDARY_MONITOR
