--!nonstrict
-- Contract surface for ChatGPT's ClearLine CAD / dispatch work. Core systems EMIT events here; they never call CAD code.
-- Transport (HttpService / MessagingService / etc.) is ChatGPT's decision and plugs in by connecting to `Events`.
-- Event shape (v1): { version = 1, type = string, t = unix seconds, payload = table }
-- See Documentation/Contracts/DispatchBridge.md for the event catalog.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage:WaitForChild("CTRA").Signal)

local DispatchBridge = {
	VERSION = 1,
	Events = Signal.new(),
}

function DispatchBridge.emit(eventType, payload)
	local evt = { version = DispatchBridge.VERSION, type = eventType, t = os.time(), payload = payload or {} }
	if RunService:IsStudio() then
		print("[CTRA:DispatchBridge]", eventType, payload)
	end
	DispatchBridge.Events:Fire(evt)
end

return DispatchBridge
