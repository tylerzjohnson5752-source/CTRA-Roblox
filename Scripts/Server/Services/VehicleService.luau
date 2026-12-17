--!nonstrict
-- Vehicle OWNERSHIP + spawning plumbing (Phase 1). Driving physics/chassis tuning is the next milestone (needs Studio playtesting).
-- Models come from ServerStorage.Vehicles.<modelName> (Gemini; see Contracts/VehicleModelSpec.md).
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CTRA")
local VehicleConfig = require(Shared.Config.Vehicles)
local Constants = require(Shared.Constants)
local Validate = require(Shared.Util.Validate)
local Core = script.Parent.Parent.Core
local NetServer = require(Core.NetServer)
local StateSync = require(Core.StateSync)
local Proximity = require(Core.Proximity)
local Interactables = require(Core.Interactables)
local DispatchBridge = require(script.Parent.Parent.Bridges.DispatchBridge)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local VehicleService = {}
local spawned = {} -- [userId] = Model
local lastSpawn = {}

local LETTERS = "ABCDEFGHJKLMNPRSTUVWXYZ" -- no I/O/Q to avoid look-alikes

local function generatePlate()
	local p = ""
	for _ = 1, 3 do
		local i = math.random(#LETTERS)
		p ..= LETTERS:sub(i, i)
	end
	return p .. ("%04d"):format(math.random(0, 9999)) -- 3 letters + 4 digits
end

local function plateTaken(plate)
	for _, p in Players:GetPlayers() do
		local d = DataService.getData(p)
		if d then
			for _, v in d.garage do
				if v.plate == plate then
					return true
				end
			end
		end
	end
	return false
end

local function uniquePlate()
	for _ = 1, 20 do
		local p = generatePlate()
		if not plateTaken(p) then
			return p
		end
	end
	return generatePlate()
end

local function despawn(userId)
	local m = spawned[userId]
	if m then
		spawned[userId] = nil
		if m.Parent then
			m:Destroy()
		end
	end
end

-- Locked vehicles only admit their owner.
local function guardSeats(vehicle, ownerUserId)
	for _, seat in vehicle:GetDescendants() do
		if seat:IsA("Seat") or seat:IsA("VehicleSeat") then
			seat:GetPropertyChangedSignal("Occupant"):Connect(function()
				local hum = seat.Occupant
				if not hum then
					return
				end
				local p = Players:GetPlayerFromCharacter(hum.Parent)
				if vehicle:GetAttribute("Locked") and (not p or p.UserId ~= ownerUserId) then
					task.defer(function()
						hum.Sit = false
						hum:ChangeState(Enum.HumanoidStateType.Jumping)
					end)
					if p then
						NetServer.notify(p, "Vehicle", "This vehicle is locked.")
					end
				end
			end)
		end
	end
end

function VehicleService.getActiveVehicles()
	local list = {}
	for userId, m in spawned do
		if m.Parent then
			table.insert(list, {
				ownerUserId = userId,
				plate = m:GetAttribute("Plate"),
				make = m:GetAttribute("Make"),
				model = m:GetAttribute("Model"),
				position = m:GetPivot().Position,
			})
		end
	end
	return list
end

function VehicleService.Start()
	Interactables.register(Constants.TAGS.Dealership, { kind = "dealership", actionText = "Browse", objectText = "Dealership" })

	NetServer.handle("Vehicle_Buy", {
		rate = { 3, 0.2 },
		validate = function(vehicleId, method)
			if method ~= "cash" and method ~= "bank" then
				return false, "Invalid payment method."
			end
			return Validate.str(vehicleId, 1, 40), "Invalid vehicle."
		end,
	}, function(player, vehicleId, method)
		local data = DataService.getData(player)
		local def = VehicleConfig.byId[vehicleId]
		if not data or not def then
			return NetServer.fail("Unknown vehicle.")
		end
		if not Proximity.isNear(player, Constants.TAGS.Dealership, Constants.SERVICE_DISTANCE) then
			return NetServer.fail("Visit a dealership.")
		end
		if #data.garage >= VehicleConfig.garageLimit then
			return NetServer.fail("Your garage is full.")
		end
		local ok, err = EconomyService.charge(player, def.price, method, ("Vehicle: %s %s"):format(def.make, def.model))
		if not ok then
			return NetServer.fail(err)
		end
		table.insert(data.garage, { id = def.id, plate = uniquePlate(), purchasedAt = os.time() })
		StateSync.push(player, "garage")
		return NetServer.ok()
	end)

	NetServer.handle("Vehicle_Spawn", {
		rate = { 2, 0.1 },
		validate = function(index)
			return Validate.int(index, 1, VehicleConfig.garageLimit), "Invalid vehicle."
		end,
	}, function(player, index)
		local data = DataService.getData(player)
		local entry = data and data.garage[index]
		local def = entry and VehicleConfig.byId[entry.id]
		if not def then
			return NetServer.fail("Vehicle not found.")
		end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or hum.Health <= 0 then
			return NetServer.fail("You can't do that right now.")
		end
		if hum.SeatPart then
			return NetServer.fail("Exit your vehicle first.")
		end
		local now = os.clock()
		if lastSpawn[player] and now - lastSpawn[player] < 8 then
			return NetServer.fail("Please wait a few seconds.")
		end
		local folder = ServerStorage:FindFirstChild("Vehicles")
		local template = folder and folder:FindFirstChild(def.modelName)
		if not template then
			return NetServer.fail(("%s %s isn't available yet (model not installed)."):format(def.make, def.model))
		end
		lastSpawn[player] = now
		despawn(player.UserId)

		local car = template:Clone()
		car:SetAttribute("OwnerUserId", player.UserId)
		car:SetAttribute("Plate", entry.plate)
		car:SetAttribute("VehicleId", def.id)
		car:SetAttribute("Make", def.make)
		car:SetAttribute("Model", def.model)
		car:SetAttribute("Locked", false)

		local origin = (root.CFrame * CFrame.new(0, 0, -14)).Position
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(origin + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
		local ground = hit and hit.Position or origin
		car.Parent = workspace
		local _, size = car:GetBoundingBox()
		car:PivotTo(CFrame.new(ground + Vector3.new(0, size.Y / 2 + 1, 0)) * CFrame.Angles(0, math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z), 0))
		guardSeats(car, player.UserId)
		spawned[player.UserId] = car

		DispatchBridge.emit("vehicle_spawned", {
			ownerUserId = player.UserId,
			plate = entry.plate,
			make = def.make,
			model = def.model,
		})
		return NetServer.ok()
	end)

	NetServer.handle("Vehicle_Despawn", { rate = { 3, 0.5 } }, function(player)
		despawn(player.UserId)
		return NetServer.ok()
	end)

	NetServer.handle("Vehicle_ToggleLock", { rate = { 4, 1 } }, function(player)
		local car = spawned[player.UserId]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not car or not car.Parent then
			return NetServer.fail("You don't have a vehicle out.")
		end
		if not root or (car:GetPivot().Position - root.Position).Magnitude > 40 then
			return NetServer.fail("You're too far from your vehicle.")
		end
		local locked = not car:GetAttribute("Locked")
		car:SetAttribute("Locked", locked)
		return NetServer.ok({ locked = locked })
	end)

	Players.PlayerRemoving:Connect(function(player)
		despawn(player.UserId)
		lastSpawn[player] = nil
	end)
end

return VehicleService
