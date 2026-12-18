-- Flat buttons: black, square, grey border and text; white on hover, blue while pressed or
-- selected. Two XML forms:
--   label on the Button (as Notum's button wraps): a stacked <name>_frame holding <name>_edge
--     (border fill), a black inner View and the flat Button <name> with its label;
--   label inside the Button: the flat stacked Button <name> holding <name>_edge, a black inner
--     View and the TextView <name>_label (Market: button_edge and button_label).
-- Call Buttons.flat(root, name) after ui.load; it returns the Button.
-- Load with: local Buttons = ui.require("mui.modern-common/buttons")
local M = {}
local NORMAL, HOVER, PRESSED = "#A3ADBA", "#FFFFFF", "#4FB3BF"
local frames, resets = {}, {}

-- A later ui.find returns another handle for the same Button; compare with == as Notum does
local function lookup(map, view, any)
	local found = map[view]
	if found then return found end
	local ok, tag = pcall(function() return view.tag end)
	if not any and (not ok or tag ~= "Button") then return end
	for key, value in pairs(map) do
		if key == view then
			map[view] = value
			return value
		end
	end
end

-- Hiding the Button hides its frame too; selecting it shows it pressed
local raw_visible, raw_selected = ui.visible, ui.selected
function ui.visible(view, on)
	local result = raw_visible(view, on)
	local frame = on ~= nil and lookup(frames, view)
	if frame then raw_visible(frame, on) end
	return result
end
-- The value passed in, not ui.is_selected: that read can still return the old state here
function ui.selected(view, on)
	local result = raw_selected(view, on)
	local reset = on ~= nil and lookup(resets, view, true)
	if reset then reset(on) end
	return result
end

-- A missing name is a Lua error in ui.find
local function find(root, name)
	local ok, view = pcall(ui.find, root, name)
	return ok and view or nil
end

-- One hovered button at a time (as Ra's drag handles): hovering another resets the last one;
-- a cancel, or a pointer reported outside the button, ends its hover
local hovered
local function hover(entry)
	if hovered and hovered ~= entry then hovered.rest() end
	hovered = entry
end
local function unhover(entry)
	if hovered == entry then hovered = nil end
	entry.rest()
end

-- A button gets no event when the pointer moves off it, but whatever is under the pointer does
-- (the window root's own observer, for its resize cursor). Every pointer observer in the
-- package first ends the hover when the pointer is no longer over the hovered button.
local raw_on_pointer = ui.on_pointer
function ui.on_pointer(view, callback)
	return raw_on_pointer(view, function(phase, x, y, ...)
		if hovered and (phase == "hover" or phase == "move") and not hovered.pressed()
			and not hovered.inside(x, y) then
			unhover(hovered)
		end
		return callback(phase, x, y, ...)
	end)
end

function M.flat(root, name)
	local button = ui.find(root, name)
	local edge = find(root, name .. "_edge") or ui.find(button, "button_edge")
	local text = find(root, name .. "_label") or find(button, "button_label") or button
	local frame = find(root, name .. "_frame")
	if frame then frames[button] = frame end
	local state, selected, pressed, gone = nil, ui.is_selected(button), false, false
	-- A destroyed button (a respawned pet's row) is forgotten instead of painted
	local function show(color)
		if gone or state == color then return end
		state = color
		local ok = pcall(function()
			ui.fill_color(edge, color)
			ui.text_color(text, color)
		end)
		if not ok then
			gone = true
			resets[button], frames[button] = nil, nil
		end
	end
	local function rest()
		show(selected and PRESSED or NORMAL)
	end
	local function inside(x, y)
		if gone or not (x and y) then return false end
		local ok, result = pcall(function()
			local left, top = ui.x(button), ui.y(button)
			return x >= left and x < left + ui.width(button) and y >= top and y < top + ui.height(button)
		end)
		return ok and result
	end
	local entry = {
		rest = function() pressed = false; rest() end,
		inside = inside,
		pressed = function() return pressed end,
	}
	resets[button] = function(on)
		selected = on
		if not pressed and hovered ~= entry then rest() end
	end
	rest()
	raw_on_pointer(button, function(phase, x, y)
		if phase == "start" then
			pressed = true
			hover(entry)
			show(PRESSED)
		elseif phase == "hover" or phase == "move" then
			if inside(x, y) then
				hover(entry)
				show(pressed and PRESSED or HOVER)
			elseif not pressed then
				unhover(entry)
			end
		elseif phase == "end" then
			pressed = false
			if inside(x, y) then show(HOVER) else unhover(entry) end
		else
			unhover(entry)
		end
	end)
	return button
end

-- Selected look only (ui.visual_selected), with no change to bindings, so it works in combat
function M.mark(button, on)
	ui.visual_selected(button, on)
	local reset = lookup(resets, button, true)
	if reset then reset(on) end
end

return M
