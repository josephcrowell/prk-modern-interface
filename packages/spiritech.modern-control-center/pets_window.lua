-- Pets window drawn by the Control Center: the game hands the pet chat commands (Guard, Behind,
-- Report, Terminate) to the Control Center only, so the window lives here.
-- spiritech.modern-pets still provides prk.pets and shows nothing.
-- Each pet: health bar, then our icons for that pet: Attack / Heal, Follow, Wait (Show
-- buttons), and Guard, Behind, Report, Terminate, each of which can be hidden from the window
-- menu. A command icon selects its pet on press and sends the command on release.
-- Width is yours to drag; height fits the rows. Toggle: Actions -> Pets -> Pet Info.
ui.define("control_center.pets_window", function()
	local M = {}

	function M.create(parent)
		local Window = ui.require("core.window")
		local Security = ui.require("core.security")
		local Strip = ui.require("ncu.strip")
		local Effects = ui.require("effects.presentation")
		local Theme = ui.require("spiritech.modern-common/theme")

		local MIN_WIDTH, MIN_NARROW, MAX_WIDTH = 240, 160, 900
		local ICON = 22 + 2 -- icon + gap in pets_row.xml
		local BASE_ICONS = 74 -- Attack / Heal, Follow, Wait in pets_row.xml
		local ROW = 28 + 1 -- row + divider
		local EMPTY = 24
		local PADDING = 4
		local STRIP_SIDES = 12
		local GREEN, AMBER, RED, DEAD = "#3E8A58", "#B5852B", "#A33434", "#5E6875"
		local COMMANDS = {
			{ key = "pet-guard", name = "guard", label = "Guard" },
			{ key = "pet-behind", name = "behind", label = "Behind" },
			{ key = "pet-report", name = "report", label = "Report" },
			{ key = "pet-terminate", name = "terminate", label = "Terminate" },
		}

		local function preference(key, default)
			local value = (ui.preference.read(key) or ""):gsub('^"(.*)"$', "%1")
			if value == "" then return default end
			return value ~= "false"
		end

		local content = ui.load("pets_content.xml")
		local host = ui.find(content, "pet_rows")
		local empty = ui.find(content, "pet_empty")
		local rows, pets, nanos = {}, {}, {}
		local show_buttons = preference("modern_pets_buttons", true)
		local fixed_slots = false
		local selected, frame, current, refill
		local refs = {}
		for _, command in ipairs(COMMANDS) do
			command.shown = preference("modern_pets_cmd_" .. command.name, true)
		end

		local function icons_width()
			if not show_buttons then return 0 end
			local width = BASE_ICONS
			for _, command in ipairs(COMMANDS) do
				if command.shown and refs[command.key] then width = width + ICON end
			end
			return width
		end

		local function minimum()
			return show_buttons and math.max(MIN_WIDTH, icons_width() + 140) or MIN_NARROW
		end

		local function width()
			if not current then
				local ok, saved = pcall(ui.storage.read, "pets_width")
				current = ok and tonumber(saved) or nil
			end
			return current or (show_buttons and icons_width() + 300 or 200)
		end

		local function layout(window, requested)
			local total = math.max(minimum(), math.min(MAX_WIDTH, requested and requested > 0 and requested or width()))
			if total ~= current then pcall(ui.storage.write, "pets_width", tostring(total)) end
			current = total
			local inner = total - Window.CONTENT_SIDES
			local height = PADDING
			for _, row in ipairs(rows) do
				ui.visible(row.pet_buttons, show_buttons)
				height = height + ROW
				local strip = row.strip:show(nanos[row.subject] or {}, inner - STRIP_SIDES, true) or 0
				if strip > 0 then height = height + strip + 3 end
			end
			ui.visible(empty, #rows == 0)
			if #rows == 0 then height = height + EMPTY end
			local outer = height + (Window.CONTENT_ENDS or 33)
			ui.limits(window.root, minimum(), outer, MAX_WIDTH, outer)
			ui.request_size(window.root, total, outer)
			window:fit_title(total, true)
			window:fit_content(total, outer)
			for _, row in ipairs(rows) do
				if row.fraction and refill then refill(row) end
			end
		end

		local function resize()
			frame:resize(width(), 0)
		end

		-- Press selects this row's pet; release sends the command
		local function bind_row_commands(row)
			for _, command in ipairs(COMMANDS) do
				local ref = refs[command.key]
				local slot, button = row.commands[command.name].slot, row.commands[command.name].button
				ui.visible(slot, command.shown and ref ~= nil)
				if ref and row.subject ~= 0 then
					ui.actions.bind(button, game.targeting.prepare_select(row.subject), "left", "press")
					pcall(ui.bind, button, ref)
					pcall(ui.action, button, "game.control_center.activate", ref, "left")
				end
			end
		end

		local menu = {
			{
				label = "Show buttons", checked = show_buttons,
				invoke = function()
					show_buttons = not show_buttons
					ui.preference.write("modern_pets_buttons", tostring(show_buttons), "bool")
					ui.menu.checked(frame.icon, 1, show_buttons)
					resize()
				end,
			},
			{
				label = "Fixed pet buttons", checked = fixed_slots,
				invoke = function()
					fixed_slots = not fixed_slots
					game.pets.set_fixed_slots(fixed_slots)
					ui.menu.checked(frame.icon, 2, fixed_slots)
				end,
			},
		}
		for index, command in ipairs(COMMANDS) do
			menu[#menu + 1] = {
				label = "Show " .. command.label, checked = command.shown,
				invoke = function()
					command.shown = not command.shown
					ui.preference.write("modern_pets_cmd_" .. command.name, tostring(command.shown), "bool")
					ui.menu.checked(frame.icon, 2 + index, command.shown)
					for _, row in ipairs(rows) do bind_row_commands(row) end
					resize()
				end,
			}
		end

		frame = Window.create({
			template = Theme.WINDOW_TEMPLATE,
			title = "Pets", content = content, width = width(), height = 80,
			horizontal = "center", vertical = "center", layout = layout,
			keep_open_on_unavailable = true,
			close_action = function() ui.visible(frame.root, false); pcall(ui.storage.write, "pets_shown", "0") end,
			menu = menu,
		})
		if not Theme.window_icon(frame, "pet") then ui.image(frame.icon, "gfx://GFX_GUI_WINDOW_ICON_PET") end
		ui.add(parent, frame.root)
		local function show(visible)
			ui.visible(frame.root, visible)
			pcall(ui.storage.write, "pets_shown", visible and "1" or "0")
			if visible then resize() end
		end
		local ok, shown = pcall(ui.storage.read, "pets_shown")
		ui.visible(frame.root, ok and shown == "1")

		-- Position: core placement saves only role roots, so keep it here
		local saved_position = ""
		local read_ok, position = pcall(ui.storage.read, "pets_position")
		if read_ok and type(position) == "string" then
			local x, y = position:match("^(-?[%d.]+),(-?[%d.]+)$")
			x, y = tonumber(x), tonumber(y)
			if x and y then
				ui.align(frame.root, "start", "start")
				ui.place(frame.root, x, y)
				saved_position = position
			end
		end
		local next_check = 0
		if mui_on_tick then
			mui_on_tick(function(now)
				if (now or 0) < next_check or not ui.requested_visible(frame.root) then return end
				next_check = (now or 0) + 500
				local text = string.format("%.0f,%.0f", ui.local_x(frame.root), ui.local_y(frame.root))
				if text ~= saved_position then
					saved_position = text
					pcall(ui.storage.write, "pets_position", text)
				end
			end)
		end

		local function add_row()
			local loaded = ui.load("pets_row.xml")
			ui.add(host, loaded)
			local root = ui.find(loaded, "pet_row") or loaded
			local row = { root = root, subject = 0, commands = {} }
			for _, name in ipairs({ "pet_bar", "pet_fill", "pet_name", "pet_level", "pet_health", "pet_buttons",
				"pet_primary", "pet_follow", "pet_wait", "pet_primary_normal", "pet_primary_face",
				"pet_ncu_strip", "row_target", "row_target_edge" }) do
				row[name] = ui.find(root, name)
			end
			for _, command in ipairs(COMMANDS) do
				row.commands[command.name] = {
					slot = ui.find(root, "pet_cmd_" .. command.name .. "_slot"),
					button = ui.find(root, "pet_cmd_" .. command.name),
				}
			end
			row.buttons = { row.pet_primary, row.pet_follow, row.pet_wait }
			row.strip = Strip.create(row.pet_ncu_strip, {
				template = "team_ncu_slot.xml", cell_width = 16, cell_height = 16, lines = 2, flash = true,
			})
			return row
		end

		local function fill(row, fraction, color)
			row.fraction, row.color = fraction, color
			local bar = width() - Window.CONTENT_SIDES - 12 - icons_width()
			local pixels = math.floor(math.max(0, bar - 2) * math.max(0, math.min(1, fraction)) + 0.5)
			ui.visible(row.pet_fill, pixels > 0)
			ui.size(row.pet_fill, math.max(1, pixels), -1)
			ui.fill_color(row.pet_fill, color)
		end
		refill = function(row) fill(row, row.fraction, row.color) end

		local function present(row)
			local character = row.pet.character
			local present_now = character.present
			local health, maximum = character.health, character.max_health
			local dead = present_now and health == 0
			local fraction = (present_now and health and maximum and maximum > 0) and health / maximum or 0
			fill(row, fraction, dead and DEAD or fraction < 0.25 and RED or fraction < 0.5 and AMBER or GREEN)
			ui.text(row.pet_name, (character.name or "Pet"):gsub("[%c]", ""))
			ui.text(row.pet_level, character.level and tostring(character.level) or "")
			local text = ""
			if not present_now then
				text = "Out of zone"
			elseif dead then
				text = "Dead"
			elseif health and maximum then
				text = Theme.thousands(health) .. " / " .. Theme.thousands(maximum)
			end
			ui.text(row.pet_health, text)
			ui.tooltip(row.pet_bar, character.name or "")
			local targeted = selected ~= nil and character.reference == selected
			ui.visible(row.row_target, targeted)
			ui.visible(row.row_target_edge, targeted)
			ui.opacity(row.root, present_now and 1 or 0.5)
			local healer = row.pet.healer
			if row.healer ~= healer then
				row.healer = healer
				local kind = healer and "heal" or "attack"
				ui.image(row.pet_primary_normal, "package://pet-" .. kind .. "-normal.png")
				ui.image(row.pet_primary_face, "package://pet-" .. kind .. "-hover.png")
			end
			ui.tooltip(row.pet_primary, healer and "Commands the pet to heal your selected target"
				or "Commands the pet to attack your selected target")
		end

		game.pets.subscribe(function(update)
			local state = update.data or { members = {}, fixed_slots = false }
			pets, fixed_slots = state.members, state.fixed_slots
			rows = Security.reconcile(host, rows, pets, #pets,
				function(pet) return pet.character.reference end, add_row,
				function(row)
					row.strip:destroy()
					ui.destroy(row.root)
				end,
				function(row) return row.subject end)
			for index, row in ipairs(rows) do
				local pet = pets[index]
				row.subject, row.pet = pet.character.reference, pet
				local target = game.targeting.prepare_select(row.subject)
				ui.actions.bind(row.root, target, "left", "press")
				ui.actions.bind(row.pet_bar, target, "left", "press")
				local actions = {
					game.pets.prepare_primary(row.subject),
					game.pets.prepare_follow(row.subject),
					game.pets.prepare_wait(row.subject),
				}
				for action_index, button in ipairs(row.buttons) do
					ui.actions.bind(button, actions[action_index], "left", "release")
					ui.enabled(button, ui.actions.available(actions[action_index]))
				end
				bind_row_commands(row)
				present(row)
			end
			ui.menu.checked(frame.icon, 2, fixed_slots)
			resize()
		end)

		game.targeting.subscribe(function(update)
			selected = update.data and update.data.selected and update.data.selected.reference
			for _, row in ipairs(rows) do present(row) end
		end)

		game.effects.subscribe("pets", function(update)
			nanos = Effects.collections(update)
			resize()
		end)

		local window = {}
		function window.toggle()
			show(not ui.requested_visible(frame.root))
		end
		function window.set_commands(commands)
			for _, command in ipairs(COMMANDS) do refs[command.key] = commands[command.key] end
			for _, row in ipairs(rows) do bind_row_commands(row) end
			resize()
		end
		return window
	end

	return M
end)
