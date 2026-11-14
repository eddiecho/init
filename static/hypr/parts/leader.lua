local M = {}

local SUBMAP = "leader"

-- The catppuccin home-manager module generates themes/catppuccin.lua. Hosts without catppuccin do not have this file.
local has_theme, theme = pcall(require, "themes.catppuccin")
local accent = has_theme and theme.accent or nil

local rows = {}
local seen = {}
local popup

local function add_row(keys, description)
	if seen[keys] then
		return
	end
	seen[keys] = true
	table.insert(rows, { keys = keys, description = description })
end

-- The space padding aligns the columns only if misc.font_family is a monospace font.
local function popup_text()
	local width = 0
	for _, row in ipairs(rows) do
		width = math.max(width, utf8.len(row.keys))
	end
	local lines = {}
	for _, row in ipairs(rows) do
		table.insert(lines, row.keys .. string.rep(" ", width - utf8.len(row.keys) + 2) .. row.description)
	end
	return table.concat(lines, "\n")
end

local function hide()
	if popup and popup:is_alive() then
		popup:dismiss()
	end
	popup = nil
end

local function enter()
	hl.dispatch(hl.dsp.submap(SUBMAP))
	hide()
	popup = hl.notification.create({
		text = popup_text(),
		timeout = 60000,
		icon = "none",
		font_size = 12,
		color = accent,
	})
end

local function leave()
	hl.dispatch(hl.dsp.submap("reset"))
	hide()
end

-- Bind keys in the leader submap. Each bind leaves the submap before it runs its action.
-- Call this function only from the function given to M.define.
-- opts.hint = { keys, description } replaces the popup row. Binds with the same hint keys share one row.
function M.bind(keys, action, opts)
	hl.bind(keys, function()
		leave()
		hl.dispatch(action)
	end, { description = opts.description })
	local hint = opts.hint or { keys = keys, description = opts.description }
	add_row(hint.keys, hint.description)
end

function M.define(leader_key, fn)
	rows = {}
	seen = {}
	hl.bind(leader_key, enter, { release = true, description = "Leader key" })
	hl.define_submap(SUBMAP, function()
		fn()
		hl.bind("escape", leave, { description = "Cancel" })
		hl.bind(leader_key, leave, { release = true, description = "Cancel" })
		add_row("ESC", "Cancel")
	end)
end

return M
