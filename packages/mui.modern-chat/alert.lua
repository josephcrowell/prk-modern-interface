-- Name and tell alerts: a banner for a tell to you or your name said by someone else, drawn by
-- the non-chat VM (main.lua) from what the chat VM put on the bus. The alert parts of Notum
-- Dovvetech's notum.ndgui-intel hud.lua (WTFPL, see LICENSE-notum-dovvetech): show_alert,
-- first_time, build_alert, on_event and tick, without the strip, Log and Alts windows.
ui.define("chat.alert", function()
	local Bus = ui.require("mui.modern-common/bus")
	local A = {}

	local ALERT_MS, ALERT_FADE_MS = 7000, 1000
	local ALERT_W, ALERT_H = 420, 30
	local ALERT_MAX_W, TEXT_SIDES, LINE_H, LINES_PAD, MAX_LINES = 900, 70, 17, 13, 3
	local KIND = { tell = { "TELL", "#6FD3E0" }, name = { "NAME", "#F0C060" }, word = { "WATCH", "#F0A050" } }
	local nl = string.char(10)

	local layer, alert, reader
	local built, active = false, false
	local seen, seen_order = {}, {}
	local alert_state = { until_ms = 0 }

	local function now_ms()
		local ok, value = pcall(ui.time)
		return ok and type(value) == "number" and value or 0
	end

	local function screen()
		local ok_w, w = pcall(ui.width, layer)
		w = ok_w and type(w) == "number" and w > 200 and w or 1920
		return w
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

	-- Wider for long lines, then wrapped onto more lines.
	local function fit_alert()
		local ok, measured = pcall(ui.text_width, alert.text)
		measured = ok and type(measured) == "number" and math.ceil(measured) + 4 or 0
		local width = math.max(ALERT_W, math.min(measured + TEXT_SIDES, ALERT_MAX_W, screen() - 80))
		local text_w = width - TEXT_SIDES
		local lines = math.max(1, math.min(MAX_LINES, math.ceil(measured / text_w)))
		local height = lines == 1 and ALERT_H or lines * LINE_H + LINES_PAD
		ui.limits(alert.root, width, height, width, height)
		ui.size(alert.root, width, height)
		ui.limits(alert.edge, 3, height, 3, height)
		ui.limits(alert.kind, 46, height, 46, height)
		ui.size(alert.text, text_w, height)
		return width
	end

	local function show_alert(kind, text)
		if not built or not setting_on("show-alerts", true) then
			return
		end
		local look = KIND[kind] or KIND.tell
		ui.text(alert.kind, look[1])
		ui.text_color(alert.kind, look[2])
		ui.fill_color(alert.edge, look[2])
		ui.text(alert.text, text)
		local width = fit_alert()
		ui.tooltip(alert.hit, text .. nl .. "Click to hide")
		alert_state.until_ms = now_ms() + ALERT_MS
		ui.opacity(alert.root, 1)
		ui.place(alert.root, math.floor(math.max(0, (screen() - width) / 2)), 212)
		ui.visible(alert.root, active)
	end

	local function first_time(id)
		if not id or id == "" then
			return true
		end
		if seen[id] then
			return false
		end
		seen[id] = true
		seen_order[#seen_order + 1] = id
		if #seen_order > 300 then
			seen[table.remove(seen_order, 1)] = nil
		end
		return true
	end

	local function on_event(topic, f)
		if topic ~= "alert" or not first_time(f.id) then
			return
		end
		local text = (f.who ~= "" and (f.who .. ": ") or "") .. (f.text or "")
		if f.k == "word" then
			text = "[" .. (f.w or "") .. "] " .. text
		elseif f.k == "name" and (f.ch or "") ~= "" then
			text = "[" .. f.ch .. "] " .. text
		end
		show_alert(f.k, text)
	end

	function A.build(root)
		if built then
			return
		end
		layer = root
		reader = Bus.reader()
		local view = ui.load("alert.xml")
		alert = { root = view, edge = ui.find(view, "alert_edge"), kind = ui.find(view, "alert_kind"),
			text = ui.find(view, "alert_text"), hit = ui.find(view, "alert_hit") }
		ui.add(layer, view)
		ui.visible(view, false)
		ui.size(alert.text, ALERT_W - 70, ALERT_H)
		ui.on_click(alert.hit, function()
			alert_state.until_ms = 0
			ui.visible(alert.root, false)
		end)
		pcall(function()
			ui.settings.on_change(function()
				if built and not setting_on("show-alerts", true) then
					alert_state.until_ms = 0
					ui.visible(alert.root, false)
				end
			end)
		end)
		built = true
	end

	function A.set_active(value)
		if not built then
			return
		end
		active = value
		if not value then
			ui.visible(alert.root, false)
		end
	end

	function A.tick(now)
		if not built or not active then
			return
		end
		reader.poll(on_event)
		if alert_state.until_ms > 0 then
			local left = alert_state.until_ms - now
			if left <= 0 then
				alert_state.until_ms = 0
				ui.visible(alert.root, false)
			elseif left < ALERT_FADE_MS then
				ui.opacity(alert.root, left / ALERT_FADE_MS)
			end
		end
	end

	return A
end)
