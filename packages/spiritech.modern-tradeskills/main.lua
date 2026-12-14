-- Modern Tradeskills (role prk.tradeskills): the built-in Tradeskill Kit logic in the Modern
-- frame and palette, with flat slots and panels, our flat Clear and Build buttons and our own
-- quality slider (a flat track dragged with ui.on_pointer; stages the quality through
-- game.tradeskills.quality as the built-in slider's observer does).
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Security = ui.require("core.security")
local Grid = ui.require("core.icon_grid")
local Theme = ui.require("spiritech.modern-common/theme")
local Buttons = ui.require("spiritech.modern-common/buttons")
local content = ui.load("content.xml")
local views = { ui.find(content, "source_slot"), ui.find(content, "target_slot"), ui.find(content, "result_slot") }
local slider = ui.find(content, "quality_slider")
local slider_fill = ui.find(content, "quality_fill")
local slider_thumb = ui.find(content, "quality_thumb")
local THUMB_WIDTH, SLIDER_HEIGHT = 9, 13
local redraw_slider
local build = Buttons.flat(content, "build_button")
local clear = Buttons.flat(content, "clear_button")
local context, previous_feedback = 0, nil
local cells = Grid.cells({
	host = content,
	views = views,
	binding = function(entry)
		return entry.token
	end,
	icon = function(entry)
		return entry.icon
	end,
	content = function(entry)
		return entry.content
	end,
	corner = function(entry)
		return entry.count > 1 and tostring(entry.count) or ""
	end,
	tooltip = function(entry)
		return entry.token < 3 and "Click to remove" or ""
	end,
	action = "game.tradeskills.remove",
})
for index, view in ipairs(views) do
	ui.bind(view, index)
end
local function layout(window, width, height)
	width, height = math.max(380, math.min(900, width)), math.max(440, math.min(1000, height))
	ui.limits(window.root, 380, 440, 900, 1000)
	ui.request_size(window.root, width, height)
	window:fit_title(width, true)
	window:fit_content(width, height)
	local inner_width = width - 11 - 6 - 6
	local analyzer_width = (inner_width - 10 - 10) / 3 - 5 - 5
	for _, name in ipairs({ "source_analyzer", "target_analyzer", "result_analyzer" }) do
		ui.size(ui.find(content, name), analyzer_width, -1)
	end
	ui.size(ui.find(content, "build_feedback_text"), inner_width - 5 - 2 - 11 - 1, -1)
	if redraw_slider then redraw_slider() end
end
local frame = Window.create({
	title = "Tradeskill Kit",
	content = content,
	width = 400,
	height = 470,
	horizontal = "center",
	vertical = "center",
	layout = layout,
	template = Theme.WINDOW_TEMPLATE,
})
ui.root(frame.root)
ui.visible(ui.find(content, "quality_row"), false)

-- Our slider: thumb at the progress, fill up to it
local progress_now = 0
local function slider_width()
	local ok, width = pcall(ui.width, slider)
	return ok and width and width > 0 and width or 0
end
local function set_progress(progress)
	progress_now = math.max(0, math.min(1, progress))
	local width = slider_width()
	local at = progress_now * width
	ui.place(slider_thumb, math.floor(math.max(0, math.min(width - THUMB_WIDTH, at - THUMB_WIDTH / 2)) + 0.5), 0)
	local fill = math.floor(at + 0.5)
	ui.limits(slider_fill, fill, SLIDER_HEIGHT, fill, SLIDER_HEIGHT)
	ui.size(slider_fill, fill, SLIDER_HEIGHT)
end
redraw_slider = function() set_progress(progress_now) end
-- Pointer coordinates are on the screen; the slider's own position is ui.x
local function slide(x)
	local width = slider_width()
	if width <= 0 then return end
	set_progress((x - ui.x(slider)) / width)
	local quality = game.tradeskills.quality(progress_now)
	ui.text(ui.find(content, "quality_value"), "QL " .. quality)
	ui.icon(views[3], game.tradeskills.result_icon())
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
local function input_analysis(slot)
	if not slot.content then
		return ""
	end
	local used = slot.processes_known
			and ("Used in " .. slot.processes .. " different " .. (slot.processes == 1 and "process" or "processes"))
		or "Analyzing..."
	return slot.name .. "\nQuality level " .. slot.quality .. "\n" .. used
end
function tradeskills_apply(state, slots, requirements)
	if context ~= state.context then
		ui.cancel_input(content)
	end
	context = state.context
	ui.bind(build, context)
	ui.action(build, "game.tradeskills.build", context, "left")
	ui.bind(clear, context)
	ui.action(clear, "game.tradeskills.clear", context, "left")
	cells:show(slots)
	ui.text(ui.find(content, "source_analyzer"), input_analysis(slots[1]))
	ui.text(ui.find(content, "target_analyzer"), input_analysis(slots[2]))
	ui.visible(ui.find(content, "quality_row"), state.has_result)
	local analysis = ""
	if state.can_build then
		if state.has_result then
			local range = state.low_quality == state.high_quality and tostring(state.high_quality)
				or state.low_quality .. " - " .. state.high_quality
			analysis = state.result_name .. "\nQuality level " .. range
		elseif state.verdict == 1 then
			analysis = "These items cannot be combined."
		elseif state.verdict == 2 and state.minimum_known then
			analysis = "The source must be at least quality level " .. state.minimum .. "."
		elseif state.verdict == 3 then
			local lines = { "Requires:" }
			for _, requirement in ipairs(requirements) do
				lines[#lines + 1] = requirement.name .. " " .. requirement.value
			end
			analysis = table.concat(lines, "\n")
		else
			analysis = "Analyzing..."
		end
	end
	ui.text(ui.find(content, "result_analyzer"), analysis)
	ui.enabled(build, state.can_build)
	if state.has_result then
		ui.text(ui.find(content, "quality_min"), "QL " .. state.low_quality)
		ui.text(ui.find(content, "quality_max"), "QL " .. state.high_quality)
		ui.text(ui.find(content, "quality_value"), "QL " .. state.selected_quality)
		local range = state.high_quality - state.low_quality
		if not sliding then
			set_progress(range > 0 and (state.selected_quality - state.low_quality) / range or 1)
		end
	end
	if previous_feedback ~= state.feedback_revision then
		previous_feedback = state.feedback_revision
		ui.text(ui.find(content, "build_feedback_text"), state.feedback)
		ui.scroll_end(ui.find(content, "build_feedback"))
	end
end

Security.render("tradeskills_apply")
