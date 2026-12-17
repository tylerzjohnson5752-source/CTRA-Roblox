--!nonstrict
-- PROPOSED civilian jobs as paycheck scaffolds. Pay is deposited to the bank on an interval while clocked in.
-- Real job gameplay (shifts, tasks, deliveries) replaces the passive paycheck later; keep pay low until then (AFK farming risk).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local JobsConfig = require(Shared.Config.Jobs)
local EconomyConfig = require(Shared.Config.Economy)
local Constants = require(Shared.Constants)
local Validate = require(Shared.Util.Validate)
local Format = require(Shared.Util.Format)
local Core = script.Parent.Parent.Core
local NetServer = require(Core.NetServer)
local StateSync = require(Core.StateSync)
local Proximity = require(Core.Proximity)
local Interactables = require(Core.Interactables)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)

local JobService = {}

function JobService.Start()
	Interactables.register(Constants.TAGS.JobCenter, { kind = "job", actionText = "Browse", objectText = "Job Center" })

	NetServer.handle("Job_Select", {
		rate = { 4, 0.5 },
		validate = function(jobId)
			return Validate.str(jobId, 1, 40), "Invalid job."
		end,
	}, function(player, jobId)
		local data = DataService.getData(player)
		if not data or not data.meta.characterCreated then
			return NetServer.fail("Create a character first.")
		end
		if not JobsConfig.jobs[jobId] then
			return NetServer.fail("Unknown job.")
		end
		if not Proximity.isNear(player, Constants.TAGS.JobCenter, Constants.SERVICE_DISTANCE) then
			return NetServer.fail("Visit a Job Center.")
		end
		data.job.current = jobId
		data.job.lastPaid = os.time()
		StateSync.push(player, "job")
		return NetServer.ok()
	end)

	NetServer.handle("Job_Quit", { rate = { 4, 0.5 } }, function(player)
		local data = DataService.getData(player)
		if data then
			data.job.current = ""
			StateSync.push(player, "job")
		end
		return NetServer.ok()
	end)

	task.spawn(function()
		while true do
			task.wait(15)
			local now = os.time()
			for _, player in Players:GetPlayers() do
				local data = DataService.getData(player)
				local job = data and JobsConfig.jobs[data.job.current]
				if job and now - data.job.lastPaid >= EconomyConfig.paycheckIntervalSec then
					data.job.lastPaid = now
					if EconomyService.addBank(player, job.payPerPaycheck, "Paycheck: " .. job.name) then
						NetServer.notify(player, "Paycheck", Format.money(job.payPerPaycheck) .. " deposited from " .. job.name .. ".")
					end
				end
			end
		end
	end)
end

return JobService
