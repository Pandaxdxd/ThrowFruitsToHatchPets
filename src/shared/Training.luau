--!strict
-- Treino de Força: cada jogador tem um lago de treino na frente do cercado. Em cima da plataforma ele
-- puxa um peixe que nunca sai da água e ganha Força sozinho (AFK), a cada segundo. O nível do lago
-- (comprado com moedas) decide quanto ganha. A Força é a ÚNICA coisa que aumenta o alcance do lançamento
-- (as varas só dão sorte nos dados). Números grandes, estilo simulador: cada área pede ~4x a 8x a Força
-- da anterior; o lago e o upgrade "Treino x" multiplicam o ganho. Rebirth não mexe na Força.

local Zones = require(script.Parent.Zones)

export type Level = {
	Level: number,
	Gain: number, -- Força por segundo em cima da plataforma
	Cost: number, -- moedas para chegar neste nível (o nível 1 é grátis)
}

-- 14 níveis (um por área). O GANHO cresce devagar (~x2 por nível) e o PREÇO rápido (~x20 a x40):
-- a Força pedida pelas áreas cresce mais que o ganho, então cada área demora mais que a anterior
-- (~3 min para a 2ª área, ~10 h para as últimas, sempre comprando tudo na hora certa).
local LEVELS: { Level } = {
	{ Level = 1, Gain = 5, Cost = 0 },
	{ Level = 2, Gain = 12, Cost = 15000 },
	{ Level = 3, Gain = 30, Cost = 250000 },
	{ Level = 4, Gain = 75, Cost = 5000000 },
	{ Level = 5, Gain = 190, Cost = 120000000 },
	{ Level = 6, Gain = 280, Cost = 3e9 },
	{ Level = 7, Gain = 500, Cost = 75e9 },
	{ Level = 8, Gain = 1100, Cost = 2e12 },
	{ Level = 9, Gain = 2200, Cost = 5e13 },
	{ Level = 10, Gain = 4500, Cost = 1e15 },
	{ Level = 11, Gain = 8000, Cost = 2.5e16 },
	{ Level = 12, Gain = 15000, Cost = 6e17 },
	{ Level = 13, Gain = 24000, Cost = 1.5e19 },
	{ Level = 14, Gain = 35000, Cost = 4e20 },
}

-- Força para a isca chegar no começo de cada área (com o medidor no 20): ~x4 a x8 por área.
local REQUIRED: { [string]: number } = {
	sakura = 0,
	bamboo = 900,
	volcano = 10000,
	neon = 40000,
	coral = 170000,
	ice = 700000,
	desert = 2500000,
	swamp = 18000000,
	mushroom = 150000000,
	candy = 700000000,
	sky = 2.5e9,
	abyss = 7e9,
	crystal = 20e9,
	cosmic = 50e9,
}

-- Multiplicador do upgrade "Treino x" (Upgrades.TrainBoost, nível 0..13): o 2º eixo de progressão.
local BOOST: { number } = { 1, 1.5, 2, 2.5, 3, 3.5, 4, 5, 7, 10, 14, 20, 25, 30 }

local Training = {
	Levels = LEVELS,
	MaxLevel = #LEVELS,
	TickSeconds = 1,
	BaseReach = 40, -- studs que a isca alcança com Força 0
	MaxStrength = 150e9, -- Força que alcança o fim do mar
}

-- Pontos (Força, distância) ligados em linha reta: começo de cada área e o fim do mar.
local POINTS: { { number } } = { { 0, Training.BaseReach } }
for _, zone in Zones.List do
	local required = REQUIRED[zone.Id] or 0
	if required > 0 then
		table.insert(POINTS, { required, zone.MinDistance })
	end
end
table.insert(POINTS, { Training.MaxStrength, Zones.SeaEndDistance })

function Training.level(level: number): Level
	return LEVELS[math.clamp(math.floor(level), 1, #LEVELS)]
end

function Training.gain(level: number): number
	return Training.level(level).Gain
end

-- Multiplicador do upgrade "Treino x" num nível (0 = x1).
function Training.boost(boostLevel: number): number
	return BOOST[math.clamp(math.floor(boostLevel), 0, #BOOST - 1) + 1]
end

-- Força por segundo de um jogador: nível do lago x upgrade "Treino x".
function Training.playerGain(data: any): number
	local level = if data then tonumber(data.TrainingLevel) or 1 else 1
	local boost = if data and data.Upgrades then tonumber(data.Upgrades.TrainBoost) or 0 else 0
	return Training.gain(level) * Training.boost(boost)
end

-- Moedas para subir do nível `level` para o próximo (nil no nível máximo).
function Training.upgradeCost(level: number): number?
	local next = LEVELS[math.floor(level) + 1]
	return if next then next.Cost else nil
end

-- Força necessária para chegar no começo de uma área.
function Training.required(zone: Zones.Zone): number
	return REQUIRED[zone.Id] or 0
end

-- Alcance máximo (studs, medidor no 20) para uma Força.
function Training.distance(strength: number): number
	local s = math.max(0, strength)
	for i = 2, #POINTS do
		local a, b = POINTS[i - 1], POINTS[i]
		if s <= b[1] then
			local alpha = (s - a[1]) / math.max(b[1] - a[1], 1)
			return a[2] + (b[2] - a[2]) * alpha
		end
	end
	return Zones.SeaEndDistance
end

return Training
