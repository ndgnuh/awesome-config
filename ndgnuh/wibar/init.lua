local wibox = require("wibox")
local awful = require("awful")
local beautiful = require("beautiful")

local client_info = require.rel("client_info")

local spawn_or_cycle = require("lib.spawn_or_cycle")
-- local ibus = require("lib.ibus")
-- local ibus = require("lib.ibus-spawn")
local ic = require("lib.icecream")

local gears = require("gears")
local upower = require("lib.upower")
local BatteryIcon = require("ndgnuh.widgets.BatteryIcon")
local IbusIcon = require.rel("ibus_icon")

local text_clock_command = spawn_or_cycle({
	command = "gnome-calendar",
	pattern = "org.gnome.Calendar",
})
local text_clock = wibox.widget({
	format = "<b>%a, %d/%m/%Y %H:%M</b>",
	widget = wibox.widget.textclock,
})
text_clock:connect_signal("button::press", function()
	text_clock_command:run()
end)

--- Pulse the wibar background to red and back while the battery is low
local LOW_BATTERY_COLOR = "#cc2222"
local PULSE_PERIOD = 2 -- seconds per red-and-back cycle
local PULSE_FPS = 30

local function mix(c1, c2, t)
	local r1, g1, b1, a1 = gears.color.parse_color(c1)
	local r2, g2, b2, a2 = gears.color.parse_color(c2)
	local function ch(x, y)
		return math.floor((x + (y - x) * t) * 255 + 0.5)
	end
	return string.format("#%02x%02x%02x%02x", ch(r1, r2), ch(g1, g2), ch(b1, b2), ch(a1, a2))
end

local function now()
	return require("lgi").GLib.get_monotonic_time() / 1e6
end

local function low_battery_pulse(bar)
	local normal_bg = beautiful.wibar_bg or beautiful.bg_normal
	local start = 0
	local timer = gears.timer({
		timeout = 1 / PULSE_FPS,
		callback = function()
			local elapsed = now() - start
			local t = (1 - math.cos(2 * math.pi * elapsed / PULSE_PERIOD)) / 2
			bar.bg = mix(normal_bg, LOW_BATTERY_COLOR, t)
		end,
	})

	local function on_low(_, is_low)
		if is_low and not timer.started then
			start = now()
			timer:start()
		elseif not is_low and timer.started then
			timer:stop()
			bar.bg = normal_bg
		end
	end

	upower:connect_signal("upower:low-battery", on_low)
	upower:init()
	on_low(upower, upower:is_low())
end

local wibar = function(s)
	-- default gutter
	local gutter = beautiful.gutter or 8

	local bar = awful.wibar({
		position = "top",
		screen = s,
		widget = {
			widget = wibox.container.margin,
			margins = {
				top = gutter / 2,
				bottom = gutter / 2,
				left = gutter,
				right = gutter,
			},
			{
				layout = wibox.layout.flex.horizontal,
				{
					widget = wibox.layout.fixed.horizontal,
					spacing = beautiful.gutter,
					client_info.ClientIcon,
					client_info.ClientTitle,
				},
				nil,
				{ -- Right widgets
					widget = wibox.container.place,
					halign = "right",
					{
						layout = wibox.layout.fixed.horizontal,
						expand = "none",
						spacing = beautiful.gutter,
						-- Lags in SomeWM, dunno why...
						wibox.widget.systray(),
						IbusIcon,
						BatteryIcon,
						text_clock,
					},
				},
			},
		},
	})

	low_battery_pulse(bar)
	return bar
end

return wibar
