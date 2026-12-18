-- Private trial snapshots survive Hyprland recreating its Lua state on reload.
local function workspace_key(ws)
	if ws.id then
		return tostring(ws.id)
	end
	if ws.special then
		return ws.addressable_name
	end
	return "name:" .. ws.addressable_name
end

local function paired(w)
	for _, tag in ipairs(w.tags) do
		if tag == "instrument-pair" then
			return true
		end
	end
	return false
end

local function capture()
	local parts =
		{ "return { default_layout = ", string.format("%q", hl.get_config("general.layout")), ", workspaces = {" }
	for _, ws in ipairs(hl.get_workspaces()) do
		parts[#parts + 1] = string.format("[%q] = %q,", workspace_key(ws), ws.tiled_layout)
	end
	parts[#parts + 1] = "}, windows = {"
	for _, w in ipairs(hl.get_windows()) do
		parts[#parts + 1] =
			string.format("[%q] = { address = %q, paired = %s },", w.stable_id, w.address, tostring(paired(w)))
	end
	parts[#parts + 1] = "}}"
	return table.concat(parts)
end

local function restore(path)
	local state = dofile(path)
	for _, ws in ipairs(hl.get_workspaces()) do
		local key = workspace_key(ws)
		local layout = state.workspaces[key]
		-- A workspace created during the trial has no previous choice.
		if layout or ws.tiled_layout == "hyprtrizone" then
			hl.workspace_rule({ workspace = key, layout = layout or state.default_layout })
		end
	end
	for _, w in ipairs(hl.get_windows()) do
		local previous = state.windows[w.stable_id]
		local enabled = previous and previous.address == w.address and previous.paired or false
		if paired(w) ~= enabled then
			local result =
				hl.dispatch(hl.dsp.window.tag({ tag = (enabled and "+" or "-") .. "instrument-pair", window = w }))
			if not result.ok then
				error(result.error)
			end
		end
	end
	hl.config({ general = { layout = hl.get_config("general.layout") } })
end

return { capture = capture, restore = restore }
