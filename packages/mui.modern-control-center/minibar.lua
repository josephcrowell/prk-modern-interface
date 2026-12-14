ui.define("control_center.minibar", function()
	local Minibar = {}

	-- Returns the minibar view and, per button name, a painter(open) showing the -selected images
	-- while that button's window is open and -normal / -hover otherwise.
	function Minibar.create(parent, windows, bind_window)
		local root = ui.load("minibar.xml")
		local column = ui.require("core.hud_column")
		ui.size(root, column.WIDTH, column.TOP)
		ui.add(parent, root)
		local painters = {}
		for _, entry in ipairs({
			{ "wear", windows.wear },
			{ "actions", windows.actions },
			{ "missions", windows.missions },
			{ "team", windows.team },
			{ "playfield_map", windows.playfield_map },
			{ "friends", windows.friends },
			{ "programs", windows.nano },
			{ "stats", windows.stats },
			{ "ncu", windows.ncu },
		}) do
			local name = "minibar_" .. entry[1]
			bind_window(name, entry[2])
			local normal, face = ui.find(root, name .. "_normal"), ui.find(root, name .. "_face")
			local shown
			painters[name] = function(open)
				if open == shown then return end
				shown = open
				ui.image(normal, "package://" .. entry[1] .. (open and "-selected" or "-normal") .. ".png")
				ui.image(face, "package://" .. entry[1] .. (open and "-selected" or "-hover") .. ".png")
			end
		end
		return root, painters
	end

	return Minibar
end)
