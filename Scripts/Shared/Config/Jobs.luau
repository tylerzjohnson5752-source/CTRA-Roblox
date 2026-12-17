--!nonstrict
-- STATUS: PROPOSED civilian jobs. These are paycheck-only SCAFFOLDS until job-specific gameplay exists.
-- CTRA branch employment is NOT here; it needs Gold's access/whitelist rules.
return {
	order = { "cashier", "stock_associate", "delivery_driver", "groundskeeper" },
	jobs = {
		cashier = { name = "Cashier", payPerPaycheck = 120 },
		stock_associate = { name = "Stock Associate", payPerPaycheck = 130 },
		delivery_driver = { name = "Delivery Driver", payPerPaycheck = 170 },
		groundskeeper = { name = "Groundskeeper", payPerPaycheck = 110 },
	},
}
