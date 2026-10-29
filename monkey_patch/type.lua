--- Extended `type`
--- Usage:
---   local t = require("monkey_patch.type")
---   t(value)       -- regular type
---   t.class(value) -- the metatable's `__dtype` if present, otherwise regular type
---   t.patch()      -- replace the global `type` with this module

local m = {}

--- The original type, captured before any patching
m.original = type

---Get the class name of a value.
---Returns the `__class` field of the value's metatable if present, otherwise the regular type.
---@param value any
---@return string
function m.class(value)
	local mt = getmetatable(value)
	if m.original(mt) == "table" and mt.__class then
		return mt.__class
	end
	return m.original(value)
end

---Replace the global `type` with this module.
function m.patch()
	_G.type = m
end

return setmetatable(m, {
	__call = function(_, ...)
		return m.original(...)
	end,
})
