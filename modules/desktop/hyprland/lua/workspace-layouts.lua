-- Per-workspace rules merge with existing monitor and persistence rules.
local function plugin_loaded()
	for _, plugin in ipairs(hl.get_loaded_plugins()) do
		if plugin.name == "hyprtrizone" then
			return true
		end
	end
	return false
end

local function selector(ws)
	if ws.id then
		return tostring(ws.id)
	end
	if ws.special then
		return ws.addressable_name
	end
	return "name:" .. ws.addressable_name
end

-- workspace_rule schedules window/monitor refresh, but not layout refresh in
-- Hyprland d50ca895. Reassigning the unchanged default schedules the latter.
local function refresh_layouts()
	hl.config({ general = { layout = hl.get_config("general.layout") } })
end

local function dispatch(action)
	local result = hl.dispatch(action)
	if not result.ok then
		return false, result.error
	end
	return true
end

local function apply(operation, address, workspace)
	local w = address and hl.get_window("address:" .. address) or nil
	local ws = workspace or (w and w.workspace) or hl.get_active_special_workspace() or hl.get_active_workspace()
	if not ws then
		return false, "workspace no longer exists"
	end
	if address and (not w or w.workspace ~= ws) then
		return false, "the original window closed or moved to another workspace"
	end

	if operation == "mode-centered" or operation == "mode-dwindle" then
		if operation == "mode-centered" and not plugin_loaded() then
			return false, "centered layout plugin is not loaded"
		end
		local key = selector(ws)
		hl.workspace_rule({ workspace = key, layout = operation == "mode-centered" and "hyprtrizone" or "dwindle" })
		refresh_layouts()
		return true
	end

	if not w then
		return false, "this action requires a window"
	end
	if not plugin_loaded() or ws.tiled_layout ~= "hyprtrizone" then
		return false, "choose the centered workspace layout first"
	end
	if w.floating then
		return false, "this action requires a tiled window"
	end

	if operation == "pair-enable" or operation == "pair-disable" then
		if operation == "pair-disable" then
			for _, tag in ipairs(w.tags) do
				if tag == "instrument-pair*" then
					return false, "a window rule enables pairing; remove that rule before opting out"
				end
			end
		end
		local ok, err = dispatch(
			hl.dsp.window.tag({ tag = (operation == "pair-enable" and "+" or "-") .. "instrument-pair", window = w })
		)
		if not ok then
			return false, err
		end
		-- A layout pass immediately reflects tag removal, splitting any visible pair.
		refresh_layouts()
		return true
	end

	local commands = {
		["zone-left"] = "movetozone left",
		["zone-right"] = "movetozone right",
		["zone-main"] = "movetozone center",
		["focus-main"] = "focusmaster",
		["swap-main"] = "swapwithmaster",
	}
	local command = commands[operation]
	if not command then
		return false, "unknown workspace layout action"
	end
	-- Plugin layout messages act on focus, not a selector. Focus the captured
	-- window and confirm that Hyprland accepted it before dispatching.
	local ok, err = dispatch(hl.dsp.focus({ window = w }))
	if not ok then
		return false, err
	end
	if hl.get_active_window() ~= w then
		return false, "could not focus the original window"
	end
	return dispatch(hl.dsp.layout(command))
end

return { apply = apply }
