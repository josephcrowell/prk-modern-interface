-- Modern Logout Progress (role prk.logout-progress): the built-in LogoutProgress's logic, the
-- countdown in the middle of the screen while logging out, as a flat Modern box with the
-- seconds left and a gold bar filling up (root.xml).
local root = ui.load("root.xml")
ui.root(root)
local fill = ui.find(root, "logout_progress_fill")
local time = ui.find(root, "logout_progress_time")
local BAR_WIDTH = 280 - 10 - 10 -- box width less the side padding in root.xml

function logout_progress_apply(reading)
	local visible = reading.active and reading.duration_ms > 0
	ui.visible(root, visible)
	if visible then
		local fraction = math.max(0, math.min(1, (reading.now_ms - reading.started_ms) / reading.duration_ms))
		local width = math.floor(BAR_WIDTH * fraction + 0.5)
		ui.limits(fill, width, 10, width, 10)
		ui.size(fill, width, 10)
		local left = math.max(0, math.ceil((reading.started_ms + reading.duration_ms - reading.now_ms) / 1000))
		ui.text(time, left .. "s")
	else
		ui.size(fill, 0, 10)
		ui.text(time, "")
	end
end
