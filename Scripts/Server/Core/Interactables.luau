--!nonstrict
-- Turns tagged world objects into ProximityPrompts that ask the client to open a UI panel.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage:WaitForChild("CTRA").Constants)
local NetServer = require(script.Parent.NetServer)

local Interactables = {}

-- cfg = { kind = "shop", actionText = "Browse", objectText = "Store", payload = function(inst) -> any }
function Interactables.register(tag, cfg)
	local function setup(inst)
		local host
		if inst:IsA("BasePart") then
			host = inst
		elseif inst:IsA("Model") then
			host = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		end
		if not host or host:FindFirstChild("CTRAPrompt") then
			return
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "CTRAPrompt"
		prompt.ActionText = cfg.actionText
		prompt.ObjectText = cfg.objectText
		prompt.MaxActivationDistance = Constants.PROMPT_DISTANCE
		prompt.RequiresLineOfSight = false
		prompt.HoldDuration = 0
		prompt.Parent = host
		prompt.Triggered:Connect(function(player)
			NetServer.fire("UI_Open", player, cfg.kind, cfg.payload and cfg.payload(inst) or nil)
		end)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(setup)
	for _, inst in CollectionService:GetTagged(tag) do
		task.spawn(setup, inst)
	end
end

return Interactables
