--!nonstrict
local Format = {}

function Format.money(n)
	local sign = n < 0 and "-" or ""
	local s = tostring(math.floor(math.abs(n)))
	local withCommas = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	withCommas = withCommas:gsub("^,", "")
	return sign .. "$" .. withCommas
end

function Format.time(t)
	return os.date("%I:%M %p", t)
end

return Format
