-- Modern Chat Config (role prk.chat-config): the built-in chat configuration logic in the
-- Modern palette, with flat panels and rows, our checkboxes and our flat buttons.
local Buttons = ui.require("spiritech.modern-common/buttons")
local content = ui.load("content.xml")
ui.root(content)
for _, name in ipairs({ "chat_config_open", "chat_config_new", "chat_config_clone", "chat_config_rename", "chat_config_remove" }) do
	Buttons.flat(content, name)
end
local window_host = ui.find(content, "chat_config_windows")
local channel_host = ui.find(content, "chat_config_channels")
local windows, channels = {}, {}
local window_rows, channel_rows = {}, {}
local selected = ""
local expanded = {}
local picking = nil
local sections = { "Public Channels", "Private Channels", "Combat Messages", "Muted channels" }
ui.text(ui.find(content, "chat_config_hide_other"), "Hide channels subscribed to other windows")

local function clear(rows)
	for _, row in ipairs(rows) do
		ui.destroy(row)
	end
end

local present_channels

local function add_picker(channel)
	local row = ui.load("picker.xml")
	ui.add(channel_host, row)
	local field = ui.find(row, "picker_field")
	local preview = ui.find(row, "picker_preview")
	local hex = ui.find(row, "picker_hex")
	local function show(color)
		ui.fill_color(preview, color)
		ui.text(hex, color)
	end
	local shown = channel.color ~= "" and channel.color or "#FFFFFF"
	ui.color(field, shown)
	show(shown)
	ui.on_color_changed(field, show)
	ui.on_color_committed(field, function(color)
		ui.chat_config.color(channel.group, color)
	end)
	local default = Buttons.flat(row, "picker_default")
	ui.enabled(default, channel.custom)
	ui.on_click(default, function()
		picking = nil
		ui.chat_config.color(channel.group, "")
	end)
	channel_rows[#channel_rows + 1] = row
end

function present_channels()
	clear(channel_rows)
	channel_rows = {}
	for index, title in ipairs(sections) do
		local section = index - 1
		local members = {}
		for _, channel in ipairs(channels) do
			if channel.section == section then
				members[#members + 1] = channel
			end
		end
		if #members > 0 then
			local heading = ui.load("row.xml")
			ui.add(channel_host, heading)
			ui.text(heading, (expanded[section] and "- " or "+ ") .. title)
			channel_rows[#channel_rows + 1] = heading
			ui.on_click(heading, function()
				expanded[section] = not expanded[section]
				present_channels()
			end)
			if expanded[section] then
				for _, channel in ipairs(members) do
					local row = ui.load("channel.xml")
					ui.add(channel_host, row)
					ui.visible(ui.find(row, "channel_check"), channel.subscribed)
					ui.visible(ui.find(row, "channel_unchecked"), not channel.subscribed)
					local label = ui.find(row, "channel_label")
					ui.text(label, channel.label)
					local function toggle()
						ui.chat_config.command("channel", channel.group)
					end
					ui.on_click(row, toggle)
					ui.on_click(label, toggle)
					local swatch = ui.find(row, "channel_swatch")
					ui.fill_color(swatch, channel.color ~= "" and channel.color or "#FFFFFF")
					ui.opacity(swatch, channel.color ~= "" and 1 or 0.35)
					local color = ui.find(row, "channel_color")
					ui.tooltip(color, channel.custom and ("Color " .. channel.color) or "Choose a color")
					ui.on_click(color, function()
						picking = picking ~= channel.group and channel.group or nil
						present_channels()
					end)
					channel_rows[#channel_rows + 1] = row
					if picking == channel.group then
						add_picker(channel)
					end
				end
			end
		end
	end
end

local function choose(identity)
	if identity ~= selected then
		picking = nil
	end
	selected = identity
	ui.publish("selected", identity)
end

function chat_config_select(identity)
	choose(identity)
end

function chat_config_apply(next_windows, next_channels)
	windows, channels = next_windows, next_channels
	local current
	for _, window in ipairs(windows) do
		if window.identity == selected then
			current = window
		end
	end
	if not current then
		current = windows[1]
		choose(current and current.identity or "")
	end
	clear(window_rows)
	window_rows = {}
	for _, window in ipairs(windows) do
		local row = ui.load("row.xml")
		ui.add(window_host, row)
		ui.text(row, window.name)
		ui.selected(row, window.identity == selected)
		ui.opacity(row, window.open and 1 or 0.55)
		ui.tooltip(row, window.open and "" or "Closed")
		ui.on_click(row, function() choose(window.identity) end)
		window_rows[#window_rows + 1] = row
	end
	present_channels()
	local open = ui.find(content, "chat_config_open")
	ui.text(open, current and current.open and "Close Window" or "Open Window")
	ui.enabled(open, current ~= nil)
	ui.enabled(ui.find(content, "chat_config_clone"), current ~= nil)
	ui.enabled(ui.find(content, "chat_config_rename"), current ~= nil)
	ui.enabled(ui.find(content, "chat_config_remove"), current ~= nil and current.removable)
end

for control, operation in pairs({
	chat_config_open = "open",
	chat_config_new = "new",
	chat_config_clone = "clone",
	chat_config_rename = "rename",
	chat_config_remove = "remove",
}) do
	ui.on_click(ui.find(content, control), function()
		ui.chat_config.command(operation, "")
	end)
end
