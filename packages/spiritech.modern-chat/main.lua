-- Modern Chat: chat content (prk.chat), floating combat text (prk.floating-combat-text) and
-- the sneak indicator (prk.sneak-indicator) from one package, so they can talk (as Notum
-- Dovvetech's Intel, notum.ndgui-intel main.lua, WTFPL, see LICENSE-notum-dovvetech).
--
-- The client runs each role in its own Lua VM and all load this script. A VM only learns its
-- role from the first callback it gets, but every role must mount its root while loading, so
-- all mount the same root: the chat content (invisible and click-through until chat
-- callbacks arrive) on a full-screen layer the other roles draw on.
--   chat VM   flat log and input line (presentation.lua); tells and your name go on the bus
--             (spiritech.modern-common/bus) for the banner (sniff.lua), sneaking and
--             detection for the sneak pill (sneak.lua)
--   other VMs floating combat text (fct.lua), the sneak pill (sneak.lua) and, in whichever
--             holds the bus lease "alert", the Name and tell alerts banner (alert.lua) and
--             the XP strip (strip.lua)
-- Behaviour (sending, channels, links, scrolling) is the game's.
local Bus = ui.require("spiritech.modern-common/bus")
local Presentation = ui.require("chat.presentation")
local Sniff = ui.require("chat.sniff")

local root = ui.load("root.xml")
ui.root(root)
local content = ui.find(root, "chat_content")
local entry = ui.find(content, "chat_entry")
local target = ui.find(content, "chat_target")
pcall(ui.opacity, content, 0)
pcall(ui.click_through, content, true)
mui_fct_mount(root)

local ELECT_AFTER_MS = 3000 -- a VM with no chat callback by then may host the banner
local LEASE_MS, RENEW_MS, TICK_MS = 4000, 1000, 250

local function now_ms()
	local ok, value = pcall(ui.time)
	return ok and type(value) == "number" and value or 0
end

local loaded = now_ms()
local vm = string.format("%x.%s", math.floor(loaded) % 16777216, (tostring({}):match("(%x+)$") or tostring(math.random(1, 16777215))))
local role
local alert, strip
local alert_on, next_renew, next_tick = false, 0, 0

local function alert_off()
	if alert_on then
		alert_on = false
		alert.set_active(false)
		strip.set_active(false)
		Bus.release("alert", vm)
	end
end

local function become(name)
	if role == name then
		return
	end
	role = name
	if name == "chat" then
		alert_off()
		ui.visible(content, true)
		pcall(ui.opacity, content, 1)
		pcall(ui.click_through, content, false)
	else
		ui.visible(content, false)
	end
end

local function drive(now)
	now = now or now_ms()
	if role == "chat" or (role == nil and now - loaded < ELECT_AFTER_MS) then
		return
	end
	if now >= next_renew then
		next_renew = now + RENEW_MS
		local mine = Bus.lease("alert", vm, now, LEASE_MS)
		if mine and not alert_on then
			if role == nil then
				ui.visible(content, false)
			end
			local ok, err = pcall(function()
				alert = alert or ui.require("chat.alert")
				strip = strip or ui.require("chat.strip")
				alert.build(root)
				strip.build(root)
				alert.set_active(true)
				strip.set_active(true)
			end)
			if ok then
				alert_on = true
			else
				Bus.set("diag:alert_error", tostring(err))
				Bus.release("alert", vm)
				next_renew = now + 60000 -- don't retry every second
			end
		elseif not mine and alert_on then
			alert_off()
		end
	end
	if alert_on and now >= next_tick then
		next_tick = now + TICK_MS
		-- A banner mistake must not fail floating combat text.
		local ok, err = pcall(alert.tick, now)
		if not ok then
			Bus.set("diag:alert_error", tostring(err))
		end
		ok, err = pcall(strip.tick, now)
		if not ok then
			Bus.set("diag:strip_error", tostring(err))
		end
	end
end

-- ---- chat (prk.chat) ---------------------------------------------------------------------
local sniff = Sniff.new()

function chat_present(messages)
	become("chat")
	local name = Bus.get("self_name")
	local context = { self_name = name ~= "" and name or nil, words = {} }
	Presentation.self_name(context.self_name)
	for _, message in ipairs(messages) do
		context.now = message.time_ms ~= 0 and message.time_ms or ui.time()
		local ok, found = pcall(sniff.read, message, context)
		if ok then
			for _, event in ipairs(found) do
				if event[1] == "alert" then
					Bus.publish(event[1], event[2])
				end
			end
		end
		pcall(mui_sneak_read, message)
		Presentation.line(message)
	end
end

function chat_output(name, color)
	become("chat")
	local tint = color ~= "" and color or "#F2EEB0"
	ui.text(target, name ~= "" and name or "Vicinity")
	ui.text_color(target, tint)
	ui.text_color(ui.find(content, "chat_input"), tint)
end

function chat_visual(borderless)
	become("chat")
	ui.chat.borders(not borderless)
end

function chat_state(show_entry, show_target)
	become("chat")
	ui.visible(entry, show_entry)
	ui.visible(target, show_target)
end

-- ---- floating combat text (prk.floating-combat-text) -------------------------------------
function floating_text_spawn(events, now)
	become("fct")
	mui_fct_spawn(events, now)
	drive()
end

function floating_text_tick(anchors, now)
	become("fct")
	mui_fct_tick(anchors, now)
	drive()
end

-- ---- sneak indicator (prk.sneak-indicator) ------------------------------------------------
local sneak_mounted, next_sneak = false, 0

function sneak_indicator_apply(in_play, cloaked)
	become("sneak")
	if not sneak_mounted then
		sneak_mounted = true
		mui_sneak_mount(root)
	end
	mui_sneak_apply(in_play, cloaked)
	drive()
end

ui.on_update(function(now)
	if role == "chat" then
		ui.stop_updates()
		return
	end
	if sneak_mounted and (now or 0) >= next_sneak then
		next_sneak = (now or 0) + 250
		pcall(mui_sneak_tick)
	end
	drive(now)
end)
