-- One shared ui.on_update for this package: the package's own callback (ui.on_update and
-- ui.stop_updates work as before, used by the Cooldowns window and the bars) plus watchers
-- added with mui_on_tick (the rollup panel follows its docked windows' height).
local base_on = ui.on_update
local own, watchers, running = nil, {}, false

local function tick(now)
	for _, watcher in ipairs(watchers) do pcall(watcher, now) end
	if own then return own(now) end
end

local function start()
	if not running then
		running = true
		base_on(tick)
	end
end

ui.on_update = function(callback)
	own = callback
	start()
end

ui.stop_updates = function()
	own = nil
end

function mui_on_tick(watcher)
	watchers[#watchers + 1] = watcher
	start()
end
