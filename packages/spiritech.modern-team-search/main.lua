-- Modern Team Search (role prk.team-search): the built-in Looking for Team logic in the Modern
-- frame and palette, with our flat buttons (Looking for team shows blue while listed) and a flat
-- description box.
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Table = ui.require("core.table")
local Theme = ui.require("spiritech.modern-common/theme")
local Buttons = ui.require("spiritech.modern-common/buttons")
local content = ui.load("content.xml")
local side_button = ui.find(content, "side_button")
local location_button = ui.find(content, "location_button")
local profession_button = ui.find(content, "profession_button")
local search = Buttons.flat(content, "search_button")
local invite = Buttons.flat(content, "invite_button")
local tell = Buttons.flat(content, "tell_button")
local listing = Buttons.flat(content, "listing_button")
local description = ui.find(content, "description")
local ANY_SIDE, ANY_PROFESSION, RUBI_KA = -1, 0, 2
local locations = {
	{ id = 0, label = "This playfield" },
	{ id = 1, label = "Anywhere" },
	{ id = RUBI_KA, label = "Rubi-Ka" },
	{ id = 3, label = "Shadowlands" },
}
local function stored(key, default)
	return tonumber(ui.preference.read(key)) or default
end
local filter = {
	side = stored("selected_side", ANY_SIDE),
	profession = stored("selected_profession", ANY_PROFESSION),
	location = stored("selected_location", RUBI_KA),
}
local text = ui.preference.read("description")
local seekers, selected, state = {}, 0, nil
local refresh

local function send_filter()
	game.team_search.filter(filter.side, filter.profession, filter.location)
end

local function dropdown(button, choices, field, key)
	local shown = choices[1]
	for _, choice in ipairs(choices) do
		if choice.id == filter[field] then
			shown = choice
		end
	end
	local function show(choice)
		for index, other in ipairs(choices) do
			ui.menu.checked(button, index, other.id == choice.id)
		end
		ui.text(button, choice.label)
		filter[field] = choice.id
	end
	for _, choice in ipairs(choices) do
		ui.menu.add(button, choice.label, false, function()
			show(choice)
			ui.preference.write(key, tostring(choice.id), "int")
			send_filter()
		end)
	end
	show(shown)
end

local function with_any(any_id, choices)
	local all = { { id = any_id, label = "Any" } }
	for _, choice in ipairs(choices) do
		all[#all + 1] = choice
	end
	return all
end

local function text_of(field)
	return function(entry)
		return entry[field]
	end
end

local function lower(field)
	return function(entry)
		return string.lower(entry[field])
	end
end

local seeker_table = Table.create({
	host = ui.find(content, "seeker_list"),
	fit_columns = true,
	columns = {
		{ id = "name", title = "Name", width = 110, minimum = 100, text = text_of("name"), value = lower("name") },
		{
			id = "level",
			title = "Level",
			width = 52,
			minimum = 52,
			alignment = "right",
			text = function(entry)
				return tostring(entry.level)
			end,
			value = text_of("level"),
		},
		{ id = "side", title = "Side", width = 70, minimum = 56, text = text_of("side"), value = lower("side") },
		{
			id = "profession",
			title = "Profession",
			width = 112,
			minimum = 112,
			text = text_of("profession_name"),
			value = lower("profession_name"),
		},
		{ id = "location", title = "Location", width = 120, minimum = 96, text = text_of("location"), value = lower("location") },
		{
			id = "description",
			title = "Description",
			width = 200,
			minimum = 132,
			text = text_of("description"),
			value = lower("description"),
		},
	},
	default_sort = "name",
	binding = function(entry)
		return entry.token
	end,
	tooltip = function(entry)
		return table.concat({ entry.name, entry.profession_name, entry.location, entry.description }, "\n")
	end,
	selected = function(entry)
		return entry.token == selected
	end,
	activate = function(entry)
		selected = entry.token
		refresh()
	end,
})

local function bind_seeker_action(button, command)
	ui.bind(button, selected)
	if selected ~= 0 then
		ui.action(button, command, selected, "left")
	end
end

refresh = function()
	ui.enabled(invite, selected ~= 0 and state ~= nil and state.can_invite)
	ui.enabled(tell, selected ~= 0)
	bind_seeker_action(invite, "game.team_search.invite")
	bind_seeker_action(tell, "game.team_search.tell")
	seeker_table:show(seekers)
end

local function layout(window, width, height)
	width = math.max(640, math.min(1200, width))
	height = math.max(320, math.min(1000, height))
	ui.limits(window.root, 640, 320, 1200, 1000)
	ui.request_size(window.root, width, height)
	window:fit_title(width, true)
	window:fit_content(width, height)
	seeker_table:set_width(width - 27)
	seeker_table:show(seekers)
end

local frame = Window.create({
	title = "Looking for Team",
	content = content,
	width = 680,
	height = 360,
	horizontal = "center",
	vertical = "center",
	layout = layout,
	template = Theme.WINDOW_TEMPLATE,
})
ui.root(frame.root)
dropdown(location_button, locations, "location", "selected_location")
ui.text(description, text)
ui.on_text_changed(description, function(value)
	text = value
	ui.preference.write("description", value, "text")
	game.team_search.describe(value)
end)
game.team_search.describe(text)
refresh()

function team_search_choices(sides, professions)
	dropdown(side_button, with_any(ANY_SIDE, sides), "side", "selected_side")
	dropdown(profession_button, with_any(ANY_PROFESSION, professions), "profession", "selected_profession")
	send_filter()
end

function team_search_apply(next_state, next_seekers)
	if state == nil or state.control ~= next_state.control then
		ui.bind(search, next_state.control)
		ui.action(search, "game.team_search.search", next_state.control, "left")
		ui.bind(listing, next_state.control)
		ui.action(listing, "game.team_search.listing", next_state.control, "left")
	end
	state = next_state
	local still_present = false
	for _, entry in ipairs(next_seekers) do
		still_present = still_present or entry.token == selected
	end
	if not still_present then
		selected = 0
	end
	seekers = next_seekers
	ui.enabled(search, state.can_search)
	ui.text(search, state.searching and "Searching..." or "Search")
	ui.selected(listing, state.listed)
	if state.description ~= text then
		text = state.description
		ui.text(description, text)
		ui.preference.write("description", text, "text")
	end
	refresh()
end
