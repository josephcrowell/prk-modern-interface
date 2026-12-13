ui.define("control_center.rollup_panel", function()
	local Column = ui.require("core.hud_column")
	local Panel = {}
	Panel.__index = Panel
	-- Room left under the docked windows: an empty panel is just this tall, a drop target
	local DOCK_ROOM = 50
	local CHECK_MS = 250

	function Panel.create(owner, wing, minibar)
		if not ui.docking.available() then return nil end
		local self = setmetatable({ root = ui.load("rollup_panel.xml"), wing = wing, minibar = minibar }, Panel)
		self.background = ui.find(self.root, "rollup_background")
		self.pages = ui.find(self.root, "rollup_pages")
		ui.attach(owner, self.root, function() self:refresh() end)
		ui.rollup_host(self.root, self.pages, Column.WIDTH)
		self:refresh()
		local next_check = 0
		mui_on_tick(function(now)
			if now < next_check then return end
			next_check = now + CHECK_MS
			self:refresh()
		end)
		return self
	end

	-- Docked windows plus DOCK_ROOM, never taller than the room down to the wing
	function Panel:refresh()
		local top = ui.requested_visible(self.minibar) and Column.TOP or 0
		local room = math.max(0, ui.parent_height(self.root) - top - ui.minimum_height(self.wing))
		local ok, docked = pcall(ui.desired_height, self.pages)
		local height = math.min(room, math.max(0, ok and docked or 0) + DOCK_ROOM)
		if height == self.height and top == self.top then return end
		self.height, self.top = height, top
		ui.size(self.root, Column.WIDTH, height)
		ui.place(self.root, 0, top)
		ui.align(self.root, "end", "start")
	end

	function Panel:show(shown, opacity)
		ui.visible(self.root, shown)
		ui.opacity(self.background, opacity)
		self:refresh()
	end

	return Panel
end)
