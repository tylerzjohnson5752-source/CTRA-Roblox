--!nonstrict
-- Token bucket per (player, key).
local Players = game:GetService("Players")

local RateLimiter = {}
local buckets = {}

function RateLimiter.take(player, key, capacity, refillPerSec)
	local perPlayer = buckets[player.UserId]
	if not perPlayer then
		perPlayer = {}
		buckets[player.UserId] = perPlayer
	end
	local now = os.clock()
	local b = perPlayer[key]
	if not b then
		b = { tokens = capacity, last = now }
		perPlayer[key] = b
	end
	b.tokens = math.min(capacity, b.tokens + (now - b.last) * refillPerSec)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player.UserId] = nil
end)

return RateLimiter
