-- Curved and straight status bars from Ra Curved Bars (MIT, zooraw; see LICENSE-ra-curved-bars),
-- in Modern Status Bars. Changes: the box width and length are even, so a snapped pair is
-- centred on whole pixels; straight bars have square ends instead of round caps; the bar
-- background is the Modern panel colour and opacity (0xE60D1015), as on the NCU and CR boxes;
-- the 10% marks are the NCU and CR label grey (A3ADBA); horizontal bars fill left to right
-- (maximum on the right), and horizontal Health / Nano show 0 and the maximum beside the bar
-- ends; when straight, the bar's background runs on under those numbers.
ra_bar_root = ui.load("window.xml")
ui.root(ra_bar_root)
ui.fill_color(ra_bar_root, "")
ui.composite(ra_bar_root, false)

function ra_add_bar_menu(parent)
	local menu = ui.load("bar_menu.xml")
	ui.add(parent, menu)
	return menu
end

function ra_create_bar(parent, spec)
	local scale = 1.25 * (spec.anchor and 0.75 or 1)
	local cross_size, length = 2 * math.ceil(86 * scale / 2), 2 * math.ceil(176 * scale / 2)
	local label_pad = 2 * math.ceil(24 * scale)
	local menu_room = 140
	local layout = { straight = false, horizontal = false, reversed = false }
	local bar = ui.load("arc.xml")
	ui.add(parent, bar)
	local cross_offset, mirror_stroke
	local backing, arc, notches, input, maximum, zero
	local strips, fill_rows, empty_rows
	local handles = {}
	local in_reach
	local fraction, last_maximum, color = 0, nil, spec.color
	local fill_strips = {}
	local arc_midpoint, arc_half_height, arc_bow = 88, 74, 28
	local arc_radius = (arc_half_height ^ 2 + arc_bow ^ 2) / (2 * arc_bow)
	local bar_center = 10
	local arc_center_x = bar_center + arc_radius
	local outline_radius, fill_radius = 6, 4
	local stroke_width_scale = 1.15
	local fill_top = arc_midpoint - arc_half_height - fill_radius
	local fill_bottom = arc_midpoint + arc_half_height + fill_radius

	local function stroke_span(y, thickness)
		local dy = math.abs(y / scale - arc_midpoint)
		if layout.straight then
			local half_width = thickness * stroke_width_scale
			return (bar_center - half_width) * scale, (bar_center + half_width) * scale
		end
		local outer, inner = arc_radius + thickness, arc_radius - thickness
		-- Each circular edge meets the round end cap at its own tangent point.
		local cap = math.sqrt(math.max(0, thickness ^ 2 - (dy - arc_half_height) ^ 2))
		local end_x = bar_center + arc_bow
		local left = dy <= arc_half_height * outer / arc_radius
			and arc_center_x - math.sqrt(outer ^ 2 - dy ^ 2) or end_x - cap
		local right = dy <= arc_half_height * inner / arc_radius
			and arc_center_x - math.sqrt(inner ^ 2 - dy ^ 2) or end_x + cap
		local extra = (right - left) * (stroke_width_scale - 1) / 2
		return (left - extra) * scale, (right + extra) * scale
	end

	local function place_rectangle(view, x, y, width, height)
		x = x + cross_offset
		if mirror_stroke then x = cross_size - x - width end
		if layout.horizontal then
			-- The top row is the maximum: on the right, after the zero end.
			local horizontal_x = (layout.pad or 0) + length - y - height
			ui.size(view, height, width)
			ui.place(view, horizontal_x, x + (layout.cross_margin or 0))
		else
			ui.size(view, width, height)
			ui.place(view, x, y)
		end
	end

	local function add_strip(parent, y, left, right, height, color)
		local strip = ui.load("arc_strip.xml")
		ui.add(parent, strip)
		ui.fill_color(strip, color)
		local x = math.floor(left + 0.5)
		local width = math.floor(right + 0.5) - x
		place_rectangle(strip, x, y, width, height)
		strips[#strips + 1] = strip
		return strip
	end

	local function draw_stroke(arc, thickness, color, fill_rows)
		local top = (arc_midpoint - arc_half_height - thickness) * scale
		local bottom = (arc_midpoint + arc_half_height + thickness) * scale
		local samples = 4
		local max_alpha = fill_rows and 255 or 230
		local colors = {}
		local outline_runs = {}
		local left_samples, right_samples = {}, {}
		for y = math.floor(top), math.ceil(bottom) - 1 do
			local count = 0
			local first, last = math.huge, -math.huge
			for index = 1, samples do
				local sample_y = y + (index - 0.5) / samples
				if sample_y >= top and sample_y < bottom then
					local left, right = stroke_span(sample_y, thickness)
					count = count + 1
					left_samples[count], right_samples[count] = left, right
					first = math.min(first, math.floor(left))
					last = math.max(last, math.ceil(right))
				end
			end
			local strips
			if fill_rows then
				strips = {}
				fill_rows[#fill_rows + 1] = strips
			end

			-- Sample edge coverage and join adjacent pixels with equal opacity.
			local start, previous = first, 0
			for x = first, last do
				local coverage = 0
				for index = 1, count do
					coverage = coverage + math.max(0, math.min(x + 1, right_samples[index]) - math.max(x, left_samples[index]))
				end
				local alpha = math.floor(max_alpha * coverage / samples + 0.5)
				if alpha ~= previous then
					if previous > 0 then
						local paint = colors[previous]
						if not paint then
							paint = string.format("#%02X%s", previous, color)
							colors[previous] = paint
						end
						if strips then
							local strip = add_strip(arc, y, start, x, 1, paint)
							if spec.target then fill_strips[strip] = previous end
							ui.opacity(strip, 0)
							strips[#strips + 1] = strip
						else
							-- A static outline run can span consecutive rows with the same coverage.
							local key = (start * cross_size + x) * 256 + previous
							local run = outline_runs[key]
							if run and run.bottom < y then
								add_strip(arc, run.y, start, x, run.bottom - run.y, paint)
								run = nil
							end
							if not run then
								run = { y = y, left = start, right = x, paint = paint }
								outline_runs[key] = run
							end
							run.bottom = y + 1
						end
					end
					start, previous = x, alpha
				end
			end
		end
		for _, run in pairs(outline_runs) do
			add_strip(arc, run.y, run.left, run.right, run.bottom - run.y, run.paint)
		end
	end

	local function build_stroke(color)
		if layout.straight and (layout.pad or 0) > 0 then
			-- Straight horizontal Health / Nano: the background runs on past both ends under the numbers
			local top = math.floor((arc_midpoint - arc_half_height - outline_radius) * scale)
			local bottom = math.ceil((arc_midpoint + arc_half_height + outline_radius) * scale)
			local left, right = stroke_span(arc_midpoint * scale, outline_radius)
			add_strip(backing, top - layout.pad, left, right, bottom - top + 2 * layout.pad, "#E60D1015")
		else
			draw_stroke(backing, outline_radius, "0D1015")
		end
		draw_stroke(arc, fill_radius, color, fill_rows)
		for index = 1, 9 do
			local y = (fill_bottom - (fill_bottom - fill_top) * index / 10) * scale
			local left, right = stroke_span(y, fill_radius)
			add_strip(notches, math.floor(y), left, right, 2 * scale, "#A3ADBA")
		end
	end

	local function layout_input()
		local top = math.floor((arc_midpoint - arc_half_height - outline_radius) * scale)
		local bottom = math.ceil((arc_midpoint + arc_half_height + outline_radius) * scale)
		-- Follow the outline in short bands so transparent space does not cover neighboring bars.
		local index = 0
		for y = top, bottom - 1, 12 do
			index = index + 1
			local stop = math.min(y + 12, bottom)
			local middle = math.max(y, math.min(arc_midpoint * scale, stop))
			local left_middle, right_middle = stroke_span(middle, outline_radius)
			local left_start, right_start = stroke_span(y, outline_radius)
			local left_end, right_end = stroke_span(stop, outline_radius)
			local left = math.max(0, math.floor(math.min(left_middle, left_start, left_end)) - 2)
			local right = math.ceil(math.max(right_middle, right_start, right_end)) + 2
			local handle = handles[index]
			if not handle then
				handle = ui.load("arc_input.xml")
				ui.add(input, handle)
				handles[index] = handle
			end
			place_rectangle(handle, left, y, right - left, stop - y)
		end
	end

	local function show_arc_fill(fraction)
		local rows = fill_rows
		local empty = (1 - math.max(0, math.min(1, fraction))) * #rows
		local previous = empty_rows or #rows
		if empty == previous then return end
		empty_rows = empty
		-- Only the rows swept by the moving fill edge can change.
		local first = math.floor(math.min(previous, empty)) + 1
		local last = math.ceil(math.max(previous, empty))
		for index = first, last do
			local opacity = math.max(0, math.min(1, index - empty))
			for _, strip in ipairs(rows[index]) do
				ui.opacity(strip, opacity)
			end
		end
	end

	local function layout_numbers()
		if spec.anchor or spec.target then return end
		local edge = (layout.straight or layout.horizontal) and 7 * scale or 2 * scale
		local side = layout.horizontal and cross_size / 2 + 8 * scale or 20 * scale
		local align_end = mirror_stroke
		if not layout.straight then
			-- Measure the outside edge where the endpoint label meets the curve.
			local label_extent = layout.horizontal and 33 or 11
			local outer = stroke_span(edge + label_extent * scale, outline_radius) + cross_offset
			side = math.ceil(cross_size - outer + 3 * scale)
			align_end = not mirror_stroke
		end
		local near = align_end and 0 or side
		local far = align_end and side or 0
		local align = align_end and "end" or "start"
		if layout.horizontal then
			ui.borders(zero, 0, 0, layout.width - layout.pad + 4, 0)
			ui.align(zero, "end", "center")
			ui.borders(maximum, layout.pad + length + 4, 0, 0, 0)
			ui.align(maximum, "start", "center")
		else
			ui.borders(maximum, near, edge, far, 0)
			ui.align(maximum, align, "start")
			ui.borders(zero, near, 0, far, edge)
			ui.align(zero, align, "end")
		end
	end

	local function apply_layout(straight, horizontal, reversed)
		straight = spec.target or straight
		local resize = not layout.width or horizontal ~= layout.horizontal
		-- Flip: curved bars bow the other way; straight vertical bars mirror (numbers on the other side)
		local flippable = not straight or not horizontal
		local flip = flippable and reversed ~= layout.reversed
		layout.reversed = reversed
		if not resize and straight == layout.straight and not flip then return end
		layout.straight, layout.horizontal = straight, horizontal
		local center_horizontal = horizontal and not spec.anchor
		-- Health and Nano share an endpoint height. Curved versions bow to opposite sides of it.
		local end_center = (straight and bar_center or bar_center + arc_bow) * scale
		local center = spec.target and 14 * scale or cross_size / 2
		cross_offset = center_horizontal and math.floor(center - end_center + 0.5) or 0
		mirror_stroke = spec.mirrored and not (center_horizontal and straight)
		if flippable and reversed then mirror_stroke = not mirror_stroke end
		if resize then
			layout.pad = (horizontal and not spec.anchor and not spec.target) and label_pad or 0
			layout.width = horizontal and length + 2 * layout.pad or cross_size
			layout.height = horizontal and math.max(cross_size, menu_room) or length
			layout.cross_margin = horizontal and (layout.height - cross_size) / 2 or 0
			for _, view in ipairs({ bar, backing, arc, notches, input }) do
				ui.size(view, layout.width, layout.height)
			end
		end
		layout_numbers()
		layout_input()
		if strips then
			for _, strip in ipairs(strips) do ui.destroy(strip) end
		end
		strips, fill_rows, empty_rows = {}, {}, nil
		fill_strips = {}
		build_stroke(color)
		show_arc_fill(fraction)
	end

	backing = ui.find(bar, "backing")
	arc, notches = ui.find(bar, "arc"), ui.find(bar, "notches")
	input = ui.find(bar, "input_regions")
	maximum, zero = ui.find(bar, "scale_maximum"), ui.find(bar, "scale_zero")
	if spec.anchor or spec.target then
		ui.visible(maximum, false)
		ui.visible(zero, false)
	else
		ui.font_size(maximum, 11 * scale)
		ui.font_size(zero, 11 * scale)
	end

	function layout.update(value, maximum_text, fill_color)
		fraction = value
		show_arc_fill(fraction)
		if maximum_text and maximum_text ~= last_maximum then
			ui.text(maximum, maximum_text)
			last_maximum = maximum_text
		end
		if fill_color and fill_color ~= color then
			color = fill_color
			local paints = {}
			for strip, alpha in pairs(fill_strips) do
				local paint = paints[alpha]
				if not paint then
					paint = string.format("#%02X%s", alpha, color)
					paints[alpha] = paint
				end
				ui.fill_color(strip, paint)
			end
		end
	end

	function layout.set_in_reach(value)
		if in_reach == value then return end
		in_reach = value
		ui.opacity(arc, value and 1 or 0.7)
		ui.opacity(notches, value and 1 or 0.7)
	end

	layout.view, layout.handles, layout.apply = bar, handles, apply_layout
	return layout
end
