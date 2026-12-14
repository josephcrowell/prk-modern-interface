-- Modern Knowledge (role prk.knowledge): the built-in Knowledge logic in the Modern frame, with
-- flat dark item cells.
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Grid = ui.require("core.icon_grid")
local Theme = ui.require("spiritech.modern-common/theme")

local REFERENCE_LABEL = "GFX_GUI_REF_ADDON"
local CELL, SPACING = 54, 4
local STEP = CELL + SPACING
local DEFAULT_COLUMNS, DEFAULT_ROWS = 3, 3

local content = ui.load("window.xml")
local grid = ui.find(content, "knowledge_grid")
local entries = {}
local placed = {}
local placed_length = 0
local limit = DEFAULT_COLUMNS * DEFAULT_ROWS
local capacity = limit
local sizing = Grid.slots(limit)
local frame

local cells = Grid.cells({
	host = grid,
	template = "slot.xml",
	binding = function(entry)
		return entry.token
	end,
	icon = function(entry)
		return entry.icon
	end,
	tooltip = function(entry)
		return entry.name
	end,
	overlay = function()
		return REFERENCE_LABEL
	end,
	opacity = function(entry)
		return entry.carried and 0.5 or 1
	end,
})

local function rows_for(height)
	return math.max(1, math.floor((height - 40 + SPACING) / STEP + 0.5))
end

local function floating_columns(window, width, height)
	local docking = window.docking
	if docking and docking.docked then
		width, height = docking.float_width or width, docking.float_height or height
	end
	local _, _, columns = sizing:resolve(width, height, placed_length)
	return columns
end

local function layout(window, width, height)
	local docking = window.docking
	local docked = docking and docking.docked
	local columns = floating_columns(window, width, height)
	local rows
	if docked then
		rows = rows_for(height)
	else
		local min_width, min_height = sizing:size(1, 1, false)
		ui.limits(window.root, min_width, min_height, 4096, 4096)
		width, height, columns, rows = sizing:resolve(width, height, placed_length)
	end
	capacity = math.max(columns * rows, math.ceil(placed_length / columns) * columns)
	ui.size(grid, columns * STEP - SPACING, -1)
	window:fit_title(width, columns >= 3)
	ui.request_size(window.root, width, height)
	window:fit_content(width, height)
	cells:show(placed, capacity, placed_length)
end

local initial_width, initial_height = sizing:size(DEFAULT_COLUMNS, DEFAULT_ROWS, false)
frame = Window.create({
	title = "Knowledge",
	content = content,
	x = 10,
	y = 174,
	width = initial_width,
	height = initial_height,
	layout = layout,
	docked_by_default = true,
	template = Theme.WINDOW_TEMPLATE,
})
ui.root(frame.root)

function knowledge_apply(snapshot, slots)
	entries = snapshot
	placed = {}
	placed_length = 0
	for _, entry in ipairs(entries) do
		placed[entry.slot] = entry
		placed_length = math.max(placed_length, entry.slot)
	end
	if slots ~= limit then
		limit = slots
		sizing = Grid.slots(limit)
	end
	frame:resize(ui.chosen_width(frame.root), ui.chosen_height(frame.root))
end

cells:show(placed, capacity, placed_length)
