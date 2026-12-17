--!nonstrict
local Validate = {}

function Validate.finite(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

function Validate.int(n, min, max)
	return Validate.finite(n) and n == math.floor(n) and n >= min and n <= max
end

function Validate.num(n, min, max)
	return Validate.finite(n) and n >= min and n <= max
end

function Validate.str(s, minLen, maxLen)
	return type(s) == "string" and #s >= minLen and #s <= maxLen
end

function Validate.phoneNumber(s)
	return type(s) == "string" and s:match("^%d%d%d%-%d%d%d%-%d%d%d%d$") ~= nil
end

function Validate.noControlChars(s)
	return type(s) == "string" and s:find("%c") == nil
end

function Validate.trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

return Validate
