--[[
	Format  (ModuleScript)
	Location: ReplicatedStorage > TycoonShared > Format

	Turns big numbers into short text: 1234 -> "1.23K", 5600000 -> "5.60M"
]]

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

function Format.Number(n)
	n = tonumber(n) or 0
	if n < 0 then
		return "-" .. Format.Number(-n)
	end
	if n < 1000 then
		return tostring(math.floor(n))
	end
	local index = 1
	local value = n
	while value >= 1000 and index < #SUFFIXES do
		value = value / 1000
		index += 1
	end
	if value >= 100 then
		return string.format("%d%s", math.floor(value), SUFFIXES[index])
	elseif value >= 10 then
		return string.format("%.1f%s", math.floor(value * 10) / 10, SUFFIXES[index])
	end
	return string.format("%.2f%s", math.floor(value * 100) / 100, SUFFIXES[index])
end

-- Small numbers keep one decimal (good for "gold per second")
function Format.Rate(n)
	if n < 10 then
		return string.format("%.1f", n)
	end
	return Format.Number(n)
end

function Format.Multiplier(m)
	return string.format("x%.2f", m)
end

return Format
