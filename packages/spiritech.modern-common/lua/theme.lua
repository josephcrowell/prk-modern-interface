-- Shared palette and formatting for the Modern UI packages.
-- Load with: local Theme = ui.require("spiritech.modern-common/theme")
local M = {}

M.WINDOW_TEMPLATE = "library://spiritech.modern-common/window.xml"

-- Title bar pin and close (window.xml, the chat frame). The client shows each Button, and the
-- hover image inside it, only while the pointer is over it (alpha 0, active_alpha 1). Here:
--   pin toggled (ui.selected): -pressed while pinned, else -hover; normal image swapped for the
--     pinned one underneath
--   window shown or hidden (options.on_visibility): back to -hover
--   button shown or hidden (ui.visible): the normal image underneath follows it
-- No pointer or press observers on the buttons: any of them takes the button's click.
local IMAGES = "library://spiritech.modern-common/"
local Window = ui.require("core.window")
local title_syncs = {}

local raw_selected, raw_visible = ui.selected, ui.visible
function ui.selected(view, on)
	local result = raw_selected(view, on)
	local sync = title_syncs[view]
	if sync and on ~= nil then sync() end
	return result
end
function ui.visible(view, on)
	local result = raw_visible(view, on)
	local sync = title_syncs[view]
	if sync and on ~= nil then sync() end
	return result
end

if not Window.spiritech_pin then
	Window.spiritech_pin = true
	local create = Window.create
	function Window.create(options)
		local reset
		local on_visibility = options.on_visibility
		options.on_visibility = function(visible)
			if reset then pcall(reset) end
			if on_visibility then return on_visibility(visible) end
		end
		local window = create(options)
		local root = window and window.root
		if root then
			pcall(function()
				local pin, pin_on = ui.find(root, "window_pin"), ui.find(root, "window_pin_on")
				local pin_normal, pin_face = ui.find(root, "window_pin_normal"), ui.find(root, "window_pin_face")
				local close, close_normal = ui.find(root, "window_close"), ui.find(root, "window_close_normal")
				local close_face = ui.find(root, "window_close_face")
				if not (pin and pin_on and pin_normal and pin_face and close and close_normal and close_face) then return end
				local faces = {}
				local function face(view, name)
					if faces[view] ~= name then
						ui.image(view, IMAGES .. name .. ".png")
						faces[view] = name
					end
				end
				local function sync()
					local shown, pinned = ui.requested_visible(pin), ui.is_selected(pin)
					raw_visible(pin_normal, shown and not pinned)
					raw_visible(pin_on, shown and pinned)
					raw_visible(close_normal, ui.requested_visible(close))
					face(pin_face, pinned and "pin-pressed" or "pin-hover")
				end
				reset = function()
					sync()
					face(close_face, "close-hover")
				end
				title_syncs[pin], title_syncs[close] = sync, sync
				reset()
			end)
		end
		-- Docked in the rollup panel (core.dockable's page from Core rollup.xml): no background of
		-- its own, so the panel shows through, and our minimize / maximize / close in place of
		-- Core's. Dockable:fit and the dock phase use docking.collapse / expand / close.
		local docking = window and window.docking
		if docking and docking.compact then
			pcall(function()
				local compact = docking.compact
				raw_visible(ui.find(compact, "rollup_background"), false)
				for _, name in ipairs({ "rollup_collapse", "rollup_expand", "rollup_close" }) do
					raw_visible(ui.find(compact, name), false)
				end
				local buttons = ui.load(IMAGES .. "dock_buttons.xml")
				ui.add(ui.find(compact, "rollup_header"), buttons)
				local close = ui.find(buttons, "dock_close")
				docking.collapse = ui.find(buttons, "dock_collapse_slot")
				docking.expand = ui.find(buttons, "dock_expand_slot")
				docking.close = close
				raw_visible(docking.collapse, docking.expanded)
				raw_visible(docking.expand, not docking.expanded)
				ui.close_target(close, root)
				local function expand(value)
					docking.expanded = value
					ui.preference.write("RollupExpanded", tostring(value), "bool")
					docking:fit()
				end
				ui.on_click(ui.find(buttons, "dock_collapse"), function() expand(false) end)
				ui.on_click(ui.find(buttons, "dock_expand"), function() expand(true) end)
			end)
		end
		return window
	end
end

-- Give a window's title icon another of our images, e.g. Theme.window_icon(frame, "pet").
function M.window_icon(frame, name)
	ui.image(frame.icon, IMAGES .. name .. "-normal.png")
	return true
end

M.color = {
	text = "#E8ECF1", -- primary values
	label = "#8B95A3", -- secondary labels
	muted = "#5E6875", -- captions / section headers
	accent = "#4FB3BF",
	track = "#1B2028", -- empty bar
	stripe = "#0AFFFFFF", -- zebra row tint
}

-- Flat bar fills. Slightly desaturated so white text stays readable on top.
M.bar = {
	health = "#A33434",
	nano = "#2A62A8",
	xp = "#8C6520",
	alien = "#2F6E45",
	duel = "#7652B0",
	solo = "#7652B0",
	team = "#7652B0",
}

-- 1234567 -> "1,234,567"
function M.thousands(value)
	local text = tostring(math.floor(value))
	local sign, digits = text:match("^(-?)(%d+)$")
	if not digits then
		return text
	end
	digits = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return sign .. digits
end

-- Format a native StatsBar / StatusReading as "1,121 / 1,121".
function M.reading(reading)
	local current = reading.current_known ~= false and reading.current ~= nil and M.thousands(reading.current) or "--"
	local maximum = reading.maximum_known ~= false and reading.maximum ~= nil and M.thousands(reading.maximum) or "--"
	return current .. " / " .. maximum
end

return M
