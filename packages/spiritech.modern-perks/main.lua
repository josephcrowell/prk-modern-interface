-- Modern Perks (role prk.perks): the built-in Perks logic and bindings in the Modern frame and
-- palette, with flat tabs and rows, our flat Remove Perk button and a drawn cooldown bar.
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Security = ui.require("core.security")
local Theme = ui.require("spiritech.modern-common/theme")
local Buttons = ui.require("spiritech.modern-common/buttons")
local content = ui.load("content.xml")
local lines_host = ui.find(content, "perk_lines")
local columns = { ui.find(content, "perk_column_0"), ui.find(content, "perk_column_1") }
local line_rows, perk_rows = {}, {}
local remove = Buttons.flat(content, "perk_remove")
local cooldown_track = ui.find(content, "perk_cooldown_track")
local cooldown_fill = ui.find(content, "perk_cooldown_fill")
local control = 0
local ORB = { [0] = "#8FCF9A", [1] = "#8B95A3" }
local function layout(window, width, height)
	width, height = math.max(724, math.min(1448, width)), math.max(340, math.min(680, height))
	ui.limits(window.root, 724, 340, 1448, 680)
	ui.request_size(window.root, width, height)
	window:fit_content(width, height)
	window:fit_title(width, false)
end
local frame = Window.create({
	title = "Perk Window",
	content = content,
	width = 724,
	height = 340,
	horizontal = "center",
	vertical = "center",
	layout = layout,
	template = Theme.WINDOW_TEMPLATE,
})
ui.image(frame.icon, "gfx://GFX_GUI_WINDOW_ICON_PERKS")
local tabs = {}
for index, name in ipairs({ "profession", "group", "general" }) do
	local tab = ui.find(content, "perk_tab_" .. name)
	tabs[index] = tab
	ui.on_click(tab, function()
		game.perks.select_tab(index - 1)
	end)
end
ui.root(frame.root)
local function create_row(is_line)
	local root = ui.load("row.xml")
	local row = {
		root = root,
		button = ui.find(root, "perk_row_button"),
		label = ui.find(root, "perk_row_label"),
		orb = ui.find(root, "perk_row_orb"),
	}
	ui.on_click(row.button, function()
		if row.entry then
			if is_line then
				game.perks.select_line(row.entry.token)
			end
		end
	end)
	return row
end
local function fill(rows, entries, is_line)
	local previous = {}
	for index, row in ipairs(rows) do
		previous[index] = row.entry
	end
	entries = Security.pin(entries, previous, function(entry)
		return entry.token
	end)
	while #rows > #entries do
		ui.destroy(rows[#rows].root)
		rows[#rows] = nil
	end
	while #rows < #entries do
		rows[#rows + 1] = create_row(is_line)
	end
	local per_column = math.max(5, math.ceil(#entries / 2))
	for index, entry in ipairs(entries) do
		local row = rows[index]
		if not row.entry or row.entry.token ~= entry.token then
			ui.cancel_input(row.root)
		end
		row.entry = entry
		ui.bind(row.button, entry.token)
		if not is_line then
			ui.action(row.button, "game.perks.train", entry.token, "left")
		end
		ui.text(row.label, entry.label)
		ui.text_color(row.label, entry.alien and "#8FCF9A" or "#E8ECF1")
		ui.fill_color(row.orb, ORB[entry.orb] or "#FF7A70")
		ui.selected(row.button, is_line and entry.selected or not is_line and entry.orb == 0)
		ui.tooltip(row.button, entry.tooltip)
		ui.add(is_line and lines_host or columns[math.min(2, math.floor((index - 1) / per_column) + 1)], row.root)
	end
end
local function points(prefix, values)
	for _, kind in ipairs({ "available", "used" }) do
		ui.visible(ui.find(content, "perk_" .. prefix .. "_" .. kind .. "_row"), values.visible)
		ui.visible(ui.find(content, "perk_" .. prefix .. "_" .. kind .. "_caption"), not values.hidden)
		local text = ui.find(content, "perk_" .. prefix .. "_" .. kind)
		ui.visible(text, not values.hidden)
		ui.text(text, tostring(values[kind]))
	end
end
local function cooldown(fraction)
	local ok, track = pcall(ui.width, cooldown_track)
	local width = math.floor((ok and track or 0) * math.max(0, math.min(1, fraction or 0)) + 0.5)
	ui.limits(cooldown_fill, width, 24, width, 24)
	ui.size(cooldown_fill, width, 24)
end
function perks_apply(state, lines, perks, shadowlands, alien)
	if control ~= state.control then
		ui.cancel_input(remove)
	end
	control = state.control
	ui.bind(remove, control)
	ui.action(remove, "game.perks.remove", control, "left")
	for index, tab in ipairs(tabs) do
		ui.selected(tab, index - 1 == state.tab)
	end
	fill(line_rows, lines, true)
	fill(perk_rows, perks, false)
	ui.text(ui.find(content, "perk_header"), state.header)
	points("sl", shadowlands)
	points("ai", alien)
	ui.tooltip(remove, state.remove_tooltip)
	ui.tooltip(ui.find(content, "perk_cooldown"), state.cooldown_tooltip)
	ui.enabled(remove, state.can_remove)
	cooldown(state.cooldown)
	ui.text(ui.find(content, "perk_cooldown_text"), state.cooldown_text)
end

Security.render("perks_apply")
