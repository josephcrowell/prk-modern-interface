-- Modern Battle Station map (role prk.battlestation-map): the built-in BattlestationMap's
-- logic, with its native map sprites, on a flat Modern panel. The role name follows the
-- client's pattern; the client does not offer it yet, so this package only loads once it does.
local root = ui.load("content.xml")
ui.root(root)
ui.require("core.move").attach(root)
local red_score = ui.find(root, "red_score")
local blue_score = ui.find(root, "blue_score")
local surface = ui.find(root, "map_surface")
local view = game.map_surface
view.attach(surface, false)
local stars = {
	red = "GFX_GUI_BS_REDSTAR",
	blue = "GFX_GUI_BS_BLUESTAR",
	neutral = "GFX_GUI_BS_WHITESTAR",
}
local player_graphic = "GFX_GUI_MAP_ARROW"
local screen_share = 0.1
local top = 30
local shown_width = 0

function battlestation_map_place(screen_width)
	shown_width = math.floor(screen_width * screen_share)
	ui.place(root, math.floor((screen_width - shown_width) / 2), top)
end

function battlestation_map_apply(map, points)
	ui.text(red_score, tostring(map.red))
	ui.text(blue_score, tostring(map.blue))
	local scale = map.width > 0 and shown_width / map.width or 0
	local shown_height = math.floor(map.height * scale)
	ui.size(root, shown_width, shown_height)
	ui.size(surface, shown_width, shown_height)
	view.markers_begin()
	if scale > 0 then
		view.sprite(map.graphic, shown_width / 2, shown_height / 2, 0, scale)
		for _, star in ipairs(points) do
			view.sprite(stars[star.side], star.x * scale, star.y * scale, 0, scale)
		end
		if map.has_player then
			view.sprite(player_graphic, map.player_x * scale, map.player_y * scale, map.player_facing, 1)
		end
	end
	view.markers_end()
end
