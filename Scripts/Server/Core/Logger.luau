--!nonstrict
local Logger = {}

function Logger.new(tag)
	local prefix = "[CTRA:" .. tag .. "]"
	return {
		info = function(...)
			print(prefix, ...)
		end,
		warn = function(...)
			warn(prefix, ...)
		end,
	}
end

return Logger
