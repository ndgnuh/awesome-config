--- UPower display device as a signal emitter.
---
--- Usage:
---   local upower = require("lib.upower")
---   upower:connect_signal("upower:low-battery", function(_, is_low) ... end)
---   upower:init()
---
--- Signals:
---   upower:changed (device)        any property of the display device changed
---   upower:percentage (percentage) emitted when the percentage changes
---   upower:state (state)           emitted when the UPowerGlib.DeviceState changes
---   upower:low-battery (is_low)    emitted when crossing LOW_THRESHOLD
---                                  (only counts while not charging)
local gears = require("gears")
local lgi = require("lgi")

---@class UPowerSignal: gears.object
---@field device? any UPowerGlib.Device
---@field low? boolean
---@field percentage? number
---@field state? integer UPowerGlib.DeviceState
local m = gears.object()

m.LOW_THRESHOLD = 20

local function is_charging(state)
	local DeviceState = lgi.UPowerGlib.DeviceState
	return state == DeviceState.CHARGING
		or state == DeviceState.PENDING_CHARGE
		or state == DeviceState.FULLY_CHARGED
end

---@return boolean
function m:is_low()
	return self.low == true
end

function m:init()
	if self.device then
		return
	end
	local ok, upower = pcall(lgi.require, "UPowerGlib")
	if not ok then
		return
	end

	local device = upower.Client():get_display_device()
	self.device = device
	self.low = false

	local function update()
		self:emit_signal("upower:changed", device)
		if device.percentage ~= self.percentage then
			self.percentage = device.percentage
			self:emit_signal("upower:percentage", self.percentage)
		end
		if device.state ~= self.state then
			self.state = device.state
			self:emit_signal("upower:state", self.state)
		end
		local low = device.percentage < self.LOW_THRESHOLD and not is_charging(device.state)
		if low ~= self.low then
			self.low = low
			self:emit_signal("upower:low-battery", low)
		end
	end

	device.on_notify = update
	update()
end

return m
