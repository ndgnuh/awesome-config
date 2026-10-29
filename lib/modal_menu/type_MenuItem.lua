---@class modal_menu.MenuItem
---@field title string
---@field icon? string|userdata Icon path or cairo surface
---@field action? fun(item: modal_menu.MenuItem) Callback when the item is activated
---@field dismiss_on_action? boolean Close the menu after the action runs
---@field hotkey? string Key that triggers the item
local MenuItem = {}

local function check(args, key, expected, optional)
    local value = args[key]
    if value == nil and optional then
        return
    end
    local actual = type(value)
    for _, t in ipairs(expected) do
        if actual == t then
            return
        end
    end
    error(("MenuItem.%s: expected %s, got %s"):format(key, table.concat(expected, "|"), actual), 3)
end

---Validate a table and return it as a MenuItem
---@param args table
---@return modal_menu.MenuItem
function MenuItem.validate(args)
    assert(type(args) == "table", "MenuItem: expected table, got " .. type(args))
    check(args, "title", { "string" })
    check(args, "icon", { "string", "userdata" }, true)
    check(args, "action", { "function" }, true)
    check(args, "dismiss_on_action", { "boolean" }, true)
    check(args, "hotkey", { "string" }, true)
    return args
end

return MenuItem
