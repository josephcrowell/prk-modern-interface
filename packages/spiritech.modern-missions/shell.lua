-- Missions and Info from one package (as Notum Dovvetech's Mission Hub), so Info can save each
-- mission briefing it shows and Missions can show it. Each role runs in its own VM and only
-- learns which it is from its first callback, but the client wants a root mounted at load: an
-- empty frame is mounted here and the first window to arrive fills it (mui_missions_window).
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
ui.require("spiritech.modern-common/theme")
local Window = ui.require("core.window")
local frame, layout_fn, adopted

frame = Window.create({
	template = "frame.xml",
	title = "",
	content = ui.load("blank.xml"),
	width = 320,
	height = 200,
	layout = function(window, width, height)
		if layout_fn then return layout_fn(window, width, height) end
		ui.request_size(window.root, width, height)
	end,
})
ui.root(frame.root)

-- options as for Window.create, plus menu entries before Close Window
function mui_missions_window(options)
	if adopted then return frame end
	adopted = true
	local blank = frame.content
	ui.add(frame.content_slot, options.content)
	frame.content = options.content
	if not pcall(ui.destroy, blank) then ui.visible(blank, false) end
	ui.text(ui.find(frame.root, "window_title"), options.title or "")
	if frame.placement and frame.placement.options then
		frame.placement.options.remember_open = options.remember_open ~= false
	end
	if options.menu then
		ui.menu.clear(frame.icon)
		for _, entry in ipairs(options.menu) do
			ui.menu.add(frame.icon, entry.label, entry.checked == true, entry.invoke)
		end
		ui.menu.separator(frame.icon)
		ui.menu.close(frame.icon, frame.root)
	end
	layout_fn = options.layout
	local saved = frame.placement and frame.placement.intended
	if saved then
		frame:resize(saved.width, saved.height)
	else
		if options.horizontal or options.vertical then
			ui.align(frame.root, options.horizontal or "start", options.vertical or "start")
		end
		frame:resize(options.width or 320, options.height or 200)
	end
	return frame
end
