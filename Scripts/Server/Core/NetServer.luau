--!nonstrict
-- Server side of the remote layer. Every request passes: rate limit -> argument validation -> pcall'd handler.
-- Handlers return { ok = bool, err = string?, ... }. Clients send INTENTS only; the server decides outcomes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CTRA")
local NetDefs = require(Shared.NetDefs)
local RateLimiter = require(script.Parent.RateLimiter)
local Logger = require(script.Parent.Logger)
local log = Logger.new("Net")

local NetServer = {}
local folder

function NetServer.init()
	folder = Instance.new("Folder")
	folder.Name = "CTRANet"
	for _, name in NetDefs.Functions do
		local rf = Instance.new("RemoteFunction")
		rf.Name = name
		rf.Parent = folder
	end
	for _, name in NetDefs.Events do
		local re = Instance.new("RemoteEvent")
		re.Name = name
		re.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

function NetServer.fail(message)
	return { ok = false, err = message }
end

function NetServer.ok(extra)
	extra = extra or {}
	extra.ok = true
	return extra
end

-- opts.rate = { capacity, refillPerSecond }; opts.validate = function(...) -> boolean, string?
function NetServer.handle(name, opts, handler)
	local rf = folder:FindFirstChild(name)
	assert(rf and rf:IsA("RemoteFunction"), "Unknown remote function: " .. tostring(name))
	local rate = opts.rate or { 10, 5 }
	rf.OnServerInvoke = function(player, ...)
		if not RateLimiter.take(player, name, rate[1], rate[2]) then
			return NetServer.fail("Slow down.")
		end
		if opts.validate then
			local valid, err = opts.validate(...)
			if not valid then
				return NetServer.fail(err or "Invalid request.")
			end
		end
		local success, result = pcall(handler, player, ...)
		if not success then
			log.warn(name, "handler error:", result)
			return NetServer.fail("Something went wrong.")
		end
		return result or NetServer.ok()
	end
end

function NetServer.fire(name, player, ...)
	local re = folder:FindFirstChild(name)
	if re and re:IsA("RemoteEvent") and player.Parent then
		re:FireClient(player, ...)
	end
end

function NetServer.notify(player, title, text)
	NetServer.fire("Notify", player, title, text)
end

return NetServer
