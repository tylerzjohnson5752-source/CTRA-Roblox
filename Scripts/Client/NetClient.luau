--!nonstrict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NetClient = {}
local folder = ReplicatedStorage:WaitForChild("CTRANet")

-- Always returns { ok = bool, err = string?, ... }
function NetClient.invoke(name, ...)
	local rf = folder:WaitForChild(name)
	local ok, res = pcall(rf.InvokeServer, rf, ...)
	if not ok then
		return { ok = false, err = "Connection problem." }
	end
	return res or { ok = false, err = "No response." }
end

function NetClient.on(name, fn)
	return folder:WaitForChild(name).OnClientEvent:Connect(fn)
end

return NetClient
