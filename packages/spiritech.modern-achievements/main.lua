-- Modern Achievements (role prk.achievements): the built-in Achievements logic in the Modern
-- frame and palette, with drawn bars, square tier marks, flat category rows and our checkbox.
pcall(ui.require, "spiritech.modern-common/screenfit") -- keep window positions through fullscreen changes
local Window = ui.require("core.window")
local Theme = ui.require("spiritech.modern-common/theme")
local content = ui.load("content.xml")
local points = ui.find(content, "achievement_points")
local unlocked = ui.find(content, "achievement_unlocked")
local total_track = ui.find(content, "achievement_total_track")
local total_fill = ui.find(content, "achievement_total_fill")
local TOTAL_WIDTH, PROGRESS_WIDTH = 537, 212 -- as content.xml and row.xml, scrollbar shown
local title_button = ui.find(content, "title_button")
local category_list = ui.find(content, "category_list")
local achievement_list = ui.find(content, "achievement_list")
local achievement_scroll = ui.find(content, "achievement_scroll")
local hide_completed_toggle = ui.find(content, "hide_completed")
local hide_completed_checked = ui.find(content, "hide_completed_checked")
local hide_completed_unchecked = ui.find(content, "hide_completed_unchecked")
local sort_button = ui.find(content, "sort_button")
local SORT_PREFERENCE = "AchievementsSort"
local HIDE_COMPLETED_PREFERENCE = "AchievementsHideCompleted"
local WIDTH = 560
local UNLOCKED_COLOR = "#8FCF9A"
local LOCKED_COLOR = "#8B95A3"
local NAME_COLOR = "#E8ECF1"
local FOCUS_COLOR = "#4FB3BF"
local DONE_TIER_COLOR = "#8FCF9A"
local CURRENT_TIER_COLOR = "#F0C060"
local HIDDEN_TIER_COLOR = "#5E6875"
local TIER_LINE_COLOR = "#2A3039"
local focused = nil
local categories = {}
local rows = {}
local achievements = {}
local selected = nil
local selected_sub = nil

local frame = Window.create({
	title = "Achievements",
	content = content,
	width = WIDTH,
	resizable = false,
	horizontal = "center",
	vertical = "center",
	template = Theme.WINDOW_TEMPLATE,
	layout = function(window)
		ui.size(window.root, WIDTH, -1)
		ui.size(content, WIDTH - 11, -1)
		window:fit_title(WIDTH, true)
	end,
})
ui.root(frame.root)

local function bar(track, fill, fraction, fallback)
	local ok, width = pcall(ui.width, track)
	if not ok or not width or width <= 0 then width = fallback end
	local pixels = math.floor(width * math.max(0, math.min(1, fraction)) + 0.5)
	ui.visible(fill, pixels > 0)
	ui.size(fill, math.max(1, pixels), -1)
end

local function create_row()
	local root = ui.load("row.xml")
	ui.add(achievement_list, root)
	return {
		root = root,
		name = ui.find(root, "achievement_name"),
		reward = ui.find(root, "achievement_reward"),
		description = ui.find(root, "achievement_description"),
		track = ui.find(root, "achievement_track"),
		track_marks = ui.find(root, "achievement_track_marks"),
		track_labels = ui.find(root, "achievement_track_labels"),
		track_parts = {},
		progress_row = ui.find(root, "achievement_progress_row"),
		progress = ui.find(root, "achievement_progress"),
		progress_fill = ui.find(root, "achievement_progress_fill"),
		count = ui.find(root, "achievement_count"),
		status = ui.find(root, "achievement_status"),
		separator = ui.find(root, "achievement_separator"),
		icon = ui.find(root, "achievement_icon"),
	}
end

local LOCKED_ICON_OPACITY = 0.45

local function show_icon(row, achievement)
	ui.image(row.icon, achievement.gui_icon ~= "" and "gfx://" .. achievement.gui_icon
		or "rdb://icon/" .. tostring(achievement.icon))
	ui.opacity(row.icon, achievement.unlocked and 1 or LOCKED_ICON_OPACITY)
end

local function status_of(achievement)
	local parts = {}
	if achievement.unlocked then
		parts[#parts + 1] = "Unlocked " .. achievement.unlocked_on
	end
	if achievement.title ~= "" then
		parts[#parts + 1] = "Title: " .. achievement.title
	end
	return table.concat(parts, "   ")
end

local function with_thousands(number)
	local digits = tostring(number)
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (grouped:gsub("^,", ""))
end

local MARK_WIDTH = 11
local LABEL_HEIGHT = 16

local function label_width(tier_count)
	if tier_count <= 5 then
		return 41
	elseif tier_count <= 7 then
		return 34
	end
	return 28
end

local function compact(number)
	if number >= 1000000 then
		local millions = number / 1000000
		return (millions >= 10 and string.format("%d", millions // 1) or string.format("%.1f", millions):gsub("%.0$", "")) .. "M"
	elseif number >= 10000 then
		return string.format("%d", number // 1000) .. "k"
	elseif number >= 1000 then
		return (string.format("%.1f", number / 1000):gsub("%.0$", "")) .. "k"
	end
	return tostring(number)
end

local function block_of(tiers)
	table.sort(tiers, function(a, b) return a.tier < b.tier end)
	local current = tiers[#tiers]
	local holds_focus = false
	for _, tier in ipairs(tiers) do
		holds_focus = holds_focus or tier.key == focused
	end
	for _, tier in ipairs(tiers) do
		if not tier.unlocked then
			current = tier
			break
		end
	end
	return { tiers = tiers, current = current, focused = holds_focus }
end

local function is_shown(achievement)
	return achievement.category == selected and achievement.subcategory == (selected_sub or "")
end

local function shown_blocks()
	local blocks = {}
	local chains = {}
	for _, achievement in ipairs(achievements) do
		if is_shown(achievement) then
			if achievement.chain == "" then
				blocks[#blocks + 1] = { achievement }
			elseif chains[achievement.chain] == nil then
				chains[achievement.chain] = { achievement }
				blocks[#blocks + 1] = chains[achievement.chain]
			else
				local tiers = chains[achievement.chain]
				tiers[#tiers + 1] = achievement
			end
		end
	end
	for index, tiers in ipairs(blocks) do
		blocks[index] = block_of(tiers)
	end
	return blocks
end

local function closer_to_done(a, b)
	a, b = a.current, b.current
	if a.unlocked ~= b.unlocked then
		return not a.unlocked
	end
	return a.current / a.target > b.current / b.target
end

local function by_name(a, b)
	return a.current.name < b.current.name
end

local function by_points(a, b)
	if a.current.points ~= b.current.points then
		return a.current.points > b.current.points
	end
	return by_name(a, b)
end

local function last_unlocked_at(block)
	local latest = 0
	for _, tier in ipairs(block.tiers) do
		if tier.unlocked and tier.unlocked_at > latest then
			latest = tier.unlocked_at
		end
	end
	return latest
end

local function recently_unlocked(a, b)
	local a_at, b_at = last_unlocked_at(a), last_unlocked_at(b)
	if a_at ~= b_at then
		return a_at > b_at
	end
	return closer_to_done(a, b)
end

local SORTS = {
	{ id = "progress", label = "Closest to done", order = closer_to_done },
	{ id = "name", label = "Name", order = by_name },
	{ id = "points", label = "Most points", order = by_points },
	{ id = "recent", label = "Recently unlocked", order = recently_unlocked },
}

local sort = SORTS[1]
for _, choice in ipairs(SORTS) do
	if choice.id == ui.preference.read(SORT_PREFERENCE) then
		sort = choice
	end
end
local hide_completed = ui.preference.read(HIDE_COMPLETED_PREFERENCE) == "true"

local function listed_order(a, b)
	if a.focused ~= b.focused then
		return a.focused
	end
	return sort.order(a, b)
end

local function is_listed(block)
	return block.focused or not (hide_completed and block.current.unlocked)
end

local function add_track_part(row, parent, file)
	local part = ui.load(file)
	ui.add(parent, part)
	row.track_parts[#row.track_parts + 1] = part
	return part
end

local function tier_state(shown)
	if shown == nil then
		return "hidden"
	end
	return shown.unlocked and "done" or "current"
end

local function show_track(row, block)
	for _, part in ipairs(row.track_parts) do
		ui.destroy(part)
	end
	row.track_parts = {}
	local current = block.current
	local is_chain = current.chain ~= ""
	ui.visible(row.track, is_chain)
	if not is_chain then
		return
	end
	local width = label_width(current.tier_count)
	local inset = (width - MARK_WIDTH) / 2
	ui.borders(row.track_marks, inset, 0, inset, 0)
	for tier = 1, current.tier_count do
		local shown = block.tiers[tier]
		local state = tier_state(shown)
		if tier > 1 then
			local link = add_track_part(row, row.track_marks, "tier_link.xml")
			ui.fill_color(ui.find(link, "tier_line"), state == "done" and DONE_TIER_COLOR or TIER_LINE_COLOR)
			add_track_part(row, row.track_labels, "tier_gap.xml")
		end
		local mark = add_track_part(row, row.track_marks, "tier_mark.xml")
		ui.visible(ui.find(mark, "tier_mark_fill"), state == "done")
		ui.fill_color(ui.find(mark, "tier_mark_edge"), state == "done" and DONE_TIER_COLOR
			or state == "current" and CURRENT_TIER_COLOR or HIDDEN_TIER_COLOR)
		local label = add_track_part(row, row.track_labels, "tier_label.xml")
		ui.size(label, width, LABEL_HEIGHT)
		local target = state == "hidden" and "?" or width < 41 and compact(shown.target) or with_thousands(shown.target)
		ui.text(label, target)
		ui.text_color(label, state == "done" and DONE_TIER_COLOR or state == "current" and CURRENT_TIER_COLOR or LOCKED_COLOR)
	end
end

local function show_rows()
	local shown = {}
	for _, block in ipairs(shown_blocks()) do
		if is_listed(block) then
			shown[#shown + 1] = block
		end
	end
	table.sort(shown, listed_order)
	while #rows > #shown do
		ui.destroy(rows[#rows].root)
		rows[#rows] = nil
	end
	while #rows < #shown do
		rows[#rows + 1] = create_row()
	end
	for index, block in ipairs(shown) do
		local row = rows[index]
		local achievement = block.current
		show_track(row, block)
		ui.text(row.name, achievement.name)
		show_icon(row, achievement)
		ui.visible(row.separator, index > 1)
		ui.text_color(row.name, block.focused and FOCUS_COLOR
			or achievement.unlocked and UNLOCKED_COLOR or NAME_COLOR)
		ui.text(row.reward, tostring(achievement.points) .. " pts")
		ui.text(row.description, achievement.description)
		local counting = not achievement.unlocked and achievement.target > 1
		ui.visible(row.progress_row, counting)
		if counting then
			bar(row.progress, row.progress_fill, achievement.current / achievement.target, PROGRESS_WIDTH)
			ui.text(row.count, with_thousands(achievement.current) .. " / " .. with_thousands(achievement.target))
		end
		local status = status_of(achievement)
		ui.visible(row.status, status ~= "")
		ui.text(row.status, status)
		ui.text_color(row.status, achievement.unlocked and UNLOCKED_COLOR or LOCKED_COLOR)
	end
end

local show_categories

local function pick(category, subcategory)
	selected = category
	selected_sub = subcategory
	focused = nil
	show_categories()
	show_rows()
end

local function create_subcategory(entry)
	local sub = {}
	sub.button = ui.load("subcategory.xml")
	sub.count = ui.find(sub.button, "subcategory_count")
	ui.add(entry.subs_view, sub.button)
	ui.on_click(sub.button, function()
		pick(entry.name, sub.name)
	end)
	return sub
end

local function create_category()
	local entry = { subs = {} }
	entry.group = ui.load("category.xml")
	entry.button = ui.find(entry.group, "category_button")
	entry.count = ui.find(entry.group, "category_count")
	entry.subs_view = ui.find(entry.group, "category_subs")
	ui.add(category_list, entry.group)
	ui.on_click(entry.button, function()
		pick(entry.name, nil)
	end)
	return entry
end

local function count_of(counts, order, name)
	local count = counts[name]
	if count == nil then
		count = { unlocked = 0, total = 0, chains = {} }
		counts[name] = count
		order[#order + 1] = name
	end
	return count
end

local function tally(count, achievement)
	local is_chain = achievement.chain ~= ""
	if not is_chain or not count.chains[achievement.chain] then
		count.total = count.total + 1
	end
	if is_chain then
		count.chains[achievement.chain] = true
	end
	if achievement.unlocked and (not is_chain or achievement.tier == achievement.tier_count) then
		count.unlocked = count.unlocked + 1
	end
end

local function count_text(count)
	return tostring(count.unlocked) .. " / " .. tostring(count.total)
end

local function show_subcategories(entry, sub_order, sub_counts)
	while #entry.subs > #sub_order do
		ui.destroy(entry.subs[#entry.subs].button)
		entry.subs[#entry.subs] = nil
	end
	while #entry.subs < #sub_order do
		entry.subs[#entry.subs + 1] = create_subcategory(entry)
	end
	for index, name in ipairs(sub_order) do
		local sub = entry.subs[index]
		sub.name = name
		ui.text(sub.button, name)
		ui.text(sub.count, count_text(sub_counts[name]))
		ui.visual_selected(sub.button, entry.name == selected and name == selected_sub)
	end
	ui.visible(entry.subs_view, entry.name == selected and #sub_order > 0)
end

show_categories = function()
	local counts, order, subs = {}, {}, {}
	for _, achievement in ipairs(achievements) do
		local own = count_of(counts, order, achievement.category)
		subs[achievement.category] = subs[achievement.category] or { counts = {}, order = {} }
		if achievement.subcategory == "" then
			tally(own, achievement)
		else
			local sub = subs[achievement.category]
			tally(count_of(sub.counts, sub.order, achievement.subcategory), achievement)
		end
	end
	if selected == nil or counts[selected] == nil then
		selected = order[1]
		selected_sub = nil
	end
	if selected_sub ~= nil and (subs[selected] == nil or subs[selected].counts[selected_sub] == nil) then
		selected_sub = nil
	end
	while #categories > #order do
		ui.destroy(categories[#categories].group)
		categories[#categories] = nil
	end
	while #categories < #order do
		categories[#categories + 1] = create_category()
	end
	for index, name in ipairs(order) do
		local entry = categories[index]
		entry.name = name
		ui.text(entry.button, name)
		ui.text(entry.count, count_text(counts[name]))
		ui.visual_selected(entry.button, name == selected and selected_sub == nil)
		show_subcategories(entry, subs[name].order, subs[name].counts)
	end
end

local function show_titles(summary, titles)
	ui.menu.clear(title_button)
	for _, choice in ipairs(titles) do
		local index = ui.menu.action(title_button, choice.label, "game.achievements.pick_title", choice.token)
		ui.menu.checked(title_button, index, choice.selected)
	end
	ui.text(title_button, summary.title)
end

local function show_sort()
	for index, choice in ipairs(SORTS) do
		ui.menu.checked(sort_button, index, choice == sort)
	end
	ui.text(sort_button, sort.label)
end

for _, choice in ipairs(SORTS) do
	ui.menu.add(sort_button, choice.label, false, function()
		sort = choice
		ui.preference.write(SORT_PREFERENCE, choice.id, "text")
		show_sort()
		show_rows()
	end)
end
show_sort()

local function show_hide_completed()
	ui.visible(hide_completed_checked, hide_completed)
	ui.visible(hide_completed_unchecked, not hide_completed)
end

ui.on_click(hide_completed_toggle, function()
	hide_completed = not hide_completed
	ui.preference.write(HIDE_COMPLETED_PREFERENCE, tostring(hide_completed), "bool")
	show_hide_completed()
	show_rows()
	ui.scroll_top(achievement_scroll)
end)
show_hide_completed()

function achievements_focus(key)
	for _, achievement in ipairs(achievements) do
		if achievement.key == key then
			selected = achievement.category
			selected_sub = achievement.subcategory ~= "" and achievement.subcategory or nil
			show_categories()
			focused = key
			show_rows()
			ui.scroll_top(achievement_scroll)
			return
		end
	end
end

function achievements_apply(summary, list, titles)
	achievements = list
	ui.text(points, tostring(summary.points) .. " achievement points")
	ui.text(unlocked, tostring(summary.unlocked) .. " of " .. tostring(summary.total) .. " unlocked")
	bar(total_track, total_fill, summary.total > 0 and summary.unlocked / summary.total or 0, TOTAL_WIDTH)
	show_titles(summary, titles)
	show_categories()
	show_rows()
	frame:resize(WIDTH, -1)
end
