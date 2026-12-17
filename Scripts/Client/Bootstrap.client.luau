--!nonstrict
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local root = script.Parent
local NetClient = require(root.NetClient)
local StateController = require(root.StateController)
local CharacterCreator = require(root.UI.CharacterCreator)
local Hud = require(root.UI.Hud)
local Pocket = require(root.UI.Pocket)
local Phone = require(root.UI.Phone)
local Panels = require(root.UI.Panels)

-- Replace Roblox's static hotbar with our Pocket.
task.spawn(function()
	for _ = 1, 10 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false) then
			break
		end
		task.wait(1)
	end
end)

if not StateController.init() then
	warn("[CTRA] Could not load profile state from the server.")
	return
end

local meta = StateController.get("meta")
if not meta.characterCreated then
	CharacterCreator.run()
end

local toast = function(title, text)
	Hud.toast(title, text)
end

Hud.init({ togglePocket = Pocket.toggle, togglePhone = Phone.toggle })
local gui = Hud.gui()
Pocket.init(gui, { toast = toast, openPhone = Phone.toggle })
Phone.init(gui, { toast = toast })
Panels.init(gui, { toast = toast })

NetClient.on("UI_Open", function(kind, payload)
	Panels.show(kind, payload)
end)

-- Studio-only shortcuts so panels can be tested before the map has tagged objects.
if RunService:IsStudio() then
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F6 then
			Panels.show("shop", { shopId = "convenience" })
		elseif input.KeyCode == Enum.KeyCode.F7 then
			Panels.show("atm")
		elseif input.KeyCode == Enum.KeyCode.F8 then
			Panels.show("job")
		elseif input.KeyCode == Enum.KeyCode.F9 then
			Panels.show("dealership")
		end
	end)
end
