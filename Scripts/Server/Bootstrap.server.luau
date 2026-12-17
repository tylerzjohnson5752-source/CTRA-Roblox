--!nonstrict
-- Server entry point. Order matters only where a service uses another in Start(); requires are cached.
local Players = game:GetService("Players")
Players.CharacterAutoLoads = false -- CharacterService spawns players once they have a character

local Core = script.Parent.Core
local Services = script.Parent.Services
local Logger = require(Core.Logger)
local NetServer = require(Core.NetServer)
local log = Logger.new("Boot")

NetServer.init()

local ORDER = {
	"DataService",
	"EconomyService",
	"InventoryService",
	"NeedsService",
	"CharacterService",
	"PhoneService",
	"ShopService",
	"JobService",
	"VehicleService",
}

local loaded = {}
for _, name in ORDER do
	loaded[name] = require(Services:WaitForChild(name))
end
for _, name in ORDER do
	local svc = loaded[name]
	if svc.Init then
		local ok, err = pcall(svc.Init)
		if not ok then
			log.warn("Init failed:", name, err)
		end
	end
end
for _, name in ORDER do
	local svc = loaded[name]
	if svc.Start then
		local ok, err = pcall(svc.Start)
		if not ok then
			log.warn("Start failed:", name, err)
		end
	end
end
log.info("CTRA server ready")
