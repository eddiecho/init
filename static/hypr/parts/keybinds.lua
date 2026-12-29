local vars = require("parts/variables")
local leader = require("parts/leader")

-- hypr-cheatsheet and the leader popup show each bind description. Give every bind a description.

-- Tap the leader key, then press one of these keys.
leader.define(vars.leader, function()
	local bind = leader.bind

	bind("SLASH", hl.dsp.exec_cmd("hypr-cheatsheet"), { description = "Show keybinds" })
	bind("SHIFT + M", hl.dsp.exit(), { description = "Exit Hyprland" })
	bind("SHIFT + L", hl.dsp.exec_cmd("hyprlock"), { description = "Lock screen" })
	bind("SPACE", hl.dsp.exec_cmd(vars.menu), { description = "Open launcher" })
	bind("B", hl.dsp.exec_cmd(vars.webBrowser), { description = "Open web browser" })
	bind("T", hl.dsp.exec_cmd(vars.terminal), { description = "Open terminal" })
	bind("D", hl.dsp.exec_cmd("discord"), { description = "Open Discord" })
	bind("S", hl.dsp.exec_cmd("steam"), { description = "Open Steam" })

	-- Layout and tiling
	bind("W", hl.dsp.window.close(), { description = "Close active window" })
	bind("J", hl.dsp.layout("togglesplit"), { description = "Toggle split" })
	-- bind("P", hl.dsp.window.pseudo(), { description = "Pseudo window" })
	-- bind("T", hl.dsp.window.float(), { description = "Toggle floating" })
	bind("F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Force full screen" })
	bind(
		"CTRL + F",
		hl.dsp.window.fullscreen_state({ internal = 0, client = 2 }),
		{ description = "Tiled full screen" }
	)
	bind("ALT + F", hl.dsp.window.fullscreen({ mode = "maximized" }), { description = "Full width" })

	-- Clipboard
	bind("C", hl.dsp.send_shortcut({ mods = "CTRL", key = "Insert" }), { description = "Copy" })
	bind("V", hl.dsp.send_shortcut({ mods = "SHIFT", key = "Insert" }), { description = "Paste" })
	bind("X", hl.dsp.send_shortcut({ mods = "CTRL", key = "X" }), { description = "Cut" })

	-- Move focus
	local focus = { keys = "← ↑ → ↓", description = "Move focus" }
	bind("LEFT", hl.dsp.focus({ direction = "l" }), { description = "Move focus left", hint = focus })
	bind("RIGHT", hl.dsp.focus({ direction = "r" }), { description = "Move focus right", hint = focus })
	bind("UP", hl.dsp.focus({ direction = "u" }), { description = "Move focus up", hint = focus })
	bind("DOWN", hl.dsp.focus({ direction = "d" }), { description = "Move focus down", hint = focus })

	-- Switch workspaces with [0-9]
	for i = 1, 10 do
		bind("code:" .. (9 + i), hl.dsp.focus({ workspace = i }), {
			description = "Switch to workspace " .. i,
			hint = { keys = "1 … 0", description = "Switch to workspace" },
		})
	end

	-- Move active window to a workspace with SHIFT + [0-9]
	for i = 1, 10 do
		bind("SHIFT + code:" .. (9 + i), hl.dsp.window.move({ workspace = i }), {
			description = "Move window to workspace " .. i,
			hint = { keys = "SHIFT + 1 … 0", description = "Move window to workspace" },
		})
	end

	-- TAB between workspaces
	bind("TAB", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
	bind("SHIFT + TAB", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
	bind("CTRL + TAB", hl.dsp.focus({ workspace = "previous" }), { description = "Former workspace" })

	-- Swap active window
	local swap = { keys = "SHIFT + ← ↑ → ↓", description = "Swap window" }
	bind(
		"SHIFT + LEFT",
		hl.dsp.window.swap({ direction = "l" }),
		{ description = "Swap window to the left", hint = swap }
	)
	bind(
		"SHIFT + RIGHT",
		hl.dsp.window.swap({ direction = "r" }),
		{ description = "Swap window to the right", hint = swap }
	)
	bind("SHIFT + UP", hl.dsp.window.swap({ direction = "u" }), { description = "Swap window up", hint = swap })
	bind("SHIFT + DOWN", hl.dsp.window.swap({ direction = "d" }), { description = "Swap window down", hint = swap })

	-- Resize active window. code:20 is the - key. code:21 is the = key.
	local width = { keys = "-  =", description = "Resize width" }
	local height = { keys = "SHIFT + -  =", description = "Resize height" }
	bind(
		"code:20",
		hl.dsp.window.resize({ x = -100, y = 0, relative = true }),
		{ description = "Expand window left", hint = width }
	)
	bind(
		"code:21",
		hl.dsp.window.resize({ x = 100, y = 0, relative = true }),
		{ description = "Shrink window left", hint = width }
	)
	bind(
		"SHIFT + code:20",
		hl.dsp.window.resize({ x = 0, y = -100, relative = true }),
		{ description = "Shrink window up", hint = height }
	)
	bind(
		"SHIFT + code:21",
		hl.dsp.window.resize({ x = 0, y = 100, relative = true }),
		{ description = "Expand window down", hint = height }
	)

	-- Toggle groups
	bind("G", hl.dsp.group.toggle(), { description = "Toggle window grouping" })
	bind("ALT + G", hl.dsp.window.move({ out_of_group = true }), { description = "Move active window out of group" })

	-- Join groups
	local join = { keys = "ALT + ← ↑ → ↓", description = "Move window into group" }
	bind(
		"ALT + LEFT",
		hl.dsp.window.move({ into_group = "l" }),
		{ description = "Move window to group on left", hint = join }
	)
	bind(
		"ALT + RIGHT",
		hl.dsp.window.move({ into_group = "r" }),
		{ description = "Move window to group on right", hint = join }
	)
	bind(
		"ALT + UP",
		hl.dsp.window.move({ into_group = "u" }),
		{ description = "Move window to group on top", hint = join }
	)
	bind(
		"ALT + DOWN",
		hl.dsp.window.move({ into_group = "d" }),
		{ description = "Move window to group on bottom", hint = join }
	)

	-- Navigate a single set of grouped windows
	bind("ALT + TAB", hl.dsp.group.next(), { description = "Next window in group" })
	bind("ALT + SHIFT + TAB", hl.dsp.group.prev(), { description = "Previous window in group" })

	-- Activate window in a group by number
	for i = 1, 5 do
		bind("ALT + " .. i, hl.dsp.group.active({ index = i }), {
			description = "Switch to group window " .. i,
			hint = { keys = "ALT + 1 … 5", description = "Switch to group window" },
		})
	end
end)

-- A mouse action cannot follow a key tap. These binds stay on the main modifier.
hl.bind(
	vars.mainMod .. " + mouse_down",
	hl.dsp.focus({ workspace = "e+1" }),
	{ description = "Scroll active workspace forward" }
)
hl.bind(
	vars.mainMod .. " + mouse_up",
	hl.dsp.focus({ workspace = "e-1" }),
	{ description = "Scroll active workspace backward" }
)
hl.bind(vars.mainMod .. " + ALT + mouse_down", hl.dsp.group.next(), { description = "Next window in group" })
hl.bind(vars.mainMod .. " + ALT + mouse_up", hl.dsp.group.prev(), { description = "Previous window in group" })
hl.bind(vars.mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move window" })
hl.bind(vars.mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window" })

-- Screenshot
hl.bind(
	"PRINT",
	hl.dsp.exec_cmd("hyprshot -m output -o ~/Pictures/Screenshots"),
	{ description = "Screenshot monitor to file" }
)
hl.bind(
	"CTRL + SHIFT + 3",
	hl.dsp.exec_cmd("hyprshot -m output --clipboard-only"),
	{ description = "Screenshot monitor to clipboard" }
)
hl.bind(
	"CTRL + SHIFT + 4",
	hl.dsp.exec_cmd("hyprshot -m region --clipboard-only"),
	{ description = "Screenshot region to clipboard" }
)

-- Cycle through applications on active workspace.
-- Original had two binds per key (cyclenext + bringactivetotop); merged into one
-- function so both fire, since Lua binds can only have one handler per key combo.
hl.bind("ALT + TAB", function()
	hl.dispatch(hl.dsp.window.cycle_next())
	hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end, { description = "Cycle to next window" })
hl.bind("ALT + SHIFT + TAB", function()
	hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
	hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end, { description = "Cycle to prev window" })

-- Laptop multimedia keys for volume and LCD brightness (repeatable + locked)
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),
	{ repeating = true, locked = true, description = "Volume up" }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ repeating = true, locked = true, description = "Volume down" }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ repeating = true, locked = true, description = "Toggle mute" }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ repeating = true, locked = true, description = "Toggle microphone mute" }
)
hl.bind(
	vars.mainMod .. " + SHIFT + M",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ locked = true, description = "Toggle microphone mute" }
)
hl.bind(
	"XF86MonBrightnessUp",
	hl.dsp.exec_cmd("brightnessctl s 5%+"),
	{ repeating = true, locked = true, description = "Brightness up" }
)
hl.bind(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd("brightnessctl s 5%-"),
	{ repeating = true, locked = true, description = "Brightness down" }
)

-- Player keys (requires playerctl)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Next track" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Play or pause" })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Play or pause" })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Previous track" })
