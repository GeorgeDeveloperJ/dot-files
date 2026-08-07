local M = {}

local conf_path = (os.getenv("HOME") or "") .. "/.config/hypr/noctalia/noctalia-colors.conf"
local colors = {
    primary = "rgba(ffb3b2ff)",
    surface = "rgba(181212ff)",
    secondary = "rgba(e6bdbbff)",
    error = "rgba(ffb4abff)",
    tertiary = "rgba(e4c18dff)",
    surface_lowest = "rgba(120d0dff)",
}

local file = io.open(conf_path, "r")
if file then
    for line in file:lines() do
        local var, hex = line:match("^%$([%w_]+)%s*=%s*rgb%((%x+)%)")
        if var and hex then
            colors[var] = "rgba(" .. hex .. "ff)"
        end
    end
    file:close()
end

M.primary   = colors.primary
M.surface   = colors.surface
M.secondary = colors.secondary
M.error     = colors.error
M.tertiary  = colors.tertiary
M.surface_lowest = colors.surface_lowest

M.general = {
	col = {
		active_border = M.primary,
		inactive_border = M.surface,
	},
}

M.group = {
	col = {
		border_active = M.secondary,
		border_inactive = M.surface,
		border_locked_active = M.error,
		border_locked_inactive = M.surface,
	},
	groupbar = {
		col = {
			active = M.secondary,
			inactive = M.surface,
			locked_active = M.error,
			locked_inactive = M.surface,
		},
	},
}

M.config = {
	general = M.general,
	group = M.group,
}

return M
