-- Modern NPC Dialogue (role prk.npc-chat): the built-in NPC dialogue logic in the Modern frame
-- and palette, with our icon buttons inside the window, our Give panel and flat slots;
-- answers stay listed, faded, while the NPC replies (as Notum's).
pcall(ui.require, "mui.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Grid = ui.require("core.icon_grid")
local Theme = ui.require("mui.modern-common/theme")
local content = ui.load("content.xml")
local transcript = ui.find(content, "transcript")
local responses = ui.find(content, "responses")
local prompt = ui.find(content, "trade_prompt")
local buttons = ui.find(content, "npc_chat_buttons")
local trade = ui.load("trade.xml")
local slots = ui.find(trade, "trade_slots")
local slot_backdrop = ui.find(trade, "trade_backdrop")
local give = ui.find(buttons, "give")
local shop = ui.find(buttons, "shop")
local give_slot, shop_slot = ui.find(buttons, "give_slot"), ui.find(buttons, "shop_slot")
local DISABLED_OPACITY = 0.35
local accept = ui.find(trade, "trade_accept")
local cancel = ui.find(trade, "trade_cancel")
local paragraphs, answers = {}, {}
local wrap_width = 1
local transcript_horizontal_space = 11 + 4 + 10 + 12
local response_bullet_space = 8 + 5
local slot_size, slot_gap, panel_gap = 54, 4, 3
local speech_color, aside_color = "#E8ECF1", "#A3ADBA"
local colors = {
	[0] = speech_color,
	[1] = aside_color,
	[2] = "#8FCF9A",
	[3] = "#FF7A70",
	[4] = aside_color,
	[5] = "#F0C060",
	[6] = speech_color,
}
local cells = Grid.cells({
	host = slots,
	template = "slot.xml",
	binding = function(entry)
		return entry.token
	end,
	icon = function(entry)
		return entry.icon
	end,
	action = "game.npc_chat.remove",
	secondary_action = "game.npc_chat.remove_right",
	secondary_button = "right",
})
local function fit_text()
	for _, paragraph in ipairs(paragraphs) do
		ui.maximum(paragraph, wrap_width, -1)
	end
	for _, answer in ipairs(answers) do
		ui.maximum(answer.text, math.max(1, wrap_width - response_bullet_space), -1)
	end
	ui.maximum(prompt, wrap_width, -1)
end
local frame = Window.create({
	content = content,
	width = 440,
	height = 420,
	horizontal = "center",
	vertical = "center",
	remember_open = false,
	only_moved = true,
	template = Theme.WINDOW_TEMPLATE,
	layout = function(window, width, height)
		local following = ui.at_scroll_end(transcript)
		ui.limits(window.root, 300, 200, 1400, 1000)
		ui.request_size(window.root, width, height)
		width, height = ui.chosen_width(window.root), ui.chosen_height(window.root)
		window:fit_title(width, true)
		window:fit_content(width, height)
		wrap_width = math.max(1, width - transcript_horizontal_space)
		fit_text()
		if following then
			ui.scroll_end(transcript)
		end
	end,
})
ui.root(frame.root)
local Attach = ui.require("core.attach")
Attach.beside(frame.root, trade, "right", panel_gap)
game.npc_chat.hand_over(trade, ui.find(trade, "credits"))
for _, name in ipairs({ "describe", "info" }) do
	local button = ui.find(buttons, name)
	ui.enabled(button, false)
	ui.opacity(ui.find(buttons, name .. "_slot"), DISABLED_OPACITY)
	ui.tooltip(button, "Not implemented")
end
ui.text_color(prompt, aside_color)
local function unescape(text)
	return string.gsub(text, "\\n", "\n")
end
local function action(view, command, token)
	ui.bind(view, token)
	ui.action(view, command, token, "left")
end
local function show_transcript(state, lines, changed)
	local following = ui.at_scroll_end(transcript)
	local count, previous = 0, nil
	for _, line in ipairs(lines) do
		local continues = (line.kind == 0 or line.kind == 1) and previous == line.kind and count > 0
		previous = line.kind
		local prefix = ""
		if not continues then
			count = count + 1
			if not paragraphs[count] then
				paragraphs[count] = ui.load("line.xml")
				ui.add(transcript, paragraphs[count])
			end
			if (line.kind == 0 or line.kind == 6) and state.npc ~= "" then
				prefix = state.npc .. ": "
			elseif line.kind == 2 and state.player ~= "" then
				prefix = state.player .. ": "
			elseif line.kind == 4 and state.npc ~= "" then
				prefix = state.npc .. " "
			end
			ui.text_color(paragraphs[count], colors[line.kind] or "#FFFFFF")
		end
		ui.aoml(paragraphs[count], prefix, unescape(line.text), continues)
	end
	while #paragraphs > count do
		ui.destroy(table.remove(paragraphs))
	end
	if following or changed then
		ui.scroll_end(transcript)
	end
end
local function show_answers(state, entries)
	local count = state.trading and 0 or #entries
	while #answers > count do
		ui.destroy(table.remove(answers).root)
	end
	for index = 1, count do
		local entry = entries[index]
		local answer = answers[index]
		if not answer then
			local root = ui.load("answer.xml")
			answer = { root = root, text = ui.find(root, "text") }
			answers[index] = answer
			ui.add(responses, root)
			ui.text_color(answer.text, colors[2])
		end
		ui.text(answer.text, entry.text)
		action(answer.root, "game.npc_chat.answer", entry.token)
		ui.enabled(answer.root, not state.awaiting)
		ui.opacity(answer.root, state.awaiting and 0.5 or 1)
	end
	ui.visible(prompt, state.trading)
	ui.text(prompt, state.trading and unescape(state.prompt) or "")
end
function npc_chat_apply(state, lines, entries, items, lines_changed)
	frame:set_title(state.npc)
	ui.visible(give_slot, state.give)
	ui.enabled(give, state.can_give)
	ui.opacity(give_slot, state.can_give and 1 or DISABLED_OPACITY)
	ui.visible(shop_slot, state.shop)
	action(give, "game.npc_chat.give", state.token)
	action(shop, "game.npc_chat.shop", state.token)
	show_transcript(state, lines, lines_changed)
	show_answers(state, entries)
	ui.visible(trade, state.trading)
	ui.bind(trade, state.trade_token)
	ui.text(ui.find(trade, "give_items"), state.slots == 1 and "Give item" or "Give items")
	local columns = state.slots == 1 and 1 or 2
	ui.grid_columns(slots, columns)
	ui.size(slots, columns * slot_size + (columns - 1) * slot_gap, -1)
	cells:show(state.trading and items or {}, state.trading and state.slots or 0)
	-- One square per Give slot under the slots (same columns and width).
	local squares = state.trading and state.slots or 0
	local have = ui.child_count(slot_backdrop)
	while have < squares do
		local loaded = ui.load("backdrop_cell.xml")
		ui.add(slot_backdrop, ui.find(loaded, "backdrop_cell") or loaded)
		have = have + 1
	end
	while have > squares do
		ui.destroy(ui.child(slot_backdrop, have))
		have = have - 1
	end
	ui.grid_columns(slot_backdrop, columns)
	ui.size(slot_backdrop, columns * slot_size + (columns - 1) * slot_gap, -1)
	action(accept, "game.npc_chat.accept", state.trade_token)
	action(cancel, "game.npc_chat.cancel", state.trade_token)
	ui.enabled(accept, state.trading)
	ui.enabled(cancel, state.trading)
	fit_text()
end
