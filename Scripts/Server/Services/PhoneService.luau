--!nonstrict
-- Phone: number assignment (globally unique), contacts, filtered SMS between players on the same server, 911 -> DispatchBridge.
-- Phase 1 limits: messages deliver only to players on the SAME server. Cross-server (MessagingService) is a later phase.
local DataStoreService = game:GetService("DataStoreService")
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Config = require(Shared.Config.Phone)
local Validate = require(Shared.Util.Validate)
local Core = script.Parent.Parent.Core
local NetServer = require(Core.NetServer)
local StateSync = require(Core.StateSync)
local PhoneDirectory = require(Core.PhoneDirectory)
local Logger = require(Core.Logger)
local DispatchBridge = require(script.Parent.Parent.Bridges.DispatchBridge)
local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local CharacterService = require(script.Parent.CharacterService)
local log = Logger.new("Phone")

local PhoneService = {}
local numbersStore = DataStoreService:GetDataStore("CTRA_PhoneNumbers_v1")
local memoryClaims = {}
local lastEmergency = {}

local function randomNumber()
	local area = Config.areaCodes[math.random(#Config.areaCodes)]
	return ("%s-555-%04d"):format(area, math.random(0, 9999))
end

local function tryClaim(number, userId)
	if DataService.isMemoryMode() then
		if memoryClaims[number] == nil or memoryClaims[number] == userId then
			memoryClaims[number] = userId
			return true
		end
		return false
	end
	local claimed = false
	local ok = pcall(function()
		numbersStore:UpdateAsync(number, function(old)
			if old == nil or old == userId then
				claimed = true
				return userId
			end
			claimed = false
			return nil
		end)
	end)
	return ok and claimed
end

local function ensureNumber(player, data)
	local phone = data.phone
	if phone.number == "" then
		for _ = 1, 20 do
			local candidate = randomNumber()
			if tryClaim(candidate, player.UserId) then
				phone.number = candidate
				break
			end
		end
		if phone.number == "" then
			log.warn("could not claim a phone number for", player.Name)
			return
		end
		StateSync.push(player, "phone")
	end
	PhoneDirectory.set(phone.number, player)
end

local function characterName(data)
	local a = data.appearance
	return a and a.firstName and (a.firstName .. " " .. a.lastName) or "Unknown"
end

local function getThread(phone, number)
	local t = phone.threads[number]
	if not t then
		local count = 0
		for _ in phone.threads do
			count += 1
		end
		if count >= Config.maxThreads then
			-- drop the thread with the oldest last message
			local oldestKey, oldestT = nil, math.huge
			for k, th in phone.threads do
				local last = th.messages[#th.messages]
				local lt = last and last.t or 0
				if lt < oldestT then
					oldestKey, oldestT = k, lt
				end
			end
			if oldestKey then
				phone.threads[oldestKey] = nil
			end
		end
		t = { messages = {}, unread = 0 }
		phone.threads[number] = t
	end
	return t
end

local function pushMessage(thread, from, text)
	table.insert(thread.messages, { from = from, text = text, t = os.time() })
	while #thread.messages > Config.maxMessagesPerThread do
		table.remove(thread.messages, 1)
	end
end

local function hasPhone(player)
	return InventoryService.has(player, "phone", 1)
end

function PhoneService.Start()
	CharacterService.CharacterCreated:Connect(function(player, data)
		ensureNumber(player, data)
	end)
	DataService.ProfileLoaded:Connect(function(player, data)
		if data.meta.characterCreated then
			ensureNumber(player, data)
		end
	end)

	NetServer.handle("Phone_AddContact", {
		rate = { 6, 1 },
		validate = function(name, number)
			if not (Validate.str(name, 1, 24) and Validate.noControlChars(name)) then
				return false, "Enter a name (1-24 characters)."
			end
			return Validate.phoneNumber(number), "Enter a number like 404-555-0123."
		end,
	}, function(player, name, number)
		local data = DataService.getData(player)
		if not data then
			return NetServer.fail("Not ready.")
		end
		name = Validate.trim(name)
		if name == "" then
			return NetServer.fail("Enter a name.")
		end
		for _, c in data.phone.contacts do
			if c.number == number then
				c.name = name
				StateSync.push(player, "phone")
				return NetServer.ok()
			end
		end
		if #data.phone.contacts >= Config.maxContacts then
			return NetServer.fail("Contact list is full.")
		end
		table.insert(data.phone.contacts, { name = name, number = number })
		StateSync.push(player, "phone")
		return NetServer.ok()
	end)

	NetServer.handle("Phone_RemoveContact", {
		rate = { 6, 1 },
		validate = function(number)
			return Validate.phoneNumber(number), "Invalid number."
		end,
	}, function(player, number)
		local data = DataService.getData(player)
		if not data then
			return NetServer.fail("Not ready.")
		end
		for i, c in data.phone.contacts do
			if c.number == number then
				table.remove(data.phone.contacts, i)
				break
			end
		end
		StateSync.push(player, "phone")
		return NetServer.ok()
	end)

	NetServer.handle("Phone_MarkRead", {
		rate = { 10, 3 },
		validate = function(number)
			return Validate.phoneNumber(number), "Invalid number."
		end,
	}, function(player, number)
		local data = DataService.getData(player)
		local t = data and data.phone.threads[number]
		if t and t.unread > 0 then
			t.unread = 0
			StateSync.push(player, "phone")
		end
		return NetServer.ok()
	end)

	NetServer.handle("Phone_SendMessage", {
		rate = { 5, 0.5 },
		validate = function(number, text)
			if not Validate.phoneNumber(number) then
				return false, "Invalid number."
			end
			return Validate.str(text, 1, Config.maxMessageLength) and Validate.noControlChars(text), "Message is empty or too long."
		end,
	}, function(player, number, text)
		local data = DataService.getData(player)
		if not data or data.phone.number == "" or not hasPhone(player) then
			return NetServer.fail("You don't have a working phone.")
		end
		text = Validate.trim(text)
		if text == "" then
			return NetServer.fail("Message is empty.")
		end
		if number == data.phone.number then
			return NetServer.fail("You can't message yourself.")
		end
		local target = PhoneDirectory.lookup(number)
		local tdata = target and DataService.getData(target)
		if not target or not tdata or not hasPhone(target) then
			return NetServer.fail("That number is unavailable.")
		end

		local ok, forRecipient = pcall(function()
			local r = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PrivateChat)
			return r:GetChatForUserAsync(target.UserId)
		end)
		if not ok then
			return NetServer.fail("Message couldn't be sent. Try again.")
		end

		-- re-check after the yield
		if not player.Parent or not target.Parent or not DataService.getData(player) or not DataService.getData(target) then
			return NetServer.fail("That number is unavailable.")
		end

		local mine = getThread(data.phone, number)
		pushMessage(mine, "me", text)
		local theirs = getThread(tdata.phone, data.phone.number)
		pushMessage(theirs, "them", forRecipient)
		theirs.unread += 1

		StateSync.push(player, "phone")
		StateSync.push(target, "phone")
		NetServer.fire("Phone_Incoming", target, data.phone.number, forRecipient)
		return NetServer.ok()
	end)

	NetServer.handle("Phone_Call911", {
		rate = { 3, 0.2 },
		validate = function(text)
			return Validate.str(text, 0, 200) and Validate.noControlChars(text), "Description is too long."
		end,
	}, function(player, text)
		local data = DataService.getData(player)
		if not data or not hasPhone(player) then
			return NetServer.fail("You don't have a working phone.")
		end
		local now = os.clock()
		if lastEmergency[player] and now - lastEmergency[player] < Config.emergencyCooldownSec then
			return NetServer.fail("Please wait before calling again.")
		end
		lastEmergency[player] = now

		local safeText = ""
		if text ~= "" then
			local ok, res = pcall(function()
				local r = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
				return r:GetNonChatStringForBroadcastAsync()
			end)
			safeText = ok and res or "[unavailable]"
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local p = root and root.Position
		DispatchBridge.emit("call_911", {
			userId = player.UserId,
			characterName = characterName(data),
			phoneNumber = data.phone.number,
			description = safeText, -- already broadcast-filtered
			position = p and { x = p.X, y = p.Y, z = p.Z } or nil,
		})
		return NetServer.ok()
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(player)
		lastEmergency[player] = nil
	end)
end

return PhoneService
