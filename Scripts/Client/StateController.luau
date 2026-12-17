--!nonstrict
-- Read-only mirror of the server's profile slices. UI reads from here; it never writes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("CTRA").Signal)
local NetClient = require(script.Parent.NetClient)

local StateController = { state = {} }
local signals = {}

local function signalFor(slice)
	if not signals[slice] then
		signals[slice] = Signal.new()
	end
	return signals[slice]
end

local function set(slice, value)
	StateController.state[slice] = value
	signalFor(slice):Fire(value)
end

function StateController.get(slice)
	return StateController.state[slice]
end

function StateController.onChanged(slice, fn)
	return signalFor(slice):Connect(fn)
end

-- Yields until the server has loaded our profile. Returns success.
function StateController.init()
	NetClient.on("State_Slice", set)
	local res = NetClient.invoke("State_RequestAll")
	if res.ok then
		for slice, value in res.state do
			set(slice, value)
		end
	end
	return res.ok
end

return StateController
