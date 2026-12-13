-- Sneak indicator (prk.sneak-indicator) in Modern Chat: a pill at the top left.
--   CLOAKED   green, from the client's cloaked stat (as the built-in SneakIndicator)
--   DETECTED  red, after "You have been detected by ..." while sneaking
--   SNEAKING  white, between "You start sneaking." and "You stop sneaking."
-- The client sends this role only the cloaked stat; sneaking and detection are chat lines, so
-- the chat VM keeps them in bus state "sneak" (mui_sneak_read) and this VM polls it.
local Bus = ui.require("spiritech.modern-common/bus")
local RED, WHITE, GREEN = "#FF7A70", "#E8ECF1", "#8FCF9A"

local pill, accent, label, menu_view
local in_play, cloaked = false, 0
local shown_state

-- chat VM: follow the sneaking lines
function mui_sneak_read(message)
	local body = string.lower(message.body or "")
	if body:find("you start sneaking", 1, true) then
		Bus.set("sneak", "sneaking")
	elseif body:find("you stop sneaking", 1, true) then
		Bus.set("sneak", "")
	elseif body:find("you have been detected by", 1, true) and Bus.get("sneak") ~= "" then
		Bus.set("sneak", "detected")
	end
end

local function show()
	if not pill then return end
	local state = Bus.get("sneak")
	local text, color
	if cloaked > 0 then
		text, color = "CLOAKED", GREEN
	elseif state == "detected" then
		text, color = "DETECTED", RED
	elseif state == "sneaking" then
		text, color = "SNEAKING", WHITE
	end
	ui.visible(pill, in_play and text ~= nil)
	if menu_view and not (in_play and text ~= nil) then ui.visible(menu_view, false) end
	if text and text ~= shown_state then
		shown_state = text
		ui.text(label, text)
		ui.text_color(label, color)
		ui.fill_color(accent, color)
	end
end

-- Dragging and Lock in place, as the Control Center's NCU and CR boxes (movable in its main.lua).
-- Position and lock are kept in this package's storage (every character).
local Move = ui.require("core.move")
local Storage = ui.require("core.storage")
local no_placement = { changed = function() end }
local POSITION, LOCK = "sneak_position", "sneak_position_locked"

local function locked()
	local ok, value = pcall(Storage.get, LOCK)
	return ok and value == "true"
end

local function movable(view, layer)
	Move.attach(view, {
		placement = no_placement,
		enabled = function() return not locked() end,
		finished = function(completed)
			if completed then
				pcall(Storage.set, POSITION, string.format("%.0f,%.0f", ui.local_x(view), ui.local_y(view)))
			end
		end,
	})
	local menu_root = ui.load("sneak_menu.xml")
	local menu = ui.find(menu_root, "sneak_menu") or menu_root
	local lock = ui.find(menu, "sneak_lock")
	ui.add(layer, menu)
	ui.align(menu, "start", "start")
	menu_view = menu
	ui.on_click(lock, function()
		pcall(Storage.set, LOCK, tostring(not locked()))
		ui.visible(menu, false)
	end)
	ui.on_pointer_release(view, "right", function()
		if ui.requested_visible(menu) then
			ui.visible(menu, false)
			return
		end
		ui.text(lock, locked() and "Unlock" or "Lock in place")
		ui.place(menu, ui.local_x(view), ui.local_y(view) + ui.height(view) + 2)
		ui.visible(menu, true)
	end)
end

function mui_sneak_mount(layer)
	local view = ui.load("sneak.xml")
	pill = ui.find(view, "sneak_pill") or view
	accent = ui.find(view, "sneak_accent")
	label = ui.find(view, "sneak_label")
	ui.add(layer, pill)
	local ok, saved = pcall(Storage.get, POSITION)
	local x, y
	if ok and type(saved) == "string" then
		x, y = saved:match("^(-?[%d.]+),(-?[%d.]+)$")
	end
	ui.place(pill, tonumber(x) or 8, tonumber(y) or 56)
	ui.tooltip(pill, "Drag to move. Right-click: Lock in place")
	movable(pill, layer)
end

function mui_sneak_apply(playing, cloaked_stat)
	if not playing and in_play then
		Bus.set("sneak", "") -- a new session starts not sneaking
	end
	in_play, cloaked = playing, cloaked_stat or 0
	show()
end

function mui_sneak_tick()
	show()
end
