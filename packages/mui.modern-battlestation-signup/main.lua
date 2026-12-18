-- Modern Battle Station sign-up (role prk.battlestation-signup): the built-in
-- BattlestationSignup's logic and bindings in the Modern frame, with flat buttons. The role
-- name follows the client's pattern; the client does not offer it yet, so this package only
-- loads once it does.
pcall(ui.require, "mui.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Theme = ui.require("mui.modern-common/theme")
local Buttons = ui.require("mui.modern-common/buttons")
local content = ui.load("content.xml")
local place = ui.find(content, "place")
local notice = ui.find(content, "notice")
local sign_up = Buttons.flat(content, "sign_up")
local leave_queue = Buttons.flat(content, "leave_queue")
local sides = { Buttons.flat(content, "side_1"), Buttons.flat(content, "side_2") }
local side_labels = { ui.find(content, "side_1_label"), ui.find(content, "side_2_label") }
local DISABLED = 0.45
local width = 400
local frame = Window.create({
	template = Theme.WINDOW_TEMPLATE,
	title = "Battle Station",
	content = content,
	width = width,
	resizable = false,
	horizontal = "center",
	vertical = "center",
	layout = function(window)
		ui.size(window.root, width, -1)
		ui.size(content, width - Window.CONTENT_SIDES, -1)
		window:fit_title(width, true)
	end,
})
ui.root(frame.root)

local function enable(button, on)
	ui.enabled(button, on)
	ui.opacity(button, on and 1 or DISABLED)
end

function battlestation_signup_apply(signup, choices)
	ui.text(place, signup.place)
	ui.text(notice, signup.notice)
	ui.visible(notice, signup.notice ~= "")
	for index, button in ipairs(sides) do
		local side = choices[index]
		ui.visible(button, side ~= nil)
		if side then
			ui.text(side_labels[index], side.label)
			ui.selected(button, side.chosen)
			enable(button, not signup.queued)
			ui.bind(button, side.reference)
			ui.action(button, "game.battlestation.choose_side", side.reference, "left")
		end
	end
	enable(sign_up, not signup.queued)
	enable(leave_queue, signup.queued)
	for _, button in ipairs({ sign_up, leave_queue }) do
		ui.bind(button, signup.reference)
	end
	ui.action(sign_up, "game.battlestation.sign_up", signup.reference, "left")
	ui.action(leave_queue, "game.battlestation.leave_queue", signup.reference, "left")
	frame:resize(width, -1)
end
