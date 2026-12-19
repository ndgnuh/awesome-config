local gears = require("gears")
local ruled = require("ruled")
local awful = require("awful")
local apps = require("lib.apps")
local beautiful = require("beautiful")
local client_api = require("lib.client_api")

do
	local rule = function(c)
		local actual_floating = c.floating and not c.fullscreen
		if actual_floating then
			c.above = true
			c.titlebars_enabled = true
			c.border_width = 2
			c.border_color = "#ffffff"
			c.shadow = {
				enabled = true,
				color = beautiful.primary or "#1d1f21",
				radius = 10, -- blur radius
				spread = 0, -- grow the shadow beyond the frame
				offset_x = 1,
				offset_y = 1,
				corner_radius = 10,
				opacity = 0.75, -- 0..1
				clip_directional = false, -- true: clip the shadow on sides away from the offset
			}
		else
			c.above = false
			c.titlebars_enabled = false
			c.border_width = 0
			c.shadow = false
		end
	end
	client.connect_signal("property::floating", rule)
	client.connect_signal("property::fullscreen", rule)
end

ruled.client.connect_signal("request::rules", function()
	-- @DOC_GLOBAL_RULE@
	-- All clients will match this rule.
	ruled.client.append_rule({
		id = "global",
		rule = {},
		properties = {
			focus = awful.client.focus.filter,
			raise = true,
			screen = awful.screen.preferred,
			placement = awful.placement.no_overlap + awful.placement.no_offscreen,
		},
	})

	-- transient windows
	ruled.client.append_rule({
		id = "transient",
		rule_any = {},
		callback = function(c)
			local tc = c.transient_for
			if tc then
				c.floating = true
				c.sticky = false
				c.above = true
				c.shadow = true
			end
		end,
	})

	-- @DOC_FLOATING_RULE@
	-- Floating clients.
	ruled.client.append_rule({
		id = "floating",
		rule_any = require("rules.floating_sticky_clients"),
		properties = {},
		callback = function(c)
			-- Do not set ontop = true for dialogs
			-- They *will* crash the WM.
			-- Except for some other class
			-- if c.type ~= "dialog" or c.class == "dragon-drop" then
			-- 	c.ontop = true
			-- end
			gears.timer.delayed_call(function()
				c.ontop = true
				return false
			end)
			c.above = true
			c.floating = true
			c.sticky = true
			c.titlebars_enabled = true
			c.placement = awful.placement.no_offscreen + awful.placement.centered
		end,
	})

	-- Rules for dialog
	-- Can't have on-top, property set to true, because
	-- it will crash the WM
	ruled.client.append_rule({
		id = "dialogs",
		rule_any = { type = { "dialog" } },
		properties = {
			above = true,
			placement = awful.placement.no_offscreen + awful.placement.centered,
		},
	})

	-- Rules for Zalo.exe
	-- For some reason, it does not display properly at the start
	ruled.client.append_rule({
		id = "zalo",
		rule_any = { class = { "zalo.exe", "Zalo.exe" } },
		properties = {
			floating = true,
			placement = awful.placement.no_offscreen + awful.placement.centered,
		},
		callback = function(c)
			gears.timer.delayed_call(function()
				client_api.move_to_volatile(c)
				client_api.normalize(c)
				return false
			end)
		end,
	})

	-- @DOC_DIALOG_RULE@
	-- Add titlebars to normal clients and dialogs
	ruled.client.append_rule({
		-- @DOC_CSD_TITLEBARS@
		id = "titlebars",
		rule_any = { type = { "normal", "dialog" } },
		properties = { titlebars_enabled = false },
	})

	ruled.client.append_rule({
		id = "Julia Makie",
		rule = { class = "GLWindow", name = "Makie" },
		properties = { floating = true, ontop = true },
	})

	ruled.client.append_rule({
		id = "Wine",
		rule = {},
		callback = function(c)
			local class = c.class or ""
			if class:lower():match("%.exe$") then
				c.floating = true
				c.ontop = true
			end
		end,
	})
end)

--- All normal clients are moved to volatile tag
local manage_callback = function(c)
	-- ic({ c.type, c.name, c.class })
	if c.type ~= "normal" then
		return
	end

	if gears.string.startswith(c.class, "xdg-desktop-portal") then
		c.floating = true
		awful.placement.centered(c)
		return
	end

	--- Keep fullscreen clients fullscreen
	if c.fullscreen then
		client_api.move_to_volatile(c)
		return
	end

	if c.transient_for then
		c.floating = true
		c.above = true
		awful.placement.centered(c)
		return
	end

	-- local pid = c.pid
	-- local fc = client.focus
	-- if fc and fc ~= c and fc.pid == pid then
	-- 	if apps.match(c, "libreoffice") then
	-- 	else
	-- 		c.floating = true
	-- 		c.above = true
	-- 		awful.placement.centered(c)
	-- 		return
	-- 	end
	-- end

	if not c.floating and c.type == "normal" then
		client_api.force_normalize(c)
		client_api.move_to_volatile(c)
	else
		awful.placement.centered(c)
	end
end
client.connect_signal("request::manage", manage_callback)

--- Disconnect before a restart reloads the config
awesome.connect_signal("exit", function()
	client.disconnect_signal("request::manage", manage_callback)
end)
