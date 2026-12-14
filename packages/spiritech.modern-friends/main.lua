-- Modern Friends (role prk.friends): the built-in Friends logic and bindings in the Modern frame
-- and palette, with our flat Add button, flat input box, checkbox and note controls.
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Table = ui.require("core.table")
local Theme = ui.require("spiritech.modern-common/theme")
local Buttons = ui.require("spiritech.modern-common/buttons")
local content = ui.load("content.xml")
local name = ui.find(content, "friend_name")
local add = Buttons.flat(content, "friend_add")
game.friends.name_field(name)

local function create_notes(cell)
	cell.host = ui.find(cell.root, "chips")
	cell.add = ui.find(cell.root, "add_note")
	cell.notes = {}
end

local function update_notes(cell, entry)
	local notes = entry and entry.notes or {}
	while #cell.notes > #notes do
		ui.destroy(cell.notes[#cell.notes].root)
		cell.notes[#cell.notes] = nil
	end
	while #cell.notes < #notes do
		local root = ui.load("note.xml")
		ui.add(cell.host, root)
		cell.notes[#cell.notes + 1] = {
			root = root,
			text = ui.find(root, "text"),
			remove = ui.find(root, "remove"),
		}
	end
	for index, note in ipairs(notes) do
		local chip = cell.notes[index]
		ui.text(chip.text, note.text)
		ui.bind(chip.remove, note.token)
		ui.action(chip.remove, "game.friends.remove_note", note.token, "left")
	end
	ui.bind(cell.add, entry and entry.token or 0)
	ui.action(cell.add, "game.friends.prompt_note", entry and entry.token or 0, "left")
end

local list = Table.create({
	host = ui.find(content, "friend_list"),
	default_sort = "status",
	tie = function(left, right)
		local a, b = string.lower(left.name), string.lower(right.name)
		return a == b and 0 or (a < b and -1 or 1)
	end,
	binding = function(entry)
		return entry.token
	end,
	columns = {
		{
			id = "name",
			title = "Name",
			width = 110,
			text = function(entry)
				return entry.display_name
			end,
			value = function(entry)
				return string.lower(entry.name)
			end,
		},
		{
			id = "profession",
			title = "Profession",
			width = 90,
			text = function(entry)
				return entry.profession
			end,
			value = function(entry)
				return string.lower(entry.profession)
			end,
		},
		{
			id = "level",
			title = "Level",
			width = 40,
			kind = "custom",
			template = "level.xml",
			value = function(entry)
				return entry.level
			end,
			create = function(cell)
				cell.label = ui.find(cell.root, "level")
			end,
			update = function(cell, entry)
				ui.text(cell.label, entry and entry.level_known and tostring(entry.level) or "")
			end,
		},
		{
			id = "location",
			title = "Location",
			width = 130,
			text = function(entry)
				return entry.location
			end,
			value = function(entry)
				return string.lower(entry.location)
			end,
		},
		{
			id = "status",
			title = "Status",
			width = 55,
			text = function(entry)
				return entry.online and "Online" or "Offline"
			end,
			value = function(entry)
				return entry.online and 0 or 1
			end,
			color = function(entry)
				return entry.online and "#8FCF9A" or "#8B95A3"
			end,
		},
		{
			id = "notify",
			title = "Notify",
			width = 45,
			alignment = "center",
			kind = "custom",
			template = "notify.xml",
			value = function(entry)
				return entry.notify and 0 or 1
			end,
			create = function(cell)
				cell.toggle = ui.find(cell.root, "notify")
				cell.checked = ui.find(cell.root, "notify_checked")
				cell.unchecked = ui.find(cell.root, "notify_unchecked")
			end,
			update = function(cell, entry)
				local shown = entry ~= nil and entry.notify
				ui.visible(cell.checked, shown)
				ui.visible(cell.unchecked, not shown)
				ui.bind(cell.toggle, entry and entry.token or 0)
				ui.action(cell.toggle, "game.friends.toggle_notify", entry and entry.token or 0, "left")
			end,
		},
		{
			id = "notes",
			title = "Notes",
			width = 240,
			kind = "custom",
			template = "notes.xml",
			create = create_notes,
			update = update_notes,
		},
	},
})
local frame = Window.create({
	template = Theme.WINDOW_TEMPLATE,
	title = "Friends",
	content = content,
	width = 777,
	height = 240,
	horizontal = "center",
	vertical = "center",
	layout = function(window, width, height)
		ui.limits(window.root, Window.MINIMUM_WIDTH, 120, 1400, 1200)
		width, height = math.max(Window.MINIMUM_WIDTH, math.min(1400, width)), math.max(120, math.min(1200, height))
		ui.request_size(window.root, width, height)
		window:fit_title(width, true)
		window:fit_content(width, height)
		list.width = width - 19
	end,
})
ui.root(frame.root)

function friends_configure(reference)
	ui.bind(add, reference)
	ui.action(add, "game.friends.add", reference, "left")
end

function friends_apply(friends, notes)
	local by_token = {}
	for _, friend in ipairs(friends) do
		friend.notes = {}
		by_token[friend.token] = friend
	end
	for _, note in ipairs(notes) do
		local friend = by_token[note.friend]
		if friend then
			friend.notes[#friend.notes + 1] = note
		end
	end
	list:show(friends)
end
