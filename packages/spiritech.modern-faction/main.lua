-- Modern Faction (role prk.faction): the built-in Faction's logic in the Modern frame and palette,
-- with drawn bars (green rising, red falling from the right, amber Guardian) in place of PowerBars.
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Theme = ui.require("spiritech.modern-common/theme")
local TITLES_PREFERENCE = "TitlesShown"
local content = ui.load("content.xml")
local BAR_INNER, BAR_HEIGHT = 184, 18 -- as content.xml
local RISING, FALLING, GUARDIAN = "#3E8A58", "#A33434", "#B5852B"
local WIDTH = 212
local rows = {}
for _, row in ipairs({
	{ key = "guardian", single = true },
	{ key = "followers" },
	{ key = "operators" },
	{ key = "unredeemed" },
	{ key = "devoted" },
	{ key = "conservers" },
	{ key = "redeemed" },
}) do
	rows[row.key] = {
		root = ui.find(content, row.key),
		fill = ui.find(content, row.key .. "_fill"),
		single = row.single,
		value = ui.find(content, row.key .. "_value"),
	}
end

local titles = ui.preference.read(TITLES_PREFERENCE) == "true"
local latest = {}
local frame
local TITLES_ITEM = 1

local function fill(standing)
	local span = standing.band_maximum - standing.band_minimum
	if span <= 0 then
		return 0
	end
	local within = math.max(0, math.min(1, (standing.value - standing.band_minimum) / span))
	return standing.value < 0 and 1 - within or within
end

local function caption(standing)
	if not standing.known then
		return "--"
	end
	if titles and standing.title ~= "" then
		return standing.title
	end
	return tostring(standing.value)
end

-- Bar: rising fills from the left, falling from the right
local function draw(row, progress, falling)
	local width = math.floor(BAR_INNER * progress + 0.5)
	ui.visible(row.fill, width > 0)
	ui.limits(row.fill, width, BAR_HEIGHT, width, BAR_HEIGHT)
	ui.size(row.fill, width, BAR_HEIGHT)
	ui.place(row.fill, falling and 1 + BAR_INNER - width or 1, 1)
	ui.fill_color(row.fill, row.single and GUARDIAN or falling and FALLING or RISING)
end

local function show(standing)
	local row = rows[standing.key]
	local falling = not row.single and standing.known and standing.value < 0
	draw(row, standing.known and fill(standing) or 0, falling)
	ui.text(row.value, caption(standing))
end

local function show_titles(shown)
	titles = shown
	ui.preference.write(TITLES_PREFERENCE, tostring(shown), "bool")
	ui.menu.checked(frame.icon, TITLES_ITEM, shown)
	for _, standing in ipairs(latest) do
		show(standing)
	end
end

frame = Window.create({
	template = Theme.WINDOW_TEMPLATE,
	title = "Faction",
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
	menu = {
		{
			label = "Show titles",
			checked = titles,
			invoke = function()
				show_titles(not titles)
			end,
		},
	},
})
ui.root(frame.root)

local function toggle_titles()
	show_titles(not titles)
end

for _, row in pairs(rows) do
	draw(row, 0, false)
	ui.on_click(row.root, toggle_titles)
	ui.on_pointer_release(row.root, "right", toggle_titles)
end

function faction_apply(standings)
	latest = standings
	for _, standing in ipairs(standings) do
		show(standing)
	end
end
