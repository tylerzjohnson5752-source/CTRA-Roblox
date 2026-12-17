--!nonstrict
-- Server-side distance checks against tagged world objects. Never trust the client's claim of "I'm at the ATM".
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Proximity = {}

local function positionOf(inst)
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return nil
end

function Proximity.isNear(player, tag, maxDist, attrKey, attrValue)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	local tagged = CollectionService:GetTagged(tag)
	if #tagged == 0 then
		-- Dev convenience: an untagged test place in Studio can still exercise the systems.
		return RunService:IsStudio()
	end
	for _, inst in tagged do
		if attrKey == nil or inst:GetAttribute(attrKey) == attrValue then
			local pos = positionOf(inst)
			if pos and (pos - root.Position).Magnitude <= maxDist then
				return true
			end
		end
	end
	return false
end

return Proximity
