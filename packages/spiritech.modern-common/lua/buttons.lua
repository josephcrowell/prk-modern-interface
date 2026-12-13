-- Flat buttons: black, square, grey border and text; white on hover, blue while pressed or
-- selected. Two XML forms:
--   label on the Button (as Notum's button wraps): a stacked <name>_frame holding <name>_edge
--     (border fill), a black inner View and the flat Button <name> with its label;
--   label inside the Button: the flat stacked Button <name> holding <name>_edge, a black inner
--     View and the TextView <name>_label (Market: button_edge and button_label).
-- Call Buttons.flat(root, name) after ui.load; it returns the Button.
-- Load with: local Buttons = ui.require("spiritech.modern-common/buttons")
local M = {}
local NORMAL, HOVER, PRESSED = "#A3ADBA", "#FFFFFF", "#4FB3BF"
local frames, resets = {}, {}

-- A later ui.find returns another handle for the same Button; compare with == as Notum does
local function lookup(map, view)
	local found = map[view]
	if found then return found end
	local ok, tag = pcall(function() return view.tag end)
	if not ok or tag ~= "Button" then return end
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
function ui.selected(view, on)
	local result = raw_selected(view, on)
	local reset = on ~= nil and lookup(resets, view)
	if reset then reset() end
	return result
end

-- A missing name is a Lua error in ui.find
local function find(root, name)
	local ok, view = pcall(ui.find, root, name)
	return ok and view or nil
end

function M.flat(root, name)
	local button = ui.find(root, name)
	local edge = find(root, name .. "_edge") or ui.find(button, "button_edge")
	local text = find(root, name .. "_label") or find(button, "button_label") or button
	local frame = find(root, name .. "_frame")
	if frame then frames[button] = frame end
	local state
	local function show(color)
		if state == color then return end
		state = color
		ui.fill_color(edge, color)
		ui.text_color(text, color)
	end
	local function reset()
		show(ui.is_selected(button) and PRESSED or NORMAL)
	end
	resets[button] = reset
	reset()
	ui.on_pointer(button, function(phase)
		if phase == "start" then
			show(PRESSED)
		elseif phase == "hover" or phase == "move" then
			if state ~= PRESSED then show(HOVER) end
		elseif phase == "end" or phase == "cancel" then
			reset()
		end
	end)
	return button
end

return M
