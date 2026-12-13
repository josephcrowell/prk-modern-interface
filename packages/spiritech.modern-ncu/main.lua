-- Modern NCU (role prk.ncu) in the Buff Watch layout (watch.lua, after Notum Dovvetech's):
-- ON YOU as draining rows with time left, warnings for buffs about to run out and the icon
-- strip, then ON TARGET with every nano program on your target, yours marked and first. The
-- title shows NCU used / maximum. Right-click cancels a friendly nano program, left-click pins,
-- mutes or hides it, Shift-click shows its description. Options are in the title menu ("i").
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Theme = ui.require("spiritech.modern-common/theme")
local Watch = ui.require("modern_ncu.watch")

local view = { entries = {}, mode = "watch", content = ui.find(ui.load("content.xml"), "ncu_watch") }
local menu = {}
Watch.contribute(view, menu)

local frame = Window.create({
	menu = menu,
	template = Theme.WINDOW_TEMPLATE,
	title = "NCU --/--",
	content = view.content,
	x = 10,
	y = 174,
	width = view.watch_w or 250,
	height = Window.CONTENT_ENDS or 33,
	layout = function(window, width, height)
		Watch.layout(view, window, width, height)
	end,
})
ui.root(frame.root)

function ncu_apply(snapshot, usage)
	local entries = {}
	for _, entry in ipairs(snapshot) do
		if not entry.hidden then
			entries[#entries + 1] = entry
		end
	end
	view.entries = entries
	if usage then
		local used = usage.used_known and tostring(usage.used) or "--"
		local maximum = usage.maximum_known and tostring(usage.maximum) or "--"
		ui.text(ui.find(frame.root, "window_title"), "NCU  " .. used .. " / " .. maximum)
	end
	frame:resize(ui.chosen_width(frame.root), ui.chosen_height(frame.root))
end
