--!nonstrict
-- Hunger/thirst. PROPOSED numbers. At 0 the player is only notified (damageAtZero = false) so it's never punishing by default.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Core = script.Parent.Parent.Core
local NetServer = require(Core.NetServer)
local StateSync = require(Core.StateSync)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)

local TICK_SECONDS = 30
local DECAY = { hunger = 1.0, thirst = 1.5 } -- per tick; ~50 min / ~33 min from full to empty
local DAMAGE_AT_ZERO = false

local NeedsService = {}

local function clamp(n)
	return math.clamp(math.floor(n * 10 + 0.5) / 10, 0, 100)
end

function NeedsService.restore(player, hunger, thirst)
	local d = DataService.getData(player)
	if not d then
		return
	end
	d.needs.hunger = clamp(d.needs.hunger + (hunger or 0))
	d.needs.thirst = clamp(d.needs.thirst + (thirst or 0))
	StateSync.push(player, "needs")
end

function NeedsService.Start()
	InventoryService.registerUseHandler("consumable", function(player, def)
		local e = def.effect or {}
		NeedsService.restore(player, e.hunger, e.thirst)
		return true
	end)

	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			for _, player in Players:GetPlayers() do
				local d = DataService.getData(player)
				if d and d.meta.characterCreated then
					local before = d.needs.hunger > 0 and d.needs.thirst > 0
					d.needs.hunger = clamp(d.needs.hunger - DECAY.hunger)
					d.needs.thirst = clamp(d.needs.thirst - DECAY.thirst)
					StateSync.push(player, "needs")
					if before and (d.needs.hunger <= 0 or d.needs.thirst <= 0) then
						NetServer.notify(player, "Needs", "You're running on empty. Grab something to eat or drink.")
					end
					if DAMAGE_AT_ZERO and (d.needs.hunger <= 0 or d.needs.thirst <= 0) then
						local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
						if hum and hum.Health > 0 then
							hum:TakeDamage(2)
						end
					end
				end
			end
		end
	end)
end

return NeedsService
