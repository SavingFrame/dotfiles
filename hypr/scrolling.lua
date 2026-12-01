-- Optional scrolling layout and shortcuts.
-- Enable with require("scrolling") after require("keybinds") in hyprland.lua.
-- Comment out that import and reload to return to dwindle and base keybindings.
-- https://wiki.hypr.land/configuring/layouts/scrolling-layout/

hl.config({
	general = {
		layout = "scrolling",
	},
	scrolling = {
		fullscreen_on_one_column = false,
		column_width = 0.5,
		explicit_column_widths = "0.333, 0.5, 0.667, 1.0",
		focus_fit_method = 1, -- Bring columns into view without always centering.
		wrap_focus = false,
		wrap_swapcol = false,
	},
	binds = {
		movefocus_cycles_fullscreen = true,
	},
	plugin = {
		scrolloverview = {
			gesture_distance = 300, -- how far is the "max" for the gesture
			scale = 0.5,           -- preferred overview scale
			workspace_gap = 100,
			layout = "vertical",   -- vertical, horizontal, or auto (per-monitor orientation)
			wallpaper = 2,         -- 0: global only, 1: per-workspace only, 2: both
			wallpaper_layer = "auto", -- auto, background, or bottom
			blur = true,           -- blur only the main overview wallpaper

			input = {
				scrolling_mode = 3, -- Vertical wheel: columns; horizontal wheel: workspaces.
			},
			shadow = {
				enabled = true,
				range = 50,
			},
		},
	},
})

-- On the one-to-two window transition, preserve the existing column's width
-- and give the new column the remainder. Later windows scroll as usual.
hl.on("window.open", function(window)
	-- Defer until mapping, layout placement, and focus updates have completed.
	hl.timer(function()
		if not window.mapped or window.floating or not window.active then
			return
		end

		local workspace = window.workspace
		if not workspace or workspace.tiled_layout ~= "scrolling" then
			return
		end

		local windows = hl.get_windows({ workspace = workspace, mapped = true, floating = false })
		if #windows ~= 2 then
			return
		end

		local other = windows[1] == window and windows[2] or windows[1]
		local current_layout, other_layout = window.layout, other.layout
		if not current_layout or not other_layout or not current_layout.column or not other_layout.column then
			return
		end
		if current_layout.column.index == other_layout.column.index
			or (window.fullscreen or 0) ~= 0 or (other.fullscreen or 0) ~= 0 then
			return
		end

		local remaining = 1 - other_layout.column.width
		-- Hyprland's minimum column width is 5%. If there is no room, split evenly.
		if remaining < 0.05 then
			hl.dispatch(hl.dsp.layout("fit all"))
		else
			-- Clear the stale camera offset before applying the final width.
			-- For the first column, full width fits its start to the viewport.
			-- For the second, minimum width centers the smaller tape; the
			-- final resize then fits its end to the viewport. Both dispatches
			-- run before the next frame, without changing focus or the pointer.
			local reset_width = current_layout.column.index == 0 and "1.0" or "0.05"
			hl.dispatch(hl.dsp.layout("colresize " .. reset_width))
			hl.dispatch(hl.dsp.layout(string.format("colresize %.9f", remaining)))
		end
	end, { timeout = 1, type = "oneshot" })
end)

local mainMod = "SUPER"

-- Override base workspace scrolling only while this module is imported.
hl.unbind(mainMod .. " + mouse_down")
hl.unbind(mainMod .. " + mouse_up")
-- Shift the viewport by a column's width on every wheel step.
-- move +/-col only fits the neighboring focused column into view, so it
-- can change focus without moving the viewport when that column is visible.
local function panColumn(direction)
	local reference
	for _, window in ipairs(hl.get_windows({ mapped = true, floating = false })) do
		local monitor = window.monitor
		local workspace = window.workspace
		if monitor and monitor.focused and workspace
			and workspace == (monitor.active_special_workspace or monitor.active_workspace)
			and workspace.tiled_layout == "scrolling" then
			reference = reference or window
			if window.active then
				reference = window
				break
			end
		end
	end
	if not reference then
		return
	end

	local monitor = reference.monitor
	local layout = reference.layout
	if not layout or not layout.column then
		return
	end
	local reserved = monitor.reserved
	local width = monitor.width / monitor.scale
	if monitor.transform % 2 == 1 then
		width = monitor.height / monitor.scale
	end
	width = width - reserved.left - reserved.right
	local distance = width * layout.column.width
	-- Negative move offsets pan toward columns on the right.
	hl.dispatch(hl.dsp.layout(string.format("move %+.9f", direction * distance)))
end

hl.bind(mainMod .. " + mouse_down", function() panColumn(-1) end)
hl.bind(mainMod .. " + mouse_up", function() panColumn(1) end)

-- Cycle preset column widths.
hl.bind(mainMod .. " + R", hl.dsp.layout("colresize +conf"))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.layout("colresize -conf"))

-- Reset every column on the current workspace to half width.
hl.bind(mainMod .. " + CTRL + R", hl.dsp.layout("colresize all 0.5"))

-- Reorder whole columns.
hl.bind(mainMod .. " + CTRL + H", hl.dsp.layout("swapcol l"))
hl.bind(mainMod .. " + CTRL + L", hl.dsp.layout("swapcol r"))
hl.bind(mainMod .. " + CTRL + left", hl.dsp.layout("swapcol l"))
hl.bind(mainMod .. " + CTRL + right", hl.dsp.layout("swapcol r"))

-- Join the neighboring column if alone, otherwise split into a new column.
hl.bind(mainMod .. " + bracketleft", hl.dsp.layout("consume_or_expel prev"))
hl.bind(mainMod .. " + bracketright", hl.dsp.layout("consume_or_expel next"))

-- Preserve Super+C for copy and Super+Shift+F for fullscreen.
hl.bind(mainMod .. " + CTRL + C", hl.dsp.layout("center"))
hl.bind(mainMod .. " + F", hl.dsp.layout("colresize 1.0")) -- Not a toggle; Super+R shrinks again.
hl.bind("SUPER + g", function()
	hl.plugin.scrolloverview.overview("toggle all")
end)
