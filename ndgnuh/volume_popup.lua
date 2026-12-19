--- Volume popup: | icon | horizontal bar | value |
---
--- Usage:
---   require("ndgnuh.volume_popup").init() -- in rc.lua
---   awful.keyboard.append_global_keybindings(volume_popup.get_media_keys())
---
--- Source of truth:
---   - `pactl subscribe` when pactl is available, so any volume change
---     (keys, pavucontrol, scripts...) shows the popup.
---   - otherwise the media keys from `get_media_keys()`, querying the volume
---     with wpctl after each press.
local awful = require("awful")
local gears = require("gears")
local wibox = require("wibox")
local beautiful = require("beautiful")
local icons = require("assets.icons")
local GLib = require("lgi").GLib

local HIDE_TIMEOUT = 1.5
local BAR_WIDTH = 240
local ICON_SIZE = 32
local VALUE_WIDTH = 64 -- fits "150%"
local MUTED_COLOR = "#808080"

local m = {}

--- State
---@type number|nil 0..100+, nil until known
m.volume = nil
---@type boolean|nil nil until known
m.muted = nil

--- UI
local function icon_for(volume, muted)
	local path
	if muted then
		path = icons.volume.volume_off
	elseif volume == 0 then
		path = icons.volume.volume_mute
	elseif volume < 50 then
		path = icons.volume.volume_down
	else
		path = icons.volume.volume_up
	end
	return gears.color.recolor_image(path, muted and MUTED_COLOR or (beautiful.fg_normal or "#ffffff"))
end

local popup, icon, bar, value, hide_timer

local function create_popup()
	local gutter = beautiful.gutter or 8
	local widget = wibox.widget({
		widget = wibox.container.margin,
		margins = gutter * 2,
		{
			layout = wibox.layout.fixed.horizontal,
			spacing = gutter * 1.5,
			{
				widget = wibox.container.place,
				{
					id = "icon",
					widget = wibox.widget.imagebox,
					forced_width = ICON_SIZE,
					forced_height = ICON_SIZE,
				},
			},
			{
				widget = wibox.container.place,
				{
					id = "bar",
					widget = wibox.widget.progressbar,
					animation = { value = 0.15 }, -- seconds, animates every bar.value change
					max_value = 100,
					forced_width = BAR_WIDTH,
					forced_height = gutter,
					shape = gears.shape.rounded_bar,
					bar_shape = gears.shape.rounded_bar,
					background_color = beautiful.bg_minimize or "#ffffff22",
					color = beautiful.primary or "#ffffff",
				},
			},
			{
				id = "value",
				widget = wibox.widget.textbox,
				font = "sans bold 12",
				forced_width = VALUE_WIDTH,
				align = "right",
			},
		},
	})

	icon = widget:get_children_by_id("icon")[1]
	bar = widget:get_children_by_id("bar")[1]
	value = widget:get_children_by_id("value")[1]

	popup = awful.popup({
		screen = screen.primary,
		placement = awful.placement.centered,
		widget = widget,
		shape = function(cr, w, h)
			gears.shape.rounded_rect(cr, w, h, 10)
		end,
		ontop = true,
		visible = false,
	})

	hide_timer = gears.timer({
		timeout = HIDE_TIMEOUT,
		single_shot = true,
		callback = function()
			popup.visible = false
		end,
	})
end

function m.show()
	if m.volume == nil then
		return
	end
	if not popup then
		create_popup()
	end

	icon.image = icon_for(m.volume, m.muted)
	bar.value = math.min(m.volume, 100)
	bar.color = m.muted and MUTED_COLOR or (beautiful.primary or "#ffffff")
	local text = tostring(m.volume) .. "%"
	value.markup = m.muted and ('<span foreground="' .. MUTED_COLOR .. '">' .. text .. "</span>") or text

	popup.screen = screen.primary
	popup.visible = true
	hide_timer:again()
end

--- Store new state, show the popup when it changed
---@param volume number
---@param muted boolean
---@param silent? boolean do not show the popup (initial query)
local function set_state(volume, muted, silent)
	if volume == m.volume and muted == m.muted then
		return
	end
	m.volume = volume
	m.muted = muted
	if not silent then
		m.show()
	end
end

--- pactl backend
local PACTL_QUERY = "pactl get-sink-volume @DEFAULT_SINK@; pactl get-sink-mute @DEFAULT_SINK@"

local function pactl_query(silent)
	awful.spawn.easy_async_with_shell(PACTL_QUERY, function(stdout)
		-- Volume: front-left: 26214 /  40% / -23.88 dB, ...
		-- Mute: no
		local volume = tonumber(stdout:match("(%d+)%%"))
		if volume then
			set_state(volume, stdout:match("Mute: yes") ~= nil, silent)
		end
	end)
end

local function pactl_subscribe()
	local pid
	pid = awful.spawn.with_line_callback({ "pactl", "subscribe" }, {
		stdout = function(line)
			-- Event 'change' on sink #56 / Event 'change' on server (default sink changed)
			if line:match("on sink #") or line:match("on server") then
				pactl_query()
			end
		end,
		exit = function()
			-- pipewire-pulse restarted, try again later
			gears.timer.start_new(2, function()
				pactl_subscribe()
				return false
			end)
		end,
	})
	awesome.connect_signal("exit", function()
		if type(pid) == "number" then
			awesome.kill(pid, 15)
		end
	end)
end

--- media keys backend (wpctl)
local function wpctl_query(silent)
	awful.spawn.easy_async("wpctl get-volume @DEFAULT_AUDIO_SINK@", function(stdout)
		-- Volume: 0.45 [MUTED]
		local volume = tonumber(stdout:match("Volume:%s*([%d%.]+)"))
		if volume then
			set_state(math.floor(volume * 100 + 0.5), stdout:match("%[MUTED%]") ~= nil, silent)
		end
	end)
end

--- Media keys, to be added to the global keybindings (ndgnuh/keybindings.lua).
--- Without pactl, the keys are what updates the state: each key reads the
--- volume back once its wpctl command has finished.
---@return table keys list of awful.key
function m.get_media_keys()
	local function run(cmd)
		return function()
			awful.spawn.easy_async(cmd, function()
				if not m.use_pactl then
					wpctl_query()
				end
			end)
		end
	end

	return {
		awful.key({
			modifiers = {},
			key = "XF86AudioRaiseVolume",
			on_press = run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"),
			description = "raise volume",
			group = "Audio",
		}),
		awful.key({
			modifiers = {},
			key = "XF86AudioLowerVolume",
			on_press = run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
			description = "lower volume",
			group = "Audio",
		}),
		awful.key({
			modifiers = {},
			key = "XF86AudioMute",
			on_press = run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
			description = "mute output",
			group = "Audio",
		}),
		awful.key({
			modifiers = {},
			key = "XF86AudioMicMute",
			on_press = function()
				awful.spawn("wpctl set-mute @DEFAULT_SOURCE@ toggle")
			end,
			description = "mute microphone",
			group = "Audio",
		}),
	}
end

--- Start listening for volume changes (does not bind any key)
function m.init()
	if m._initialized then
		return
	end
	m._initialized = true

	m.use_pactl = GLib.find_program_in_path("pactl") ~= nil
	if m.use_pactl then
		pactl_query(true)
		pactl_subscribe()
	else
		wpctl_query(true)
	end
end

return m
