---@class modal_menu.MenuAction
---@field name string
---@field callback function
---@field dismiss_after? boolean Close the menu after the callback runs
---@overload fun(...): any
local MenuAction = {}

local mt = {
    __call = function(self, ...)
        return self.callback(...)
    end,
}

---Validate a table and return it as a MenuAction
---@param args table
---@return modal_menu.MenuAction
function MenuAction.validate(args)
    assert(type(args) == "table", "MenuAction: expected table, got " .. type(args))
    assert(type(args.name) == "string", "MenuAction.name: expected string, got " .. type(args.name))
    assert(type(args.callback) == "function", "MenuAction.callback: expected function, got " .. type(args.callback))
    assert(
        args.dismiss_after == nil or type(args.dismiss_after) == "boolean",
        "MenuAction.dismiss_after: expected boolean, got " .. type(args.dismiss_after)
    )
    return setmetatable(args, mt)
end

return MenuAction
