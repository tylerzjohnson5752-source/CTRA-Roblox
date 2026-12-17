--!nonstrict
-- STATUS: PROPOSED starter catalog (game content, not CTRA canon).
-- icon = "" until Gemini supplies icons (rbxassetid://...).
local defs = {
	phone = { name = "Phone", desc = "Your smartphone. Contacts, messages, bank, garage, 911.", stack = 1, kind = "phone" },
	state_id = { name = "State ID", desc = "Your identification card.", stack = 1, kind = "id" },
	water_bottle = { name = "Bottled Water", desc = "Cold and clean.", stack = 10, kind = "consumable", effect = { thirst = 35 } },
	soda = { name = "Soda", desc = "Fizzy and sweet.", stack = 10, kind = "consumable", effect = { thirst = 20, hunger = 5 } },
	coffee = { name = "Coffee", desc = "Hot and strong.", stack = 5, kind = "consumable", effect = { thirst = 15 } },
	snack_bar = { name = "Snack Bar", desc = "Quick bite.", stack = 10, kind = "consumable", effect = { hunger = 15 } },
	sandwich = { name = "Sandwich", desc = "A proper lunch.", stack = 5, kind = "consumable", effect = { hunger = 35 } },
	burger = { name = "Burger", desc = "Hot off the grill.", stack = 5, kind = "consumable", effect = { hunger = 45 } },
	fries = { name = "Fries", desc = "Salty and crisp.", stack = 5, kind = "consumable", effect = { hunger = 20 } },
}

for id, def in defs do
	def.id = id
	def.icon = def.icon or ""
end

local Items = {
	pocketSlots = 20, -- PROPOSED
	defs = defs,
}

function Items.get(id)
	return defs[id]
end

return Items
