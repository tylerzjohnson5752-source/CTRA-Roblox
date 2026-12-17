--!nonstrict
-- Persistence with session locking (one server owns a player's profile at a time).
-- Record shape in the DataStore: { lock = { jobId, t }, data = <profile>, schema = N }
-- NOTE: This is a deliberately small in-house implementation behind a stable API (getData / ProfileLoaded / ProfileReleasing).
-- It can be swapped for ProfileStore later without touching any other service.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Signal = require(Shared.Signal)
local DataTemplate = require(Shared.Config.DataTemplate)
local Core = script.Parent.Parent.Core
local Logger = require(Core.Logger)
local NetServer = require(Core.NetServer)
local StateSync = require(Core.StateSync)
local log = Logger.new("Data")

local STORE_NAME = "CTRA_Profiles_v1"
local LOCK_TIMEOUT = 90 -- seconds; a lock older than this is considered dead
local AUTOSAVE_INTERVAL = 60
local LOAD_ATTEMPTS = 8
local CURRENT_SCHEMA = DataTemplate.schema

local DataService = {}
DataService.ProfileLoaded = Signal.new() -- (player, data)
DataService.ProfileReleasing = Signal.new() -- (player, data) fired before final save

local jobId = (game.JobId ~= "" and game.JobId) or HttpService:GenerateGUID(false)
local store = DataStoreService:GetDataStore(STORE_NAME)
local memoryMode = false
local memoryRecords = {}
local profiles = {} -- [Player] = { data = table, userId = number }

local function deepCopy(t)
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = deepCopy(v)
	end
	return out
end

local function reconcile(data, template)
	for k, v in template do
		if data[k] == nil then
			data[k] = deepCopy(v)
		elseif type(v) == "table" and type(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
end

-- Add migrations here when the schema number is bumped. Each entry upgrades FROM that schema number.
local migrations = {}

local function migrate(data)
	local current = data.schema or 1
	while current < CURRENT_SCHEMA do
		local step = migrations[current]
		if step then
			step(data)
		end
		current += 1
	end
	data.schema = CURRENT_SCHEMA
end

local function keyFor(userId)
	return "Player_" .. userId
end

-- Returns acquired:boolean, data|nil
local function acquire(userId)
	local acquired, loaded = false, nil
	local transform = function(old)
		local now = os.time()
		if old and old.lock and old.lock.jobId ~= jobId and (now - old.lock.t) < LOCK_TIMEOUT then
			acquired = false
			return nil -- another live server holds it: cancel the write
		end
		old = old or {}
		old.lock = { jobId = jobId, t = now }
		acquired = true
		loaded = old.data
		return old
	end

	if memoryMode then
		local rec = memoryRecords[userId]
		local result = transform(rec)
		if result then
			memoryRecords[userId] = result
		end
		return acquired, loaded
	end

	local ok, err = pcall(function()
		store:UpdateAsync(keyFor(userId), transform)
	end)
	if not ok then
		log.warn("acquire failed for", userId, err)
		return false, nil
	end
	return acquired, loaded
end

local function save(entry, releasing)
	local userId = entry.userId
	local lost = false
	local transform = function(old)
		if old and old.lock and old.lock.jobId ~= jobId then
			lost = true
			return nil -- we no longer own this profile; never overwrite the new owner's data
		end
		return {
			lock = (not releasing) and { jobId = jobId, t = os.time() } or nil,
			data = deepCopy(entry.data),
			schema = CURRENT_SCHEMA,
		}
	end

	if memoryMode then
		memoryRecords[userId] = transform(memoryRecords[userId])
		return true
	end

	local ok, err = pcall(function()
		store:UpdateAsync(keyFor(userId), transform)
	end)
	if not ok then
		log.warn("save failed for", userId, err)
		return false
	end
	if lost then
		log.warn("lost session lock for", userId, "- save skipped")
		return false
	end
	return true
end

local function loadPlayer(player)
	local userId = player.UserId
	local locked, data = false, nil
	for attempt = 1, LOAD_ATTEMPTS do
		if not player.Parent then
			break
		end
		local acquired, loaded = acquire(userId)
		if acquired then
			locked, data = true, loaded
			break
		end
		task.wait(attempt <= 3 and 2 or 4)
	end

	if not locked then
		if player.Parent then
			player:Kick("Your data is still saving from another session. Please rejoin in a moment.")
		end
		return
	end

	if data == nil then
		data = deepCopy(DataTemplate) -- brand new player
	end

	if not player.Parent then
		-- Left while loading: write back untouched data and release the lock.
		save({ userId = userId, data = data }, true)
		return
	end

	migrate(data)
	reconcile(data, DataTemplate)
	data.meta.lastLogin = os.time()

	profiles[player] = { data = data, userId = userId }
	log.info("loaded profile for", player.Name)
	DataService.ProfileLoaded:Fire(player, data)
end

local function releasePlayer(player)
	local entry = profiles[player]
	if not entry then
		return
	end
	DataService.ProfileReleasing:Fire(player, entry.data)
	save(entry, true)
	profiles[player] = nil
end

function DataService.getData(player)
	local entry = profiles[player]
	return entry and entry.data or nil
end

-- Yields until the player's profile is loaded (or timeout / player left).
function DataService.waitForData(player, timeout)
	local deadline = os.clock() + (timeout or 30)
	while not profiles[player] and player.Parent and os.clock() < deadline do
		task.wait(0.1)
	end
	return DataService.getData(player)
end

function DataService.isMemoryMode()
	return memoryMode
end

function DataService.Init()
	if RunService:IsStudio() then
		local ok = pcall(function()
			store:GetAsync("__ctra_ping")
		end)
		if not ok then
			memoryMode = true
			log.warn("DataStore unavailable (enable Studio API access). Using IN-MEMORY storage: nothing will persist.")
		end
	end
end

function DataService.Start()
	NetServer.handle("State_RequestAll", { rate = { 3, 0.2 } }, function(player)
		local data = DataService.waitForData(player, 30)
		if not data then
			return NetServer.fail("Your data is not available yet.")
		end
		return NetServer.ok({ state = StateSync.getAll(player) })
	end)

	Players.PlayerAdded:Connect(function(player)
		task.spawn(loadPlayer, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(loadPlayer, player)
	end
	Players.PlayerRemoving:Connect(releasePlayer)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for _, entry in profiles do
				task.spawn(save, entry, false)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player, _ in profiles do
			pending += 1
			task.spawn(function()
				releasePlayer(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
