--!nonstrict
-- Character creation (validated + text-filtered), spawning with the saved look, and respawn.
-- Players.CharacterAutoLoads is disabled in Bootstrap: nobody spawns until they have a character.
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CTRA")
local C = require(Shared.Config.Customization)
local AppearanceUtil = require(Shared.AppearanceUtil)
local Constants = require(Shared.Constants)
local Validate = require(Shared.Util.Validate)
local Signal = require(Shared.Signal)
local Core = script.Parent.Parent.Core
local NetServer = require(Core.NetServer)
local StateSync = require(Core.StateSync)
local Logger = require(Core.Logger)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local log = Logger.new("Character")

local CharacterService = {}
CharacterService.CharacterCreated = Signal.new() -- (player, data)
CharacterService.CharacterSpawned = Signal.new() -- (player, character)

local creating = {}
local spawning = {}

local function normalizeName(s)
	if type(s) ~= "string" then
		return nil
	end
	s = Validate.trim(s)
	if #s < C.name.minLen or #s > C.name.maxLen then
		return nil
	end
	if not s:match("^[A-Za-z][A-Za-z%-' ]*$") or s:find("  ", 1, true) then
		return nil
	end
	return s
end

local function indexIn(list, value)
	return table.find(list, value)
end

-- Whitelists every field; unknown keys are dropped.
local function cleanAppearance(input)
	if type(input) ~= "table" then
		return nil, "Invalid form."
	end
	local first, last = normalizeName(input.firstName), normalizeName(input.lastName)
	if not first or not last then
		return nil, "Names must be 2-20 letters (spaces, hyphens, apostrophes allowed)."
	end
	if not Validate.int(input.age, C.age.min, C.age.max) then
		return nil, ("Age must be %d-%d."):format(C.age.min, C.age.max)
	end
	if not indexIn(C.genders, input.gender) then
		return nil, "Pick a gender option."
	end
	if not indexIn(C.ethnicities, input.ethnicity) then
		return nil, "Pick an ethnicity option."
	end
	local function pick(key, list)
		return Validate.int(input[key], 1, #list)
	end
	if
		not (
			pick("skinTone", C.skinTones)
			and pick("hairStyle", C.hairStyles)
			and pick("hairColor", C.hairColors)
			and pick("face", C.faces)
			and pick("shirt", C.shirts)
			and pick("pants", C.pants)
		)
	then
		return nil, "Invalid appearance option."
	end
	if
		not Validate.num(input.height, C.build.height.min, C.build.height.max)
		or not Validate.num(input.width, C.build.width.min, C.build.width.max)
	then
		return nil, "Invalid build."
	end
	return {
		firstName = first,
		lastName = last,
		age = input.age,
		gender = input.gender,
		ethnicity = input.ethnicity,
		skinTone = input.skinTone,
		hairStyle = input.hairStyle,
		hairColor = input.hairColor,
		face = input.face,
		shirt = input.shirt,
		pants = input.pants,
		height = input.height,
		width = input.width,
	}
end

local function nameAllowed(player, text)
	local ok, result = pcall(function()
		local r = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
		return r:GetNonChatStringForBroadcastAsync()
	end)
	return ok and result == text
end

function CharacterService.spawn(player)
	if spawning[player] then
		return
	end
	local data = DataService.getData(player)
	if not data or not data.meta.characterCreated then
		return
	end
	spawning[player] = true
	local ok, err = pcall(function()
		local a = data.appearance
		local desc = AppearanceUtil.buildDescription(a)
		player:LoadCharacterWithHumanoidDescription(desc)
		desc:Destroy()
		local char = player.Character or player.CharacterAdded:Wait()
		local humanoid = char:WaitForChild("Humanoid", 10)
		local root = char:WaitForChild("HumanoidRootPart", 10)
		if not humanoid or not root then
			return
		end

		char:SetAttribute("CharacterName", a.firstName .. " " .. a.lastName)
		humanoid.DisplayName = a.firstName .. " " .. a.lastName
		if not Constants.SHOW_NAMETAGS then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		AppearanceUtil.applyHairColor(char, a)

		local spawns = CollectionService:GetTagged(Constants.TAGS.Spawn)
		if #spawns > 0 then
			local s = spawns[math.random(#spawns)]
			if s:IsA("BasePart") then
				char:PivotTo(s.CFrame * CFrame.new(0, 4, 0))
			end
		end

		humanoid.Died:Connect(function()
			task.delay(Constants.RESPAWN_TIME, function()
				if player.Parent then
					CharacterService.spawn(player)
				end
			end)
		end)
		CharacterService.CharacterSpawned:Fire(player, char)
	end)
	spawning[player] = nil
	if not ok then
		log.warn("spawn failed for", player.Name, err)
	end
end

local function submit(player, form)
	local data = DataService.getData(player)
	if not data then
		return NetServer.fail("Still loading. Try again in a moment.")
	end
	if data.meta.characterCreated then
		return NetServer.fail("You already have a character.")
	end
	local clean, err = cleanAppearance(form)
	if not clean then
		return NetServer.fail(err)
	end
	for _, name in { clean.firstName, clean.lastName } do
		if not nameAllowed(player, name) then
			return NetServer.fail("That name isn't allowed. Please choose another.")
		end
	end
	-- state may have changed while the filter yielded
	if data.meta.characterCreated or not player.Parent then
		return NetServer.fail("Try again.")
	end

	data.appearance = clean
	data.meta.characterCreated = true
	data.meta.createdAt = os.time()

	InventoryService.add(player, "phone", 1)
	InventoryService.add(player, "state_id", 1, {
		firstName = clean.firstName,
		lastName = clean.lastName,
		age = clean.age,
		issued = os.time(),
	})

	StateSync.push(player, "meta")
	StateSync.push(player, "appearance")
	CharacterService.CharacterCreated:Fire(player, data)
	task.spawn(CharacterService.spawn, player)
	return NetServer.ok()
end

function CharacterService.Start()
	NetServer.handle("Character_Submit", {
		rate = { 3, 0.1 },
		validate = function(form)
			return type(form) == "table", "Invalid form."
		end,
	}, function(player, form)
		if creating[player] then
			return NetServer.fail("Please wait.")
		end
		creating[player] = true
		local ok, res = pcall(submit, player, form)
		creating[player] = nil
		if not ok then
			error(res)
		end
		return res
	end)

	DataService.ProfileLoaded:Connect(function(player, data)
		if data.meta.characterCreated then
			CharacterService.spawn(player)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		creating[player] = nil
		spawning[player] = nil
	end)
end

return CharacterService
