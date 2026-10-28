---Providers for mosaic tiling
local overdrip = require("lib.overdrip")
local clients_providers = require("providers.clients")

local popup_registry = require("lib.popup_registry")
local widget_registry = require("lib.widget_registry")

local get_popup = popup_registry()

local is_spliting_provider = overdrip.provider(false)
local gears = require("gears")
local wibox = require("wibox")
local awful = require("awful")
local split_grabber -- late binding
local InkWell = require("lib.widgets.InkWell")

local m = {}

-- tiling clients other than the focused one
local candidates_provider = overdrip.provider(function(ref)
	local clients = ref:watch(clients_providers.tiling_provider)
	local focused = ref:watch(clients_providers.focused_provider)
	local ret = {}
	for _, c in ipairs(clients) do
		if c ~= focused then
			table.insert(ret, c)
		end
	end
	return ret
end)

-- selected index, refresh when the list changes
local selected_index_provider = overdrip.provider(function(ref)
	ref:watch(candidates_provider)
	return 0 -- refresh when the list change
end)

local selected_client_provider = overdrip.provider(function(ref)
	local candidates = ref:watch(candidates_provider)
	local i = ref:watch(selected_index_provider)
	local n = #candidates
	if n == 0 then
		return nil
	end
	return candidates[((i - 1) % n) + 1]
end)

local function make_button(text, on_click)
	return wibox.widget({
		widget = InkWell,
		forced_height = 48,
		buttons = { awful.button({}, 1, on_click) },
		{
			widget = wibox.container.margin,
			margins = 10,
			{
				widget = wibox.widget.textbox,
				align = "center",
				valign = "center",
				text = text,
			},
		},
	})
end

function m.select_delta(delta)
	selected_index_provider:set(selected_index_provider.state + delta)
end

function m.hide(s)
	get_popup(s or awful.screen.focused()).visible = false
	split_grabber:stop()
end

function m.confirm(s)
	s = s or awful.screen.focused()
	local c = selected_client_provider.state
	m.hide(s)
	if not c then
		return
	end
	is_spliting_provider:set(true)
	local t = s.selected_tag
	c:move_to_tag(t)
end

m.widget = widget_registry(function(s)
	return overdrip.consumer_widget(function(ref)
		local candidates = ref:watch(candidates_provider)
		local c = ref:watch(selected_client_provider)

		local close_button = make_button("Close", function()
			m.hide(s)
		end)

		if #candidates == 0 then
			return wibox.widget({
				layout = wibox.layout.fixed.vertical,
				{
					widget = wibox.widget.textbox,
					align = "center",
					text = "(no other clients)",
				},
				close_button,
			})
		end

		local preview
		local ok, content = pcall(gears.surface, c and c.content)
		if ok then
			preview = wibox.widget.imagebox(content)
		else
			preview = wibox.widget.textbox("No preview")
		end

		return wibox.widget({
			layout = wibox.layout.fixed.vertical,
			{
				widget = wibox.container.place,
				halign = "center",
				valign = "center",
				forced_width = 640,
				forced_height = 360,
				preview,
			},
			{
				layout = wibox.layout.flex.horizontal,
				make_button("Prev", function()
					m.select_delta(-1)
				end),
				make_button("Next", function()
					m.select_delta(1)
				end),
			},
			{
				layout = wibox.layout.flex.horizontal,
				close_button,
				make_button("Ok", function()
					m.confirm(s)
				end),
			},
		})
	end)
end)

function m.show(s)
	s = s or awful.screen.focused()
	selected_index_provider:set(1)
	local popup = get_popup(s)
	popup.widget = m.widget(s)
	popup.visible = true
	popup.ontop = true

	split_grabber:start()
end

local action_next = function()
	m.select_delta(1)
end

local action_previous = function()
	m.select_delta(-1)
end

local action_quit = function()
	m.hide(awful.screen.focused())
end

local action_confirm = function()
	m.confirm(awful.screen.focused())
end

local keybindings = {
	["j"] = action_next,
	["k"] = action_previous,
	["l"] = action_next,
	["h"] = action_previous,
	["n"] = action_next,
	["p"] = action_previous,
	["t"] = action_confirm,
	["Return"] = action_confirm,
	["Space"] = action_confirm,
	["Escape"] = action_quit,
	["q"] = action_quit,
}

split_grabber = awful.keygrabber({
	keypressed_callback = function(_, _, key)
		local action = keybindings[key]
		if action then
			action()
		else
			action_quit()
		end
	end,
})

m.is_spliting_provider = is_spliting_provider
m.selected_index_provider = selected_index_provider

m.menuitem = {
	"Split screen",
	m.show,
}

return m
