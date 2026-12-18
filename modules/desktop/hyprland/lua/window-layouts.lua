-- Adapted from omarchy-snap/snap.lua at commit 18c593907e7047aa071a4a0773673ff959712a86:
-- https://github.com/georgeantonopoulos/omarchy-snap
-- Copyright (c) 2026 George Antonopoulos
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.
--
-- Unlike upstream, every zone floats only the requested window; it never pulls
-- other floating windows into the layout or restructures the dwindle tree.

local saved = {}
local zones = {
	left = { 2, 1, 0, 0 },
	right = { 2, 1, 1, 0 },
	top = { 1, 2, 0, 0 },
	bottom = { 1, 2, 0, 1 },
	["top-left"] = { 2, 2, 0, 0 },
	["top-right"] = { 2, 2, 1, 0 },
	["bottom-left"] = { 2, 2, 0, 1 },
	["bottom-right"] = { 2, 2, 1, 1 },
	["third-left"] = { 3, 1, 0, 0 },
	["third-center"] = { 3, 1, 1, 0 },
	["third-right"] = { 3, 1, 2, 0 },
	maximize = { 1, 1, 0, 0 },
}

local function monitor_size(monitor)
	local width, height = monitor.width, monitor.height
	if (monitor.transform or 0) % 2 == 1 then
		width, height = height, width
	end
	local scale = monitor.scale or 1
	return math.floor(width / scale + 0.5), math.floor(height / scale + 0.5)
end

local function area(monitor)
	local width, height = monitor_size(monitor)
	local r = monitor.reserved or {}
	local l, t, right, b = r.left or 0, r.top or 0, r.right or 0, r.bottom or 0
	return { x = monitor.x + l, y = monitor.y + t, w = width - l - right, h = height - t - b }
end

local function side(key, name, default)
	local value = hl.get_config(key)
	if type(value) == "number" then
		return value
	end
	if type(value) == "table" and type(value[name]) == "number" then
		return value[name]
	end
	return default
end

-- Grid boundaries distribute rounding once; inner gaps are per-window, as in
-- Hyprland. The dispatcher's geometry describes the content inside the border.
local function grid(a, cols, rows, col, row)
	local border = side("general.border_size", "top", 2)
	local left = side("general.gaps_out", "left", 8)
	local right = side("general.gaps_out", "right", 8)
	local top = side("general.gaps_out", "top", 8)
	local bottom = side("general.gaps_out", "bottom", 8)
	local il = side("general.gaps_in", "left", 4)
	local ir = side("general.gaps_in", "right", 4)
	local it = side("general.gaps_in", "top", 4)
	local ib = side("general.gaps_in", "bottom", 4)
	local width, height = a.w - left - right, a.h - top - bottom
	local x1 = a.x + left + width * col / cols + (col > 0 and il or 0) + border
	local x2 = a.x + left + width * (col + 1) / cols - (col + 1 < cols and ir or 0) - border
	local y1 = a.y + top + height * row / rows + (row > 0 and it or 0) + border
	local y2 = a.y + top + height * (row + 1) / rows - (row + 1 < rows and ib or 0) - border
	return {
		x = math.floor(x1),
		y = math.floor(y1),
		w = math.max(1, math.floor(x2) - math.floor(x1)),
		h = math.max(1, math.floor(y2) - math.floor(y1)),
	}
end

local function snapshot(w)
	return {
		floating = w.floating,
		fullscreen = w.fullscreen,
		fullscreen_client = w.fullscreen_client,
		x = w.at.x,
		y = w.at.y,
		w = w.size.x,
		h = w.size.y,
	}
end

local function monitor_for(w)
	return hl.get_monitor_at({ x = w.at.x + w.size.x / 2, y = w.at.y + w.size.y / 2 })
end

local function place(target, box)
	local result = hl.dispatch(hl.dsp.window.resize({ x = box.w, y = box.h, window = target }))
	if not result.ok then
		return false, result.error
	end
	result = hl.dispatch(hl.dsp.window.move({ x = box.x, y = box.y, window = target }))
	if not result.ok then
		return false, result.error
	end
	return true
end

local function toggle_floating(address)
	local w
	if address then
		w = hl.get_window("address:" .. address)
	else
		w = hl.get_active_window()
	end
	if not w or not w.mapped then
		if address then
			return false, "window no longer exists"
		end
		return true
	end

	local target = "address:" .. w.address
	-- Fullscreen transitions are owned by Hyprland; geometry dispatchers reject
	-- fullscreen windows, and the visible rectangle is not a normal tile.
	local box = not w.floating and w.fullscreen == 0 and w.fullscreen_client == 0 and snapshot(w) or nil
	local result = hl.dispatch(hl.dsp.window.float({ action = "toggle", window = target }))
	if not result.ok then
		return false, result.error
	end
	if box then
		return place(target, box)
	end
	return true
end

local function apply(operation, address)
	local target = "address:" .. address
	local w = hl.get_window(target)
	if not w or not w.mapped then
		return false, "window no longer exists"
	end
	if operation ~= "restore" and operation ~= "tile" and operation ~= "center" and not zones[operation] then
		return false, "unknown arrangement"
	end
	local previous = saved[address]
	if operation == "restore" then
		if not previous then
			return false, "no saved arrangement"
		end
		if w.fullscreen ~= 0 or w.fullscreen_client ~= 0 then
			hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = target }))
		end
		if previous.floating then
			if not w.floating then
				hl.dispatch(hl.dsp.window.float({ action = "on", window = target }))
			end
			-- If the original monitor disappeared, keep the window visible on its current monitor.
			local cx, cy = previous.x + previous.w / 2, previous.y + previous.h / 2
			-- get_monitor_at can return the closest monitor even for an offscreen point.
			local original = hl.get_monitor_at({ x = cx, y = cy })
			local mw, mh
			if original then
				mw, mh = monitor_size(original)
			end
			local contains = original
				and cx >= original.x
				and cx < original.x + mw
				and cy >= original.y
				and cy < original.y + mh
			local box = { x = previous.x, y = previous.y, w = previous.w, h = previous.h }
			if not contains then
				local current = w.monitor or monitor_for(w) or original
				if not current then
					return false, "no available monitor for restore"
				end
				local a = area(current)
				box.w, box.h = math.min(box.w, a.w), math.min(box.h, a.h)
				box.x = math.floor(math.max(a.x, math.min(box.x, a.x + a.w - box.w)))
				box.y = math.floor(math.max(a.y, math.min(box.y, a.y + a.h - box.h)))
			end
			local ok, err = place(target, box)
			if not ok then
				return false, err
			end
		elseif w.floating then
			hl.dispatch(hl.dsp.window.float({ action = "off", window = target }))
		end
		if previous.fullscreen ~= 0 or previous.fullscreen_client ~= 0 then
			hl.dispatch(hl.dsp.window.fullscreen_state({
				internal = previous.fullscreen,
				client = previous.fullscreen_client,
				window = target,
			}))
		end
		saved[address] = nil
		return true
	end
	if operation == "tile" then
		if w.fullscreen ~= 0 or w.fullscreen_client ~= 0 then
			hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = target }))
		end
		if w.floating then
			hl.dispatch(hl.dsp.window.float({ action = "off", window = target }))
		end
		saved[address] = nil
		return true
	end
	local monitor = w.monitor or monitor_for(w)
	if not monitor then
		return false, "window is not on an available monitor"
	end
	local a = area(monitor)
	local box
	if operation == "center" then
		local full = grid(a, 1, 1, 0, 0)
		box = { w = math.floor(math.min(full.w * 0.8, 1200)), h = math.floor(full.h * 0.8) }
		box.x, box.y = math.floor(full.x + (full.w - box.w) / 2), math.floor(full.y + (full.h - box.h) / 2)
	else
		box = grid(a, table.unpack(zones[operation]))
	end
	if not previous then
		saved[address] = snapshot(w)
	end
	if w.fullscreen ~= 0 or w.fullscreen_client ~= 0 then
		hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = target }))
	end
	if not w.floating then
		hl.dispatch(hl.dsp.window.float({ action = "on", window = target }))
	end
	return place(target, box)
end

hl.on("window.close", function(w)
	saved[w.address] = nil
end)

return { apply = apply, toggle_floating = toggle_floating }
