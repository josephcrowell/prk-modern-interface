-- XP and credits per hour: XP / alien XP / credits per hour this session, time to level and
-- the session clock, drawn by the non-chat VM (main.lua) while it holds the "alert" lease.
-- The strip parts of Notum Dovvetech's notum.ndgui-intel hud.lua (WTFPL, see
-- LICENSE-notum-dovvetech): placement and dragging, the show-strip / hidden flag,
-- render_strip, build_strip and on_self, without the Alts and Log windows. Also puts your
-- name on the bus for the chat VM (it gets no game.character).
ui.define("chat.strip", function()
	local Bus = ui.require("spiritech.modern-common/bus")
	local Ledger = ui.require("chat.ledger")
	local S = {}

	local STRIP_W, STRIP_H = 452, 26
	local nl = string.char(10)

	local layer, strip, rates
	local built, active = false, false
	local pos = {}
	local me = { cash = nil }

	local function now_ms()
		local ok, value = pcall(ui.time)
		return ok and type(value) == "number" and value or 0
	end

	local function screen()
		local ok_w, w = pcall(ui.width, layer)
		local ok_h, h = pcall(ui.height, layer)
		w = ok_w and type(w) == "number" and w > 200 and w or 1920
		h = ok_h and type(h) == "number" and h > 200 and h or 1080
		return w, h
	end

	-- ---- placement ----------------------------------------------------------------------------
	local function clamp(x, y, w, h)
		local sw, sh = screen()
		return math.floor(math.max(0, math.min(x, sw - math.min(w, sw)))), math.floor(math.max(0, math.min(y, sh - math.min(h, sh))))
	end

	local function put(key, view, x, y, w, h)
		x, y = clamp(x, y, w, h)
		pos[key] = { x = x, y = y, w = w, h = h }
		ui.place(view, x, y)
	end

	local function place(key, view, w, h, default)
		local x, y = Bus.get("pos:" .. key):match("^(-?%d+),(-?%d+)$")
		if x then
			x, y = tonumber(x), tonumber(y)
		else
			x, y = default(screen())
		end
		put(key, view, x, y, w, h)
	end

	local function draggable(key, view, handle)
		local drag
		ui.on_pointer(handle, function(phase, x, y)
			if phase == "start" then
				ui.capture_pointer(handle)
				local p = pos[key] or { x = 0, y = 0, w = 100, h = 30 }
				drag = { ox = p.x, oy = p.y, px = x, py = y }
			elseif drag and (phase == "move" or phase == "end") then
				local p = pos[key]
				put(key, view, drag.ox + x - drag.px, drag.oy + y - drag.py, p.w, p.h)
			end
			if drag and (phase == "end" or phase == "cancel") then
				drag = nil
				local p = pos[key]
				Bus.set("pos:" .. key, p.x .. "," .. p.y)
			end
		end)
	end

	local function setting_on(key, default)
		local ok, value = pcall(function()
			return ui.settings.toggle(key)
		end)
		if ok and type(value) == "boolean" then
			return value
		end
		return default
	end

	-- The x writes hud_hidden. An addon cannot write Options, so that checkbox stays On after
	-- the x. A change to the checkbox overwrites the flag.
	local strip_pref

	local function strip_on()
		return active and setting_on("show-strip", true) and Bus.get("hud_hidden") ~= "1"
	end

	local function follow_strip_setting()
		local on = setting_on("show-strip", true)
		if strip_pref == nil or on == strip_pref then
			strip_pref = on
			return
		end
		strip_pref = on
		Bus.set("hud_hidden", on and "0" or "1")
	end

	local function apply_strip()
		if strip then
			ui.visible(strip.root, strip_on())
		end
	end

	-- ---- strip ----------------------------------------------------------------------------------
	local next_strip = 0
	local function render_strip(now, force)
		if not built or (not force and now < next_strip) then
			return
		end
		next_strip = now + 1000
		local xp_rate, eta = rates.xp_rate(now), rates.eta(now)
		local recent = rates.recent_xp_rate(now)
		local xp_text = "XP " .. (xp_rate and (Ledger.short(xp_rate) .. "/h") or "--/h")
		if eta then
			xp_text = xp_text .. "  lvl " .. (eta >= 3600 and string.format("%.1fh", eta / 3600) or string.format("%dm", math.ceil(eta / 60)))
		end
		ui.text(strip.xp, xp_text)
		ui.tooltip(strip.xp, "XP this session: " .. Ledger.short(rates.xp.gained)
			.. nl .. "Last 10 min: " .. (recent and (Ledger.short(recent) .. "/h") or "--")
			.. nl .. "Next level: " .. (eta and Ledger.clock(eta) or "--"))
		local axp_rate = rates.axp.gained > 0 and rates.axp_rate(now)
		ui.text(strip.axp, axp_rate and ("AXP " .. Ledger.short(axp_rate) .. "/h") or "")
		ui.tooltip(strip.axp, "Alien XP this session: " .. Ledger.short(rates.axp.gained))
		local cash_rate = rates.cash_rate(now)
		ui.text(strip.cash, cash_rate and ("Cr " .. (cash_rate >= 0 and "+" or "") .. Ledger.short(cash_rate) .. "/h") or "Cr --/h")
		ui.tooltip(strip.cash, "Credits in: " .. Ledger.short(rates.cash.income) .. nl .. "Credits out: " .. Ledger.short(rates.cash.spent)
			.. nl .. "On you: " .. (me.cash and Ledger.short(me.cash) or "--"))
		ui.text(strip.time, Ledger.clock((now - rates.started) / 1000))
		ui.tooltip(strip.time, "Session time (the 0 button starts over)")
	end

	local function build_strip()
		local view = ui.load("strip.xml")
		strip = { root = view }
		for _, name in ipairs({ "grip", "xp", "axp", "cash", "time", "reset", "close" }) do
			strip[name] = ui.find(view, "strip_" .. name)
		end
		ui.add(layer, view)
		draggable("strip", view, strip.grip)
		place("strip", view, STRIP_W, STRIP_H, function() return 8, 8 end)
		ui.on_click(strip.reset, function()
			rates.reset(now_ms())
			render_strip(now_ms(), true)
		end)
		ui.on_click(strip.close, function()
			Bus.set("hud_hidden", "1")
			apply_strip()
		end)
		follow_strip_setting()
		pcall(function()
			ui.settings.on_change(function()
				if not built then
					return
				end
				follow_strip_setting()
				apply_strip()
			end)
		end)
	end

	-- ---- your character -----------------------------------------------------------------------
	local function stat_value(stats, id)
		for key, stat in pairs(stats or {}) do
			if type(stat) == "table" and (stat.id or key) == id then
				return stat.value
			end
		end
	end

	local function bar(bars, key)
		if type(bars) ~= "table" then
			return nil
		end
		if bars[key] then
			return bars[key]
		end
		for _, item in pairs(bars) do
			if type(item) == "table" and item.key == key then
				return item
			end
		end
	end

	local function on_self(_, character, stats, bars)
		if not character then
			return
		end
		local id = Ledger.id(character)
		if id ~= me.id then
			me = { id = id }
			rates = Ledger.rates(now_ms())
		end
		if character.name then
			Bus.set("self_name", character.name) -- for the chat VM (no game.character there)
		end
		me.cash = stat_value(stats, 61) or me.cash
		local xp, axp = bar(bars, "xp"), bar(bars, "alien")
		rates.sample(now_ms(), {
			xp = xp and xp.current, xp_max = xp and xp.maximum, level = character.level,
			axp = axp and axp.current, axp_max = axp and axp.maximum, alevel = stat_value(stats, 169),
			cash = me.cash,
		})
	end

	-- ---- lifecycle ----------------------------------------------------------------------------
	function S.build(root)
		if built then
			return
		end
		layer = root
		rates = Ledger.rates(now_ms())
		build_strip()
		built = true
		game.character.subscribe("self", "61,169", on_self)
	end

	function S.set_active(value)
		if not built then
			return
		end
		active = value
		if not value then
			ui.visible(strip.root, false)
			return
		end
		apply_strip()
		render_strip(now_ms(), true)
	end

	function S.tick(now)
		if not built or not active then
			return
		end
		render_strip(now, false)
	end

	return S
end)
