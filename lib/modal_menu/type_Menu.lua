local awful = require("awful")
local MenuItem = require("lib.modal_menu.type_MenuItem")

---@class modal_menu.Menu
---@field items modal_menu.MenuItem[]
---@field placement? fun(d: any, args?: table): table awful.placement function, default awful.placement.centered
---@field wibox? table Arguments passed to wibox { }
local Menu = {}

---Validate a table and return it as a Menu
---@param args table
---@return modal_menu.Menu
function Menu.validate(args)
	assert(type(args) == "table", "Menu: expected table, got " .. type(args))
	assert(type(args.items) == "table", "Menu.items: expected table, got " .. type(args.items))
	for i, item in ipairs(args.items) do
		args.items[i] = MenuItem.validate(item)
	end
	if args.placement == nil then
		args.placement = awful.placement.centered
	end
	assert(type(args.placement) == "function", "Menu.placement: expected function, got " .. type(args.placement))
	assert(args.wibox == nil or type(args.wibox) == "table", "Menu.wibox: expected table, got " .. type(args.wibox))
	return args
end

return Menu
