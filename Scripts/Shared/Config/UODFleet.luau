--!nonstrict
-- STATUS: ESTABLISHED. Source: Branches/UOD/Motorpool/UODMOTORPOOL.txt and "UODMOTOR SPEC.txt".
-- DATA ONLY. No checkout/authorization logic is implemented yet (Phase 1 = civilian life).
-- Do NOT add vehicles, configs, or numbers here without Gold's approval. Performance figures are UNCONFIRMED.
local UODFleet = {}

-- Approved lineup and configuration wording (preserve exactly).
UODFleet.lineup = {
	{ make = "Ford", model = "Explorer", configuration = "Standard / Tactical" },
	{ make = "Ford", model = "F-150", configuration = "Standard / Optional Armor & Heated Seats" },
	{ make = "Dodge", model = "Charger", configuration = "High-Speed" },
	{ make = "Dodge", model = "Durango", configuration = "Standard" },
	{ make = "Dodge", model = "Challenger", configuration = "High-Speed" },
	{ make = "Dodge", model = "Hornet", configuration = "Additional Armor / Permanent Armored Package" },
	{ make = "Chevrolet", model = "Tahoe", configuration = "Standard / Tactical" },
	{ make = "RAM", model = "1500", configuration = "Additional Armor & Heated Seats" },
	{ make = "BMW", model = "X5", configuration = "High-Speed" },
	{ make = "Mercedes-Benz", model = "GLE", configuration = "Command" },
	{ make = "Mercedes-Benz", model = "S-Class", configuration = "Command" },
	{ make = "Audi", model = "RS6 Avant", configuration = "EXPERIMENTAL V12 PURSUIT" },
}

UODFleet.packages = {
	Tactical = {
		allowedVehicles = { "Ford Explorer", "Chevrolet Tahoe" }, -- ONLY these two
		requiresTacCertifiedOccupant = true, -- passenger may hold it; driver need not
		lighting = "Phase A ONLY",
		sirens = "All UOD sirens",
		stripe = "Blue",
	},
	HighSpeed = {
		vehicles = {
			{ vehicle = "Dodge Charger", permanent = true },
			{ vehicle = "Dodge Challenger", permanent = true },
			{ vehicle = "BMW X5", permanent = false }, -- removable; suspect compartment omitted while fitted
		},
		checkoutRequires = "UOD Uniformed Speed Department member",
		suspectCompartment = false,
		stripe = "Red",
		-- Engineering validation required (braking/handling/crashworthiness) before this package is "done".
	},
	HornetArmored = { vehicles = { "Dodge Hornet" }, permanent = true },
	Command = {
		vehicles = { "Mercedes-Benz GLE", "Mercedes-Benz S-Class" },
		permanent = true,
		lighting = "Phase A ONLY",
		sirens = "All UOD sirens",
	},
	ExperimentalV12Pursuit = {
		vehicle = "Audi RS6 Avant",
		assignedTo = "UOD Uniformed personnel with pursuit certification",
		allocation = "2-3 vehicles per state",
		doors = 1,
		suspectCompartment = false,
		lighting = "Phase C ONLY",
		siren = "DENO ONLY",
		stripe = "Red",
		-- Release/vault authorization procedure: UNCONFIRMED. Do not implement an invented one.
	},
}

UODFleet.livery = {
	body = "Black",
	emblem = "Falcon with two chevrons beneath it",
	sectorMarking = "Three-digit sector number",
}

UODFleet.checkoutRecordFields = {
	"Unit ID", "Car", "Package", "Employee name(s)", "Employee ID(s)", "Rank(s)", "License plate", "Checkout time",
}

return UODFleet
