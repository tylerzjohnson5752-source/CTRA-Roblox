--!nonstrict
-- All money movement goes through here. Whole dollars only. Server-authoritative; every change is ledgered.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Config = require(Shared.Config.Economy)
local Constants = require(Shared.Constants)
local Validate = require(Shared.Util.Validate)
local Format = require(Shared.Util.Format)
local Core = script.Parent.Parent.Core
local NetServer = require(Core.NetServer)
local StateSync = require(Core.StateSync)
local Proximity = require(Core.Proximity)
local PhoneDirectory = require(Core.PhoneDirectory)
local DataService = require(script.Parent.DataService)

local EconomyService = {}

local function wallet(player)
	local d = DataService.getData(player)
	return d and d.wallet
end

local function validAmount(amount)
	return Validate.int(amount, 1, Config.maxTransaction)
end

local function record(w, kind, amount, note)
	table.insert(w.ledger, 1, { t = os.time(), kind = kind, amount = amount, note = note or "", cash = w.cash, bank = w.bank })
	while #w.ledger > Config.ledgerMax do
		table.remove(w.ledger)
	end
end

function EconomyService.getBalance(player)
	local w = wallet(player)
	return w and w.cash or 0, w and w.bank or 0
end

function EconomyService.addCash(player, amount, note)
	local w = wallet(player)
	if not w or not validAmount(amount) or w.cash + amount > Config.maxCash then
		return false
	end
	w.cash += amount
	record(w, "cash_in", amount, note)
	StateSync.push(player, "wallet")
	return true
end

function EconomyService.removeCash(player, amount, note)
	local w = wallet(player)
	if not w or not validAmount(amount) or w.cash < amount then
		return false
	end
	w.cash -= amount
	record(w, "cash_out", -amount, note)
	StateSync.push(player, "wallet")
	return true
end

function EconomyService.addBank(player, amount, note)
	local w = wallet(player)
	if not w or not validAmount(amount) or w.bank + amount > Config.maxBank then
		return false
	end
	w.bank += amount
	record(w, "bank_in", amount, note)
	StateSync.push(player, "wallet")
	return true
end

function EconomyService.removeBank(player, amount, note)
	local w = wallet(player)
	if not w or not validAmount(amount) or w.bank < amount then
		return false
	end
	w.bank -= amount
	record(w, "bank_out", -amount, note)
	StateSync.push(player, "wallet")
	return true
end

-- method: "cash" | "bank". Returns ok, errMessage
function EconomyService.charge(player, amount, method, note)
	if not validAmount(amount) then
		return false, "Invalid amount."
	end
	if method == "cash" then
		if EconomyService.removeCash(player, amount, note) then
			return true
		end
		return false, "Not enough cash."
	elseif method == "bank" then
		if EconomyService.removeBank(player, amount, note) then
			return true
		end
		return false, "Insufficient bank balance."
	end
	return false, "Invalid payment method."
end

function EconomyService.refund(player, amount, method, note)
	if method == "cash" then
		return EconomyService.addCash(player, amount, note)
	end
	return EconomyService.addBank(player, amount, note)
end

local function characterName(player)
	local d = DataService.getData(player)
	local a = d and d.appearance
	if a and a.firstName then
		return a.firstName .. " " .. a.lastName
	end
	return player.DisplayName
end

function EconomyService.Start()
	local amountOnly = function(amount)
		return validAmount(amount), "Enter a valid amount."
	end

	NetServer.handle("Economy_Deposit", { rate = { 6, 1 }, validate = amountOnly }, function(player, amount)
		if not Proximity.isNear(player, Constants.TAGS.ATM, Constants.ATM_DISTANCE) then
			return NetServer.fail("You need to be at an ATM.")
		end
		local w = wallet(player)
		if not w or w.cash < amount then
			return NetServer.fail("Not enough cash.")
		end
		if w.bank + amount > Config.maxBank then
			return NetServer.fail("Deposit exceeds account limit.")
		end
		w.cash -= amount
		w.bank += amount
		record(w, "deposit", amount, "ATM deposit")
		StateSync.push(player, "wallet")
		return NetServer.ok()
	end)

	NetServer.handle("Economy_Withdraw", { rate = { 6, 1 }, validate = amountOnly }, function(player, amount)
		if not Proximity.isNear(player, Constants.TAGS.ATM, Constants.ATM_DISTANCE) then
			return NetServer.fail("You need to be at an ATM.")
		end
		local w = wallet(player)
		if not w or w.bank < amount then
			return NetServer.fail("Insufficient bank balance.")
		end
		if w.cash + amount > Config.maxCash then
			return NetServer.fail("You can't carry that much cash.")
		end
		w.bank -= amount
		w.cash += amount
		record(w, "withdraw", -amount, "ATM withdrawal")
		StateSync.push(player, "wallet")
		return NetServer.ok()
	end)

	-- Bank transfer by phone number (online players on this server in Phase 1).
	NetServer.handle("Economy_Transfer", {
		rate = { 4, 0.5 },
		validate = function(number, amount)
			if not Validate.phoneNumber(number) then
				return false, "Enter a valid phone number."
			end
			return validAmount(amount), "Enter a valid amount."
		end,
	}, function(player, number, amount)
		local target = PhoneDirectory.lookup(number)
		if not target then
			return NetServer.fail("That account is unavailable right now.")
		end
		if target == player then
			return NetServer.fail("You can't send money to yourself.")
		end
		local from, to = wallet(player), wallet(target)
		if not from or not to then
			return NetServer.fail("That account is unavailable right now.")
		end
		if from.bank < amount then
			return NetServer.fail("Insufficient bank balance.")
		end
		if to.bank + amount > Config.maxBank then
			return NetServer.fail("That account can't receive this amount.")
		end
		from.bank -= amount
		to.bank += amount
		record(from, "transfer_out", -amount, "To " .. characterName(target))
		record(to, "transfer_in", amount, "From " .. characterName(player))
		StateSync.push(player, "wallet")
		StateSync.push(target, "wallet")
		NetServer.notify(target, "Bank", "You received " .. Format.money(amount) .. " from " .. characterName(player) .. ".")
		return NetServer.ok()
	end)
end

return EconomyService
