local property_popup -- late binding
local input_mode_popup -- late binding

local wibox = require("wibox")
local awful = require("awful")
local gears = require("gears")
local beautiful = require("beautiful")

local m = {}

function m.show(popup)
	popup.visible = true
end

function m.hide(popup)
	popup.visible = false
end

local function create_popup()
	local radius = 10
	local shadow_color = beautiful.primary or "#ffffffAA"
	local p = awful.popup({
		screen = screen.primary,
		placement = awful.placement.centered,
		widget = wibox.widget.textbox(""),
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, radius)
		end,
		shadow = {
			corner_radius = 10,
			color = shadow_color,
		},
		ontop = true,
		visible = false,
		animation = {
			visible = {
				duration = 0.2,
				enter = { "fade", "slide_left" },
				exit = { "fade", "slide_right" },
			},
		},
	})

	return p
end

m.get_property_popup = function()
	if not property_popup then
		property_popup = create_popup()
	end

	return property_popup
end

m.get_input_mode_popup = function()
	if not input_mode_popup then
		input_mode_popup = create_popup()
	end

	return input_mode_popup
end

return m
