-- Modern Loot Roll (role prk.loot-roll): the built-in LootRoll logic, commands and texts, on
-- flat Modern cards. The item cell has the rarity outline and glow under the icon, the timer
-- is a drawn bar, and the buttons are Modern flat buttons.
local Buttons = ui.require("mui.modern-common/buttons")

local root = ui.load("root.xml")
ui.root(root)
local list = ui.find(root, "loot_roll_cards")
local CHOICE_NAMES = { need = "Need", greed = "Greed" }
local DECISIONS = {
	{ name = "take", tooltip = "Put it in your inventory" },
	{ name = "release", tooltip = "Leave it on the remains, free to loot" },
	{ name = "forfeit", tooltip = "Pass it to the next highest roller" },
}
local OUTLINE, NAME, STATUS_OPEN, STATUS_DONE = "#2A3039", "#E8ECF1", "#A3ADBA", "#9FE0A0"
local TIMER_HEIGHT, TIMER_FALLBACK = 14, 128
local views = {}

local function create()
	local card = ui.load("card.xml")
	ui.add(list, card)
	local function find(name)
		return ui.find(card, name)
	end
	local entry = {
		root = card,
		cell = find("loot_roll_cell"),
		outline = find("loot_roll_outline"),
		glow = find("loot_roll_glow"),
		icon = find("loot_roll_icon"),
		name = find("loot_roll_name"),
		ql = find("loot_roll_ql"),
		choices = find("loot_roll_choices"),
		close_slot = find("loot_roll_close_slot"),
		close = find("loot_roll_close"),
		decisions = find("loot_roll_decisions"),
		timer = find("loot_roll_timer"),
		track = find("loot_roll_track"),
		fill = find("loot_roll_fill"),
		seconds = find("loot_roll_seconds"),
		status = find("loot_roll_status"),
	}
	for _, name in ipairs({ "need", "greed", "pass", "take", "release", "forfeit" }) do
		entry[name] = Buttons.flat(card, "loot_roll_" .. name)
	end
	return entry
end

local function status_of(card)
	if card.result ~= "" then
		return card.result
	end
	if card.won then
		return "You won this NODROP item. Choose nothing and you take it."
	end
	if card.choice == "" then
		return ""
	end
	local chose = card.choice == "pass" and "You passed." or "You chose " .. CHOICE_NAMES[card.choice] .. "."
	if card.waiting == 0 then
		return chose
	end
	return chose .. " Waiting on " .. card.waiting .. " more."
end

local function rarity_glow(color)
	if type(color) ~= "string" or #color ~= 7 then return "" end
	return "#A0" .. color:sub(2)
end

local function present(entry, card)
	ui.text(entry.name, card.name)
	ui.text_color(entry.name, card.name_color ~= "" and card.name_color or NAME)
	ui.text(entry.ql, "QL " .. card.ql)
	ui.icon(entry.icon, card.icon)
	ui.content(entry.icon, true)
	local glow = rarity_glow(card.glow_color)
	ui.fill_color(entry.outline, glow ~= "" and card.glow_color or OUTLINE)
	ui.fill_color(entry.glow, glow)
	for _, view in ipairs({ entry.cell, entry.icon, entry.name, entry.ql }) do
		ui.bind(view, card.item)
		ui.action(view, "game.loot_roll.inspect", card.item, "left")
		ui.cursor(view, "inspect")
		ui.tooltip(view, card.name)
	end
	local open = card.result == ""
	local rolling = open and not card.won
	local deciding = open and card.won
	ui.visible(entry.choices, rolling)
	ui.visible(entry.close_slot, not deciding)
	ui.visible(entry.decisions, deciding)
	ui.visible(entry.timer, open)
	if deciding then
		for _, decision in ipairs(DECISIONS) do
			local button = entry[decision.name]
			ui.bind(button, card.roll)
			ui.action(button, "game.loot_roll." .. decision.name, card.roll, "left")
			ui.tooltip(button, decision.tooltip)
		end
	end
	if not deciding then
		ui.bind(entry.close, card.roll)
		ui.action(entry.close, "game.loot_roll.close", card.roll, "left")
		ui.tooltip(entry.close, rolling and card.choice == "" and "Pass and hide" or "Hide")
	end
	if rolling then
		ui.bind(entry.need, card.roll)
		ui.action(entry.need, "game.loot_roll.need", card.roll, "left")
		ui.bind(entry.greed, card.roll)
		ui.action(entry.greed, "game.loot_roll.greed", card.roll, "left")
		ui.bind(entry.pass, card.roll)
		ui.action(entry.pass, "game.loot_roll.pass", card.roll, "left")
		Buttons.mark(entry.need, card.choice == "need")
		Buttons.mark(entry.greed, card.choice == "greed")
		Buttons.mark(entry.pass, card.choice == "pass")
	end
	local status = status_of(card)
	ui.text(entry.status, status)
	ui.text_color(entry.status, open and STATUS_OPEN or STATUS_DONE)
	ui.visible(entry.status, status ~= "")
end

-- The drawn timer: the fill's width is the share of time left.
local function show_timer(entry, fraction)
	local ok, width = pcall(ui.width, entry.track)
	width = (ok and type(width) == "number" and width > 0) and width or TIMER_FALLBACK
	local filled = math.floor(width * fraction + 0.5)
	ui.visible(entry.fill, filled > 0)
	if filled > 0 then
		ui.limits(entry.fill, filled, TIMER_HEIGHT, filled, TIMER_HEIGHT)
		ui.size(entry.fill, filled, TIMER_HEIGHT)
	end
end

local function animate(now)
	local running = false
	for _, entry in pairs(views) do
		local card = entry.card
		local fraction = 0
		if card.result == "" and card.duration_ms > 0 then
			local left = math.max(0, card.ends_ms - now)
			fraction = math.min(1, left / card.duration_ms)
			show_timer(entry, fraction)
			ui.text(entry.seconds, math.ceil(left / 1000) .. "s")
		end
		running = running or fraction > 0
	end
	if not running then
		ui.stop_updates()
	end
	return running
end

function loot_roll_apply(cards)
	local seen = {}
	for _, card in ipairs(cards) do
		seen[card.id] = true
		local entry = views[card.id]
		if not entry then
			entry = create()
			views[card.id] = entry
		end
		entry.card = card
		present(entry, card)
	end
	for id, entry in pairs(views) do
		if not seen[id] then
			ui.destroy(entry.root)
			views[id] = nil
		end
	end
	if animate(ui.time()) then
		ui.on_update(animate)
	end
end
