---@class modal_menu.MenuItem
---@field title string
---@field icon? string|userdata Icon path or cairo surface
---@field action? string Name of the MenuAction to run when the item is activated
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
    check(args, "action", { "string" }, true)
    return args
end

return MenuItem
