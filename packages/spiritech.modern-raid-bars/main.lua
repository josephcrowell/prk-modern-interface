-- Modern Raid Bars (role prk.raid-bars): the built-in RaidBar logic on our panel, with drawn
-- health (green, amber, red as Modern Team) and nano bars; faded while out of view (as Notum's).
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Vitals = ui.require("character.vitals")
local root = ui.load("window.xml")
ui.root(root)
local locked = false
ui.require("core.move").attach(root, { enabled = function() return not locked end })

function raid_bar_lock(value)
	locked = value
end
local profession = ui.find(root, "profession")
local name = ui.find(root, "member_name")
local missing = ui.find(root, "health_missing")
local health = ui.find(root, "health_bar")
local health_fill = ui.find(root, "health_fill")
local nano = ui.find(root, "nano_bar")
local nano_fill = ui.find(root, "nano_fill")
local BAR_WIDTH = 168 -- as window.xml
local GREEN, AMBER, RED = "#3E8A58", "#B5852B", "#A33434"
local OUT_OF_VIEW_OPACITY = 0.5

local function bar(view, fill, label, value, maximum, shown)
	local fraction = Vitals.fraction(value, maximum)
	local pixels = math.floor(BAR_WIDTH * fraction + 0.5)
	ui.visible(fill, pixels > 0)
	ui.size(fill, math.max(1, pixels), -1)
	Vitals.tooltip(view, label, value, maximum, shown)
	return fraction
end

function raid_bar_apply(member)
	local shown = member.in_view
	ui.text(name, member.name)
	ui.content(profession, member.profession > 0)
	ui.image(profession, member.profession > 0 and "gfx://GFX_GUI_ICON_PROFESSION_" .. member.profession or "")
	ui.opacity(root, shown and 1 or OUT_OF_VIEW_OPACITY)
	local known = member.health ~= nil and member.max_health ~= nil
	ui.text(missing, known and tostring(shown and member.health - member.max_health or 0) or "--")
	local fraction = bar(health, health_fill, "Health", shown and member.health or 0, member.max_health, shown)
	ui.fill_color(health_fill, fraction < 0.25 and RED or fraction < 0.5 and AMBER or GREEN)
	bar(nano, nano_fill, "Nano", shown and member.nano or 0, member.max_nano, shown)
end
