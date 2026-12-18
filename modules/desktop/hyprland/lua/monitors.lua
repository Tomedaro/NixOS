-- Monitors

-- Fallback rule: any unspecified monitor, preferred mode, auto position, scale 1
hl.monitor({
	output   = "",
	mode     = "preferred",
	position = "auto",
	scale    = "1",
})

-- Internal laptop display
hl.monitor({
	output   = "eDP-1",
	mode     = "1920x1080@60",
	position = "auto",
	scale    = "1",
})

-- Main external HDMI monitor with 10‑bit color
hl.monitor({
	output   = "HDMI-A-1",
	mode     = "2560x1440@144",
	position = "auto",
	scale    = "1.33",
	bitdepth = 10,
})


-- Workspace rules

-- Hyprland owns the actual workspace lifecycle and placement. Waybar may
-- render placeholders for not-yet-instantiated workspaces, but never owns them.
local function workspace_rules(ids, monitor, default_workspace)
	for _, id in ipairs(ids) do
		-- Workspace identity comes from Hyprland IPC; the Lua value type is not
		-- what caused the missing JSON `id` fields. Keep the selector numeric here.
		assert(type(id) == "number" and id >= 1, "workspace_rules expects a positive numeric ID")

		local rule = {
			workspace = id,
			persistent = true,
		}

		if monitor ~= nil then
			rule.monitor = monitor
		end

		if id == default_workspace then
			rule.default = true
		end

		hl.workspace_rule(rule)
	end
end

-- Keep the two everyday monitor clusters stable. Workspaces 7-10 remain
-- unpinned and can follow whichever monitor you focus/move them to.
workspace_rules({ 1, 2, 3 }, "eDP-1", 1)
workspace_rules({ 4, 5, 6 }, "HDMI-A-1", 4)
workspace_rules({ 7, 8, 9, 10 })
