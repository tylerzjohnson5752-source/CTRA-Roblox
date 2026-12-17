--!nonstrict
-- STATUS: PROPOSED civilian starter catalog using real brand names (per Gold). Prices are placeholders.
-- UOD fleet is separate and ESTABLISHED: see UODFleet.luau. Do not mix the two.
-- modelName = child of ServerStorage.Vehicles (Gemini's assets, built to Contracts/VehicleModelSpec.md).
local civilian = {
	{ id = "honda_civic", make = "Honda", model = "Civic", class = "Compact", price = 9500, seats = 5 },
	{ id = "toyota_corolla", make = "Toyota", model = "Corolla", class = "Compact", price = 9000, seats = 5 },
	{ id = "hyundai_elantra", make = "Hyundai", model = "Elantra", class = "Compact", price = 9500, seats = 5 },
	{ id = "toyota_camry", make = "Toyota", model = "Camry", class = "Sedan", price = 12500, seats = 5 },
	{ id = "honda_accord", make = "Honda", model = "Accord", class = "Sedan", price = 13000, seats = 5 },
	{ id = "nissan_altima", make = "Nissan", model = "Altima", class = "Sedan", price = 11500, seats = 5 },
	{ id = "toyota_rav4", make = "Toyota", model = "RAV4", class = "SUV", price = 16000, seats = 5 },
	{ id = "honda_crv", make = "Honda", model = "CR-V", class = "SUV", price = 16500, seats = 5 },
	{ id = "jeep_wrangler", make = "Jeep", model = "Wrangler", class = "SUV", price = 24000, seats = 4 },
	{ id = "ford_f150", make = "Ford", model = "F-150", class = "Truck", price = 22000, seats = 5 },
	{ id = "chevrolet_silverado", make = "Chevrolet", model = "Silverado 1500", class = "Truck", price = 23000, seats = 5 },
	{ id = "tesla_model3", make = "Tesla", model = "Model 3", class = "Electric", price = 28000, seats = 5 },
	{ id = "bmw_3series", make = "BMW", model = "3 Series", class = "Luxury", price = 32000, seats = 5 },
	{ id = "mercedes_cclass", make = "Mercedes-Benz", model = "C-Class", class = "Luxury", price = 34000, seats = 5 },
	{ id = "ford_mustang", make = "Ford", model = "Mustang", class = "Sport", price = 30000, seats = 4 },
	{ id = "chevrolet_camaro", make = "Chevrolet", model = "Camaro", class = "Sport", price = 29000, seats = 4 },
	{ id = "dodge_charger", make = "Dodge", model = "Charger", class = "Sport", price = 28000, seats = 5 },
}

local byId = {}
for _, v in civilian do
	v.modelName = v.id
	byId[v.id] = v
end

return {
	garageLimit = 10, -- PROPOSED
	civilian = civilian,
	byId = byId,
}
