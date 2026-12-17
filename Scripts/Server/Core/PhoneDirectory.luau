--!nonstrict
-- number -> Player (this server only). Cross-server delivery is a later phase.
local Players = game:GetService("Players")

local PhoneDirectory = {}
local byNumber = {}
local byPlayer = {}

function PhoneDirectory.set(number, player)
	local old = byPlayer[player]
	if old then
		byNumber[old] = nil
	end
	byNumber[number] = player
	byPlayer[player] = number
end

function PhoneDirectory.lookup(number)
	local p = byNumber[number]
	if p and p.Parent then
		return p
	end
	return nil
end

Players.PlayerRemoving:Connect(function(player)
	local n = byPlayer[player]
	if n then
		byNumber[n] = nil
		byPlayer[player] = nil
	end
end)

return PhoneDirectory
