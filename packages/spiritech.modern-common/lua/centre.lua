-- Centre snapping for the bottom-centre stack.
-- The built-in snapping (Options -> Interface & HUD -> Windows and HUD -> Magnetism / Spacing)
-- lines windows up edge to edge with an even gap, but never on the screen's centre line.
-- Centre.attach(view) adds that: while dragging, a view whose middle comes within the
-- magnetism distance of the screen's middle snaps exactly onto it. Vertical snapping
-- (even gaps between stacked pieces) is left to the built-in rules.
--
-- Centre.attach(view, { eased = true }) uses Ra Compass's centre drag instead (MIT, zooraw):
-- the view slows as it nears the centre line, and Centre.release(view) on drag end drops it
-- onto the line when it was let go close by.
--
-- Load with: ui.require("spiritech.modern-common/centre").attach(view)
local Move = ui.require("core.move")

local M = {}
local centred = {}
local eased = {}
local gestures = {}

-- Reach used when the player has magnetism switched off (0): centre snapping still works.
local FALLBACK_REACH = 10

local SNAP_RADIUS, SNAP_STRENGTH, RELEASE_RADIUS = 46, 0.95, 18

local function softened(position, target)
	local delta = position - target
	local distance = math.abs(delta) / SNAP_RADIUS
	if distance >= 1 then return position end
	return target + delta * (1 - SNAP_STRENGTH * (1 - distance ^ 2) ^ 2)
end

-- Where a view picked up inside the snap range would have been dragged from, so it doesn't jump.
local function drag_origin(position, target)
	local low, high = target - SNAP_RADIUS, target + SNAP_RADIUS
	for _ = 1, 16 do
		local middle = (low + high) / 2
		if softened(middle, target) < position then low = middle else high = middle end
	end
	return (low + high) / 2
end

local function drag_axis(origin, target)
	local pickup = origin - target
	local pickup_distance = math.abs(pickup)
	local correction = 0
	if pickup_distance > 0 and pickup_distance < SNAP_RADIUS then
		correction = drag_origin(origin, target) - origin
	end
	return function(delta)
		local raw = origin + delta
		local offset = raw - target
		local distance = math.abs(offset)
		if correction ~= 0 and offset * pickup > 0 and distance < SNAP_RADIUS then
			local weight = math.min(distance / pickup_distance,
				(SNAP_RADIUS - distance) / (SNAP_RADIUS - pickup_distance))
			local value = softened(raw + correction * weight, target)
			return offset < 0 and math.max(raw, value) or math.min(raw, value)
		end
		return softened(raw, target)
	end
end

if not Move.spiritech_centre_drag then
	local drag = Move.drag
	Move.spiritech_centre_drag = drag
	Move.drag = function(view, x, y, bounded)
		local before_x = ui.local_x(view)
		local next_x, next_y = drag(view, x, y, bounded)
		if eased[view] then
			local parent_width = ui.parent_width(view)
			if parent_width > 0 then
				local target = (parent_width - ui.width(view)) / 2
				local gesture = gestures[view]
				if not gesture then
					gesture = { origin = before_x }
					gestures[view] = gesture
				end
				if gesture.target ~= target then
					gesture.target = target
					gesture.axis = drag_axis(gesture.origin, target)
				end
				gesture.x = gesture.axis(x - gesture.origin)
				next_x, next_y = Move.place(view, gesture.x, next_y, bounded)
			end
		elseif centred[view] then
			local parent_width = ui.parent_width(view)
			local middle = (parent_width - ui.width(view)) / 2
			local reach = ui.movable_geometry.magnetism()
			if reach <= 0 then reach = FALLBACK_REACH end
			if parent_width > 0 and math.abs(x - middle) <= reach then
				next_x, next_y = Move.place(view, middle, next_y, bounded)
			end
		end
		return next_x, next_y
	end
end

function M.attach(view, options)
	if options and options.eased then
		eased[view] = true
	else
		centred[view] = true
	end
	return view
end

-- Ends an eased drag: let go within RELEASE_RADIUS of the centre line, the view lands on it.
function M.release(view)
	local gesture = gestures[view]
	gestures[view] = nil
	if gesture and gesture.x and gesture.target and math.abs(gesture.x - gesture.target) <= RELEASE_RADIUS then
		Move.place(view, gesture.target, ui.local_y(view))
	end
end

return M
