-- Modern Telegraph (role prk.telegraph): the built-in announcement logic (server colour, fade
-- in and out), with one plain black shadow as Modern Zone Notice instead of the purple glow.
local root = ui.load("root.xml")
ui.root(root)

local fade_fraction = 0.15
local top_fraction = 0.15
local SIDE_MARGIN = 40
local shadow_passes = {
	{ x = 2, y = 2, color = "#000000" },
}
local showing = nil

local function hide()
	if not showing then
		return
	end
	for _, shadow in ipairs(showing.shadows) do
		ui.destroy(shadow)
	end
	ui.destroy(showing.face)
	showing = nil
end

local function text(value, color)
	local view = ui.load("text.xml")
	ui.text(view, value)
	ui.text_color(view, color)
	ui.add(root, view)
	return view
end

local function show(reading)
	hide()
	if reading.duration_ms <= 0 or reading.text == "" then
		return
	end
	local shadows = {}
	for index, pass in ipairs(shadow_passes) do
		shadows[index] = text(reading.text, pass.color)
	end
	local color = string.format("#%02X%02X%02X%02X", reading.alpha, reading.red, reading.green, reading.blue)
	showing = {
		born = reading.now_ms,
		duration = reading.duration_ms,
		alpha = reading.alpha / 255,
		face = text(reading.text, color),
		shadows = shadows,
	}
end

local function round_even(value)
	local integer = math.floor(value)
	local fraction = value - integer
	if fraction > 0.5 or fraction == 0.5 and integer % 2 ~= 0 then
		return integer + 1
	end
	return integer
end

function telegraph_apply(reading)
	if reading.arrived then
		show(reading)
	end
	if not showing then
		return
	end
	local elapsed = reading.now_ms - showing.born
	if elapsed >= showing.duration then
		hide()
		return
	end

	local window = math.max(1, round_even(showing.duration * fade_fraction))
	local remaining = showing.duration - elapsed
	local fade = 1
	if elapsed < window then
		fade = elapsed / window
	elseif remaining < window then
		fade = remaining / window
	end
	fade = math.max(0, math.min(1, fade))
	ui.opacity(showing.face, fade)
	if showing.fitted ~= reading.width then
		showing.fitted = reading.width
		local ok, measured = pcall(ui.text_width, showing.face)
		if not ok or not measured or measured <= 0 then measured = ui.desired_width(showing.face) end
		showing.width = math.max(1, math.min(math.ceil(measured) + 4, reading.width - 2 * SIDE_MARGIN))
		ui.size(showing.face, showing.width, -1)
		for _, shadow in ipairs(showing.shadows) do ui.size(shadow, showing.width, -1) end
	end
	local x = math.floor(math.max(0, (reading.width - showing.width) / 2))
	local y = math.floor(reading.height * top_fraction)
	ui.place(showing.face, x, y)
	local alpha = showing.alpha * fade
	for index, pass in ipairs(shadow_passes) do
		local shadow = showing.shadows[index]
		ui.opacity(shadow, alpha * alpha)
		ui.place(shadow, x + pass.x, y + pass.y)
	end
end
