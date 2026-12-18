-- Modern Agg/Def (role prk.aggdef): the built-in AggDef's logic and bindings in the Modern frame
-- and palette, with our own slider (a flat track dragged with ui.on_pointer; previews through
-- game.aggdef.preview as the built-in slider's observer does). Apply stays the native action.
pcall(ui.require, "mui.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Security = ui.require("core.security")
local Theme = ui.require("mui.modern-common/theme")
local content = ui.load("content.xml")
local slider = ui.find(content, "aggdef_preview")
local slider_fill = ui.find(content, "aggdef_fill")
local slider_thumb = ui.find(content, "aggdef_thumb")
local SLIDER_WIDTH, THUMB_WIDTH = 236, 9 -- as content.xml
local DEF_COLOR, AGG_COLOR = "#6CC8D4", "#F0A050"
local preview_value = ui.find(content, "aggdef_preview_value")
local current_value = ui.find(content, "aggdef_current_value")
local Buttons = ui.require("mui.modern-common/buttons")
local apply = Buttons.flat(content, "aggdef_apply")
local input = ui.find(content, "aggdef_input")
local rows = {}
for _, name in ipairs({ "attack", "recharge", "left_attack", "left_recharge", "nano_cast", "attacker_hit" }) do
	rows[name] = { now = ui.find(content, name .. "_now"), preview = ui.find(content, name .. "_preview") }
end
local full_speed_buttons = {
	{ button = Buttons.flat(content, "aggdef_cap_melee"), field = "melee" },
	{ button = Buttons.flat(content, "aggdef_cap_ranged"), field = "ranged" },
	{ button = Buttons.flat(content, "aggdef_cap_physical"), field = "physical" },
}

local AGGDEF_MIN = -100
local AGGDEF_MAX = 100
local WIDTH = 330
local dragged = nil
local typed = nil

local function progress_of(value)
	return (value - AGGDEF_MIN) / (AGGDEF_MAX - AGGDEF_MIN)
end

local function value_of(progress)
	return math.floor(AGGDEF_MIN + progress * (AGGDEF_MAX - AGGDEF_MIN) + 0.5)
end

-- Our slider: thumb at the progress, fill from the centre to it (DEF teal, AGG orange)
local function set_progress(progress)
	progress = math.max(0, math.min(1, progress))
	local centre = SLIDER_WIDTH / 2
	local at = progress * SLIDER_WIDTH
	ui.place(slider_thumb, math.floor(math.max(0, math.min(SLIDER_WIDTH - THUMB_WIDTH, at - THUMB_WIDTH / 2)) + 0.5), 0)
	local left, width = math.min(centre, at), math.abs(at - centre)
	width = math.floor(width + 0.5)
	ui.limits(slider_fill, width, 6, width, 6)
	ui.size(slider_fill, width, 6)
	ui.place(slider_fill, math.floor(left + 0.5), 6)
	ui.fill_color(slider_fill, at < centre and DEF_COLOR or AGG_COLOR)
end

local function describe(value)
	if value > 0 then
		return "Aggressive " .. tostring(value) .. "%"
	elseif value < 0 then
		return "Defensive " .. tostring(-value) .. "%"
	end
	return "Balanced"
end

local function seconds(milliseconds)
	if milliseconds < 0 then
		return "--"
	end
	return string.format("%.2f s", milliseconds / 1000)
end

local function signed_seconds(milliseconds)
	return string.format("%+.2f s", milliseconds / 1000)
end

local function points(tenths)
	return string.format("+%.1f%%", tenths / 10)
end

local function show(row, current, preview, format)
	ui.text(row.now, format(current))
	ui.text(row.preview, format(preview))
	ui.text_color(row.preview, current == preview and "#E8ECF1" or "#F0C060")
end

local frame = Window.create({
	template = Theme.WINDOW_TEMPLATE,
	title = "Agg/Def",
	content = content,
	resizable = false,
	horizontal = "center",
	vertical = "center",
	layout = function(window)
		ui.limits(window.root, 64, 49, 4096, 4096)
		ui.size(window.root, WIDTH, -1)
		ui.size(content, WIDTH - 11, -1)
		window:fit_title(WIDTH, true)
	end,
})
ui.root(frame.root)

local function preview(value)
	dragged = value
	ui.text(preview_value, "Preview: " .. describe(value))
	game.aggdef.preview(value)
end

-- Pointer coordinates are on the screen; the slider's own position is ui.x
local function slide(x)
	local progress = (x - ui.x(slider)) / SLIDER_WIDTH
	progress = math.max(0, math.min(1, progress))
	typed = nil
	set_progress(progress)
	preview(value_of(progress))
end

local sliding = false
ui.on_pointer(slider, function(phase, x)
	if phase == "start" then
		ui.capture_pointer(slider)
		sliding = true
		slide(x)
	elseif sliding and (phase == "move" or phase == "end") then
		slide(x)
	end
	if phase == "end" or phase == "cancel" then
		sliding = false
	end
end)

ui.on_text_changed(input, function(text)
	local value = tonumber(text)
	if value == nil or value ~= math.floor(value) or value < AGGDEF_MIN or value > AGGDEF_MAX then
		return
	end
	typed = value
	set_progress(progress_of(value))
	preview(value)
end)

for _, entry in ipairs(full_speed_buttons) do
	ui.on_click(entry.button, function()
		local value = entry.value
		if value ~= nil and value >= AGGDEF_MIN then
			typed = nil
			set_progress(progress_of(value))
			preview(value)
		end
	end)
end

local function full_speed_tooltip(value, field, in_combat)
	if value < AGGDEF_MIN then
		return "Your weapon does not use " .. field .. " initiative. With two weapons, the right-hand one counts"
	elseif in_combat then
		return "Not available in combat"
	end
	return "Previews " .. describe(value) .. ", the most defensive setting at which your weapon attacks and recharges in 1 second. With two weapons, the right-hand one counts"
end

local function show_full_speed(full_speed)
	for _, entry in ipairs(full_speed_buttons) do
		local value = full_speed[entry.field]
		local usable = value >= AGGDEF_MIN and not full_speed.in_combat
		entry.value = usable and value or nil
		ui.enabled(entry.button, usable)
		ui.tooltip(entry.button, full_speed_tooltip(value, entry.field, full_speed.in_combat))
	end
end

function aggdef_configure(reference)
	ui.bind(apply, reference)
	ui.action(apply, "game.aggdef.apply", reference, "left")
end

function aggdef_apply(current, preview, full_speed)
	if preview.aggdef ~= dragged then
		dragged = nil
		set_progress(progress_of(preview.aggdef))
	end
	if preview.aggdef ~= typed then
		typed = nil
		ui.text(input, tostring(preview.aggdef))
	end
	ui.text(preview_value, "Preview: " .. describe(preview.aggdef))
	ui.text(current_value, "Your setting: " .. describe(current.aggdef))
	ui.enabled(apply, preview.aggdef ~= current.aggdef)
	show(rows.attack, current.attack_ms, preview.attack_ms, seconds)
	show(rows.recharge, current.recharge_ms, preview.recharge_ms, seconds)
	show(rows.left_attack, current.left_attack_ms, preview.left_attack_ms, seconds)
	show(rows.left_recharge, current.left_recharge_ms, preview.left_recharge_ms, seconds)
	show(rows.nano_cast, current.nano_cast_ms, preview.nano_cast_ms, signed_seconds)
	show(rows.attacker_hit, current.attacker_hit_tenths, preview.attacker_hit_tenths, points)
	show_full_speed(full_speed)
end

Security.render("aggdef_apply")
