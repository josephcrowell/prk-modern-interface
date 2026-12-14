-- Modern Status Bars (role prk.status-bars): Ra Curved Bars' player bars (MIT, zooraw; see
-- LICENSE-ra-curved-bars) in the Modern palette. One instance per bar. Right-click a bar for
-- Straight / Curved (again flips the curve), Horizontal / Vertical, Lock in place, Lock all.
-- Each pair (Health / Nano, XP / Alien XP) snaps to the other's height and mirrored position
-- across the screen's centre line. Saved per character in the ModernBar* fields.
local Vitals = ui.require("character.vitals")
local Theme = ui.require("spiritech.modern-common/theme")
local root = ra_bar_root
local layout, spec, update_tooltip
local frame_field = "ModernBarFrame"
local straight_field, horizontal_field = "ModernBarStraight", "ModernBarHorizontal"
local reverse_field = "ModernBarCurveReversed"
local full_scale = 1.25
local left_x, right_x = 42, 42 + 68 * full_scale
local function hex(color)
	return (color:gsub("^#", ""))
end
local specs = {
	health = { label = "Health", color = hex(Theme.bar.health), x = left_x, peer = "nano" },
	nano = { label = "Nano", color = hex(Theme.bar.nano), x = right_x, peer = "health", mirrored = true },
	experience = { label = "Experience", color = hex(Theme.bar.xp), x = left_x, peer = "alien", anchor = "health" },
	alien = { label = "Alien Experience", color = hex(Theme.bar.alien), x = right_x, peer = "experience", mirrored = true, anchor = "nano" },
}
local function apply_layout(straight, horizontal, reversed)
	layout.apply(straight, horizontal, reversed)
	ui.size(root, layout.width, layout.height)
end

function status_bar_initialize(kind)
	spec = assert(specs[kind], "Unknown player status bar")
	layout = ra_create_bar(root, spec)
	apply_layout(true, false, false)
	ui.visible(root, true)
	ui.place(root, spec.x, spec.anchor and 12 + 176 * full_scale or 5)
	local restore_position
	local placement = ui.require("core.placement").attach(root, {
		only_moved = true,
		field = frame_field,
		restored = function(reset)
			if restore_position then restore_position(reset) end
		end,
	})

	local native_restore = placement.restore
	function placement:restore(reset)
		-- Straight unless Curved was chosen
		apply_layout(reset or ui.state.read(root, straight_field) ~= "false",
				not reset and ui.state.read(root, horizontal_field) == "true",
				not reset and ui.state.read(root, reverse_field) == "true")
		if reset then
			ui.state.write(root, straight_field, "true", "bool")
			ui.state.write(root, horizontal_field, "false", "bool")
			ui.state.write(root, reverse_field, "false", "bool")
		end
		-- Read the old shared frame once so existing curved layouts can carry over.
		local migrate = not reset and ui.state.read(root, frame_field) == ""
		if migrate then self.options.field = "WindowFrame" end
		native_restore(self, reset)
		self.options.field = frame_field
		if reset or (migrate and self.intended and self.intended.width >= math.min(ui.minimum_width(root), ui.minimum_height(root))) then
			self:changed()
		end
	end

	function layout.change(straight, horizontal, reversed)
		local rotate = horizontal ~= layout.horizontal
		local reshape = straight ~= layout.straight
		local flip = reversed ~= layout.reversed
		local old_width, old_height = layout.width, layout.height
		local x, y = ui.offset_x(root), ui.offset_y(root)
		apply_layout(straight, horizontal, reversed)
		if reshape then ui.state.write(root, straight_field, tostring(straight), "bool") end
		if flip then ui.state.write(root, reverse_field, tostring(reversed), "bool") end
		if old_width ~= layout.width or old_height ~= layout.height then
			-- Keep the same center when the frame changes size.
			ui.place(root, x + (old_width - layout.width) / 2, y + (old_height - layout.height) / 2)
			placement:changed()
		end
		if rotate then
			ui.state.write(root, horizontal_field, tostring(horizontal), "bool")
		end
	end

	restore_position, update_tooltip = ra_attach_curved_drag(root, layout.handles, ra_add_bar_menu(root), kind, spec, placement, layout)
end

function status_bar_apply(reading, shadowknowledge)
	local maximum_text
	if not spec.anchor then
		maximum_text = reading.maximum_known and tostring(reading.maximum) or "--"
	end
	layout.update(reading.fraction, maximum_text)
	update_tooltip((shadowknowledge and "Shadowknowledge" or spec.label) .. ": " .. Vitals.reading_text(reading))
end
