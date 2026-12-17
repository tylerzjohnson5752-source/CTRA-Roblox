--!nonstrict
-- Single source of truth for remote names. Server creates them, client waits for them.
return {
	Functions = {
		"State_RequestAll",
		"Character_Submit",
		"Inventory_Move",
		"Inventory_Use",
		"Inventory_Discard",
		"Economy_Deposit",
		"Economy_Withdraw",
		"Economy_Transfer",
		"Shop_Buy",
		"Job_Select",
		"Job_Quit",
		"Phone_AddContact",
		"Phone_RemoveContact",
		"Phone_SendMessage",
		"Phone_MarkRead",
		"Phone_Call911",
		"Vehicle_Buy",
		"Vehicle_Spawn",
		"Vehicle_Despawn",
		"Vehicle_ToggleLock",
	},
	Events = {
		"State_Slice", -- server -> client: (sliceName, value)
		"Notify", -- server -> client: (title, text)
		"UI_Open", -- server -> client: (kind, payload)
		"Phone_Incoming", -- server -> client: (fromNumber, text)
	},
}
