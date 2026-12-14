-- Modern Pets (role prk.pets): keeps the role so the built-in Pets window stays away; the
-- Modern Control Center draws the Pets window (pets_window.lua there), because the game hands
-- the pet chat commands to the Control Center only. Toggle: Actions -> Pets -> Pet Info.
local root = ui.load("blank.xml")
ui.root(root)
