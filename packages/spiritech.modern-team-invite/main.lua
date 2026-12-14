-- Modern Team Invite (role prk.team-invite): the built-in TeamInvite's logic and bindings
-- (Accept accepts; Decline and the close button decline), in a Modern prompt (prompt.xml).
local prompt = ui.load("prompt.xml")
local message = ui.find(prompt, "message")
local Buttons = ui.require("spiritech.modern-common/buttons")
local accept = Buttons.flat(prompt, "accept")
local decline = Buttons.flat(prompt, "decline")
ui.on_pointer(prompt, function() end) -- the prompt's pointer events end a button's hover (buttons.lua)
local close = ui.find(prompt, "close")
ui.text(ui.find(prompt, "window_title"), "Join Team?")
ui.root(prompt)

function team_invite_apply(invite)
	ui.text(message, "Want to join " .. invite.inviter .. "'s team?")
	ui.bind(accept, invite.reference)
	ui.action(accept, "game.team_invite.accept", invite.reference, "left")
	for _, view in ipairs({ decline, close }) do
		ui.bind(view, invite.reference)
		ui.action(view, "game.team_invite.decline", invite.reference, "left")
	end
end
