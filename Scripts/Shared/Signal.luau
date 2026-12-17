--!nonstrict
-- Minimal signal. Handlers run in their own threads.
local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ _handlers = {}, _nextId = 1 }, Signal)
end

function Signal:Connect(fn)
	local id = self._nextId
	self._nextId += 1
	self._handlers[id] = fn
	local conn = { Connected = true }
	function conn.Disconnect()
		conn.Connected = false
		self._handlers[id] = nil
	end
	return conn
end

function Signal:Fire(...)
	for _, fn in self._handlers do
		task.spawn(fn, ...)
	end
end

function Signal:Wait()
	local co = coroutine.running()
	local conn
	conn = self:Connect(function(...)
		conn.Disconnect()
		task.spawn(co, ...)
	end)
	return coroutine.yield()
end

function Signal:Destroy()
	table.clear(self._handlers)
end

return Signal
