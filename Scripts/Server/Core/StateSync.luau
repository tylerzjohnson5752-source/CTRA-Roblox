--!nonstrict
-- Pushes persistent-profile slices to the owning client. Clients treat these as read-only display state.
local DataService -- lazy: StateSync <-> DataService would otherwise be a require cycle
local NetServer = require(script.Parent.NetServer)

local StateSync = {}

StateSync.SLICES = { "meta", "appearance", "wallet", "inventory", "phone", "needs", "job", "garage" }

local function ds()
	if not DataService then
		DataService = require(script.Parent.Parent.Services.DataService)
	end
	return DataService
end

function StateSync.push(player, slice)
	local data = ds().getData(player)
	if data then
		NetServer.fire("State_Slice", player, slice, data[slice])
	end
end

function StateSync.getAll(player)
	local data = ds().getData(player)
	if not data then
		return nil
	end
	local out = {}
	for _, slice in StateSync.SLICES do
		out[slice] = data[slice]
	end
	return out
end

return StateSync
