--!nonstrict
-- Slot-based "pockets". Items live in a dense array of { slot, id, qty, meta? } (DataStore-safe; no sparse tables).
-- Items with `meta` (e.g. State ID) never stack.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Items = require(Shared.Config.Items)
local Validate = require(Shared.Util.Validate)
local Core = script.Parent.Parent.Core
local NetServer = require(Core.NetServer)
local StateSync = require(Core.StateSync)
local DataService = require(script.Parent.DataService)

local InventoryService = {}
local useHandlers = {}

function InventoryService.registerUseHandler(kind, fn)
	useHandlers[kind] = fn -- fn(player, def, stack) -> consumed:boolean, payload:any?
end

local function inv(player)
	local d = DataService.getData(player)
	return d and d.inventory
end

local function stackAt(inventory, slot)
	for _, s in inventory.items do
		if s.slot == slot then
			return s
		end
	end
	return nil
end

local function occupied(inventory)
	local m = {}
	for _, s in inventory.items do
		m[s.slot] = s
	end
	return m
end

local function canFit(inventory, def, qty, hasMeta)
	local limit = hasMeta and 1 or def.stack
	local remaining = qty
	if not hasMeta then
		for _, s in inventory.items do
			if s.id == def.id and not s.meta and s.qty < limit then
				remaining -= (limit - s.qty)
			end
		end
	end
	if remaining <= 0 then
		return true
	end
	local map = occupied(inventory)
	local free = 0
	for i = 1, inventory.slots do
		if not map[i] then
			free += 1
		end
	end
	return free * limit >= remaining
end

function InventoryService.canAdd(player, itemId, qty, meta)
	local def, inventory = Items.get(itemId), inv(player)
	if not def or not inventory or not Validate.int(qty, 1, 1000) then
		return false
	end
	return canFit(inventory, def, qty, meta ~= nil)
end

-- All-or-nothing.
function InventoryService.add(player, itemId, qty, meta)
	if not InventoryService.canAdd(player, itemId, qty, meta) then
		return false
	end
	local def, inventory = Items.get(itemId), inv(player)
	local hasMeta = meta ~= nil
	local limit = hasMeta and 1 or def.stack
	local remaining = qty
	if not hasMeta then
		for _, s in inventory.items do
			if remaining <= 0 then
				break
			end
			if s.id == def.id and not s.meta and s.qty < limit then
				local n = math.min(limit - s.qty, remaining)
				s.qty += n
				remaining -= n
			end
		end
	end
	local map = occupied(inventory)
	for i = 1, inventory.slots do
		if remaining <= 0 then
			break
		end
		if not map[i] then
			local n = math.min(limit, remaining)
			table.insert(inventory.items, { slot = i, id = def.id, qty = n, meta = hasMeta and table.clone(meta) or nil })
			remaining -= n
		end
	end
	StateSync.push(player, "inventory")
	return true
end

function InventoryService.count(player, itemId)
	local inventory = inv(player)
	local total = 0
	if inventory then
		for _, s in inventory.items do
			if s.id == itemId then
				total += s.qty
			end
		end
	end
	return total
end

function InventoryService.has(player, itemId, qty)
	return InventoryService.count(player, itemId) >= (qty or 1)
end

local function removeFromStack(inventory, stack, qty)
	stack.qty -= qty
	if stack.qty <= 0 then
		table.remove(inventory.items, table.find(inventory.items, stack))
	end
end

-- All-or-nothing removal across stacks.
function InventoryService.remove(player, itemId, qty)
	local inventory = inv(player)
	if not inventory or not Validate.int(qty, 1, 1000) or InventoryService.count(player, itemId) < qty then
		return false
	end
	local remaining = qty
	for i = #inventory.items, 1, -1 do
		local s = inventory.items[i]
		if s.id == itemId and remaining > 0 then
			local n = math.min(s.qty, remaining)
			removeFromStack(inventory, s, n)
			remaining -= n
		end
	end
	StateSync.push(player, "inventory")
	return true
end

local function move(player, from, to)
	local inventory = inv(player)
	if not inventory or from == to then
		return false
	end
	if not Validate.int(from, 1, inventory.slots) or not Validate.int(to, 1, inventory.slots) then
		return false
	end
	local a, b = stackAt(inventory, from), stackAt(inventory, to)
	if not a then
		return false
	end
	if not b then
		a.slot = to
	elseif a.id == b.id and not a.meta and not b.meta then
		local limit = Items.get(a.id).stack
		local n = math.min(limit - b.qty, a.qty)
		if n > 0 then
			b.qty += n
			removeFromStack(inventory, a, n)
		else
			a.slot, b.slot = b.slot, a.slot
		end
	else
		a.slot, b.slot = b.slot, a.slot
	end
	StateSync.push(player, "inventory")
	return true
end

function InventoryService.Start()
	NetServer.handle("Inventory_Move", {
		rate = { 12, 6 },
		validate = function(from, to)
			return Validate.int(from, 1, 200) and Validate.int(to, 1, 200), "Invalid slot."
		end,
	}, function(player, from, to)
		if move(player, from, to) then
			return NetServer.ok()
		end
		return NetServer.fail("Can't move that.")
	end)

	NetServer.handle("Inventory_Use", {
		rate = { 8, 3 },
		validate = function(slot)
			return Validate.int(slot, 1, 200), "Invalid slot."
		end,
	}, function(player, slot)
		local inventory = inv(player)
		local stack = inventory and stackAt(inventory, slot)
		if not stack then
			return NetServer.fail("Nothing there.")
		end
		local def = Items.get(stack.id)
		local handler = def and useHandlers[def.kind]
		if not handler then
			return NetServer.fail("You can't use that.")
		end
		local consumed, payload = handler(player, def, stack)
		if consumed then
			removeFromStack(inventory, stack, 1)
			StateSync.push(player, "inventory")
		end
		return NetServer.ok({ payload = payload })
	end)

	NetServer.handle("Inventory_Discard", {
		rate = { 8, 3 },
		validate = function(slot, qty)
			return Validate.int(slot, 1, 200) and Validate.int(qty, 1, 1000), "Invalid request."
		end,
	}, function(player, slot, qty)
		local inventory = inv(player)
		local stack = inventory and stackAt(inventory, slot)
		if not stack then
			return NetServer.fail("Nothing there.")
		end
		removeFromStack(inventory, stack, math.min(qty, stack.qty))
		StateSync.push(player, "inventory")
		return NetServer.ok()
	end)

	-- Non-consumable kinds: phone opens client-side; ID returns display data.
	InventoryService.registerUseHandler("phone", function()
		return false, { type = "phone" }
	end)
	InventoryService.registerUseHandler("id", function(_, _, stack)
		return false, { type = "id", card = stack.meta }
	end)
end

return InventoryService
