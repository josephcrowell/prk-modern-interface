-- Modern Raid (role prk.raid): the built-in Raid logic and bindings in the Modern frame and
-- palette, with flat team panels, our flat buttons and Modern Team style member lines.
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Theme = ui.require("spiritech.modern-common/theme")
local Buttons = ui.require("spiritech.modern-common/buttons")
local content = ui.load("content.xml")
local rows_host = ui.find(content, "raid_rows")
local convert = Buttons.flat(content, "convert_button")
local locks = Buttons.flat(content, "locks_button")
local TEAMS, LINES, TEAMS_PER_ROW = 6, 6, 2
local TEAM_WIDTH, TEAM_BORDERS = 200, 10
local WIDTH = TEAMS_PER_ROW * (TEAM_WIDTH + TEAM_BORDERS) + Window.CONTENT_SIDES
local LEADER, MEMBER = "#4FB3BF", "#E8ECF1"
local boxes, lines = {}, {}
local control = 0
local row

for team = 1, TEAMS do
	if team % TEAMS_PER_ROW == 1 then
		row = ui.load("row.xml")
		ui.add(rows_host, row)
	end
	local root = ui.load("team.xml")
	ui.add(row, root)
	ui.text(ui.find(root, "team_label"), "Team " .. team)
	boxes[team] = ui.find(root, "team_box")
	lines[team] = {}
	for position = 1, LINES do
		local line = { root = ui.load("line.xml"), token = 0 }
		ui.add(boxes[team], line.root)
		for _, name in ipairs({ "highlight", "highlight_edge", "number", "profession", "level", "member_name", "splitter" }) do
			line[name] = ui.find(line.root, name)
		end
		ui.text(line.number, position .. ".")
		ui.visible(line.splitter, position < LINES)
		lines[team][position] = line
	end
end

local frame = Window.create({
	title = "Raid",
	content = content,
	width = WIDTH,
	resizable = false,
	horizontal = "center",
	vertical = "center",
	template = Theme.WINDOW_TEMPLATE,
	layout = function(window)
		ui.size(window.root, WIDTH, -1)
		ui.size(content, WIDTH - Window.CONTENT_SIDES, -1)
		window:fit_title(WIDTH, true)
	end,
})
ui.root(frame.root)

function raid_initialize(teams)
	for team, reference in ipairs(teams) do
		ui.bind(boxes[team], reference)
	end
end

local function present(line, member)
	local token = member and member.token or 0
	if line.token ~= token then
		ui.cancel_input(line.root)
		line.token = token
	end
	for _, view in ipairs({ line.root, line.number, line.profession, line.level, line.member_name }) do
		ui.bind(view, token)
		ui.action(view, "game.raid.context", token, "right")
	end
	local selected = member ~= nil and member.selected
	ui.visible(line.highlight, selected)
	ui.visible(line.highlight_edge, selected)
	ui.text(line.member_name, member and member.name or "")
	ui.text_color(line.member_name, member and member.leader and LEADER or MEMBER)
	ui.text(line.level, member and tostring(member.level) or "")
	ui.content(line.profession, member ~= nil and member.profession > 0)
	ui.image(line.profession, member and "gfx://GFX_GUI_ICON_PROFESSION_" .. member.profession or "")
end

function raid_apply(state, members)
	if control ~= state.control then
		ui.cancel_input(convert)
		ui.cancel_input(locks)
		control = state.control
	end
	ui.enabled(convert, state.can_convert)
	for _, button in ipairs({ { convert, "game.raid.convert" }, { locks, "game.raid.locks" } }) do
		ui.bind(button[1], control)
		ui.action(button[1], button[2], control, "left")
	end
	local placed = {}
	for _, member in ipairs(members) do
		placed[member.team * LINES + member.position] = member
	end
	for team = 1, TEAMS do
		for position = 1, LINES do
			present(lines[team][position], placed[team * LINES + position])
		end
	end
end
