--!nonstrict
local Economy = require(script.Parent.Economy)
local Items = require(script.Parent.Items)

-- Persistent profile template. Add new keys freely: DataService.reconcile fills missing ones for existing players.
-- Breaking changes (renames/shape changes) must bump `schema` and add a migration in DataService.
return {
	schema = 1,
	meta = { characterCreated = false, createdAt = 0, lastLogin = 0 },
	appearance = {},
	wallet = { cash = Economy.startingCash, bank = Economy.startingBank, ledger = {} },
	inventory = { slots = Items.pocketSlots, items = {} },
	phone = { number = "", contacts = {}, threads = {} },
	needs = { hunger = 100, thirst = 100 },
	job = { current = "", lastPaid = 0 },
	garage = {},
	-- Authorization flags are server-granted only (admin tools / CTRA registration, to be defined by Gold).
	flags = { speedDept = false, tacCert = false, pursuitCert = false },
}
