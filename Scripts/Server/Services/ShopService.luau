--!nonstrict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Shops = require(Shared.Config.Shops)
local Items = require(Shared.Config.Items)
local Constants = require(Shared.Constants)
local Validate = require(Shared.Util.Validate)
local Core = script.Parent.Parent.Core
local NetServer = require(Core.NetServer)
local Proximity = require(Core.Proximity)
local Interactables = require(Core.Interactables)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)

local ShopService = {}

function ShopService.Start()
	Interactables.register(Constants.TAGS.Shop, {
		kind = "shop",
		actionText = "Browse",
		objectText = "Shop",
		payload = function(inst)
			return { shopId = inst:GetAttribute("ShopId") }
		end,
	})
	Interactables.register(Constants.TAGS.ATM, { kind = "atm", actionText = "Use", objectText = "ATM" })

	NetServer.handle("Shop_Buy", {
		rate = { 6, 1 },
		validate = function(shopId, itemId, qty, method)
			if not (Validate.str(shopId, 1, 40) and Validate.str(itemId, 1, 40)) then
				return false, "Invalid request."
			end
			if method ~= "cash" and method ~= "bank" then
				return false, "Invalid payment method."
			end
			return Validate.int(qty, 1, 10), "Quantity must be 1-10."
		end,
	}, function(player, shopId, itemId, qty, method)
		local shop = Shops.shops[shopId]
		if not shop then
			return NetServer.fail("Unknown shop.")
		end
		if not Proximity.isNear(player, Constants.TAGS.Shop, Constants.SERVICE_DISTANCE, "ShopId", shopId) then
			return NetServer.fail("You're too far from the counter.")
		end
		local entry
		for _, e in shop.stock do
			if e.item == itemId then
				entry = e
				break
			end
		end
		local def = Items.get(itemId)
		if not entry or not def then
			return NetServer.fail("That isn't sold here.")
		end
		if not InventoryService.canAdd(player, itemId, qty) then
			return NetServer.fail("Your pockets are full.")
		end
		local total = entry.price * qty
		local ok, err = EconomyService.charge(player, total, method, "Purchase: " .. def.name)
		if not ok then
			return NetServer.fail(err)
		end
		if not InventoryService.add(player, itemId, qty) then
			EconomyService.refund(player, total, method, "Refund: " .. def.name)
			return NetServer.fail("Your pockets are full.")
		end
		return NetServer.ok()
	end)
end

return ShopService
