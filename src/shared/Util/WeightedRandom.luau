--!strict
-- Sorteio ponderado genérico. Entradas: { Weight: number, ... }.

local WeightedRandom = {}

local defaultRng = Random.new()

function WeightedRandom.pick<T>(entries: { T }, rng: Random?): T?
	local random = rng or defaultRng
	local total = 0
	for _, entry in entries do
		total += math.max((entry :: any).Weight, 0)
	end
	if total <= 0 then
		return entries[1]
	end
	local roll = random:NextNumber() * total
	local acc = 0
	for _, entry in entries do
		acc += math.max((entry :: any).Weight, 0)
		if roll <= acc then
			return entry
		end
	end
	return entries[#entries]
end

return WeightedRandom
