--!nonstrict
return {
	-- CollectionService tags. Map builders tag world objects with these; see Documentation/Contracts/MapTagging.md
	TAGS = {
		Shop = "CTRA_Shop", -- attribute ShopId (string) -> Config/Shops
		ATM = "CTRA_ATM",
		JobCenter = "CTRA_JobCenter",
		Dealership = "CTRA_Dealership",
		Spawn = "CTRA_Spawn", -- civilian spawn points
	},
	RESPAWN_TIME = 6,
	SHOW_NAMETAGS = false, -- RP: names are learned through ID/phone, not floating tags
	PROMPT_DISTANCE = 10,
	SERVICE_DISTANCE = 25, -- max distance from a counter/dealer when a purchase is validated
	ATM_DISTANCE = 15,
}
