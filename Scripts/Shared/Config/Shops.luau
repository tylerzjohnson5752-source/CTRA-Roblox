--!nonstrict
-- STATUS: PROPOSED. Shop ids are referenced by the ShopId attribute on tagged map objects.
return {
	shops = {
		convenience = {
			name = "Convenience Store",
			stock = {
				{ item = "water_bottle", price = 2 },
				{ item = "soda", price = 3 },
				{ item = "coffee", price = 4 },
				{ item = "snack_bar", price = 3 },
			},
		},
		diner = {
			name = "Diner",
			stock = {
				{ item = "burger", price = 9 },
				{ item = "sandwich", price = 7 },
				{ item = "fries", price = 4 },
				{ item = "coffee", price = 3 },
				{ item = "water_bottle", price = 2 },
			},
		},
		electronics = {
			name = "Electronics Store",
			stock = {
				{ item = "phone", price = 250 },
			},
		},
	},
}
