--!strict
-- Formatação de números, tempo e porcentagem.

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc" }

local function trim(text: string): string
	-- Remove zeros finais: "1.50" -> "1.5", "2.0" -> "2"
	if string.find(text, "%.") then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return text
end

-- 950 -> 950, 1500 -> 1.5K, 2300000 -> 2.3M
function Format.short(n: number): string
	if n ~= n then
		return "0"
	end
	local negative = n < 0
	n = math.abs(n)
	if n < 1000 then
		local text = if n == math.floor(n) then tostring(math.floor(n)) else trim(string.format("%.1f", n))
		return (if negative then "-" else "") .. text
	end
	local index = 1
	while n >= 1000 and index < #SUFFIXES do
		n /= 1000
		index += 1
	end
	local text: string
	if n >= 100 then
		text = tostring(math.floor(n))
	elseif n >= 10 then
		text = trim(string.format("%.1f", math.floor(n * 10) / 10))
	else
		text = trim(string.format("%.2f", math.floor(n * 100) / 100))
	end
	return (if negative then "-" else "") .. text .. SUFFIXES[index]
end

-- 65 -> "1:05", 600 -> "10:00"
function Format.time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local minutes = math.floor(seconds / 60)
	local secs = seconds % 60
	return string.format("%d:%02d", minutes, secs)
end

-- 0.125 -> "12.5%"
function Format.percent(x: number): string
	return trim(string.format("%.1f", x * 100)) .. "%"
end

-- Número com separador de milhar: 1234567 -> "1,234,567"
function Format.commas(n: number): string
	local text = tostring(math.floor(n))
	local result = string.reverse(text)
	result = string.gsub(result, "(%d%d%d)", "%1,")
	result = string.reverse(result)
	result = string.gsub(result, "^,", "")
	result = string.gsub(result, "^%-,", "-")
	return result
end

return Format
