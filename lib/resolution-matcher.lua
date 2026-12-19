--- Helpers for working with output modes
local awful = require("awful")

local M = {}

--- Get the preferred mode of an output, fallback to current mode
---@param output output
function M.get_preferred_mode(output)
	for _, mode in ipairs(output.modes or {}) do
		if mode.preferred then
			return mode
		end
	end
	return output.current_mode
end

--- Squared diagonal, no need for sqrt since we only compare
local function get_diag(w, h)
	return w ^ 2 + h ^ 2
end

--- Find the mode of output closest in size to the primary screen's mode,
--- keeping the aspect ratio of output's preferred mode
---@param output output
function M.match_primary_mode(output)
	local primary_mode = screen.primary.output.current_mode
	local primary_diag = get_diag(primary_mode.width, primary_mode.height)

	local preferred = M.get_preferred_mode(output)

	local best, best_dist
	for _, mode in ipairs(output.modes or {}) do
		-- Same aspect ratio, cross-multiply to avoid float comparison
		if mode.width * preferred.height == mode.height * preferred.width then
			local dist = math.abs(get_diag(mode.width, mode.height) - primary_diag)
			if best_dist == nil or dist < best_dist then
				best, best_dist = mode, dist
			end
		end
	end
	return best
end

--- Match output's mode and scale to the primary screen
---@param output output
function M.apply_primary_mode(output)
	local mode = M.match_primary_mode(output)
	output.scale = screen.primary.scale
	if mode then
		output.mode = mode
	end
end

--- Show a menu of outputs, click one to match it with the primary screen
function M.show_menu()
	local items = {}
	local primary = screen.primary.output.name
	for i = 1, output.count() do
		local o = output[i]
		if o.name ~= primary then
			local mode = o.current_mode
			local label = mode and string.format("%s (%dx%d)", o.name, mode.width, mode.height) or o.name
			table.insert(items, {
				label,
				function()
					M.apply_primary_mode(o)
				end,
			})
		end
	end
	local menu = awful.menu({ items = items })
	menu:show()
	return menu
end

return M
