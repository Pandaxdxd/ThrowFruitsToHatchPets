--!strict
-- Varas de pescar. A força (Power) é a distância máxima, em studs, que a isca alcança com o medidor no 20.
-- Cada vara tem níveis próprios de melhoria (+5% de força por nível), pagos com as moedas dos personagens.

export type Rod = {
	Id: string,
	Order: number,
	NameKey: string,
	Price: number,
	Power: number,
	Color: Color3, -- vara
	Accent: Color3, -- cabo / detalhes
	Neon: boolean,
}

local List: { Rod } = {
	{
		Id = "wooden",
		Order = 1,
		NameKey = "Rod_wooden",
		Price = 0,
		Power = 100,
		Color = Color3.fromHex("#D7B98E"),
		Accent = Color3.fromHex("#5D4037"),
		Neon = false,
	},
	{
		Id = "fiberglass",
		Order = 2,
		NameKey = "Rod_fiberglass",
		Price = 2500,
		Power = 165,
		Color = Color3.fromHex("#4FC3F7"),
		Accent = Color3.fromHex("#263238"),
		Neon = false,
	},
	{
		Id = "carbon",
		Order = 3,
		NameKey = "Rod_carbon",
		Price = 35000,
		Power = 260,
		Color = Color3.fromHex("#37474F"),
		Accent = Color3.fromHex("#FF5252"),
		Neon = false,
	},
	{
		Id = "golden",
		Order = 4,
		NameKey = "Rod_golden",
		Price = 450000,
		Power = 370,
		Color = Color3.fromHex("#FFC107"),
		Accent = Color3.fromHex("#FFFFFF"),
		Neon = false,
	},
	{
		Id = "neon",
		Order = 5,
		NameKey = "Rod_neon",
		Price = 6000000,
		Power = 480,
		Color = Color3.fromHex("#E040FB"),
		Accent = Color3.fromHex("#00E5FF"),
		Neon = true,
	},
	{
		Id = "celestial",
		Order = 6,
		NameKey = "Rod_celestial",
		Price = 80000000,
		Power = 600,
		Color = Color3.fromHex("#FFF8E1"),
		Accent = Color3.fromHex("#FFC400"),
		Neon = true,
	},
}

-- Varas das zonas novas (cada uma alcança mais uma ou duas zonas). (id, preço, força, cor, detalhe, neon)
local MORE: { { any } } = {
	{ "coral", 1e9, 900, "#FF8A80", "#4DD0E1", false },
	{ "frost", 1.5e10, 1150, "#B3E5FC", "#FFFFFF", true },
	{ "solar", 2e11, 1450, "#FFB300", "#FF6D00", true },
	{ "phantom", 3e12, 1750, "#80CBC4", "#B2FF59", true },
	{ "spore", 4e13, 2100, "#E53935", "#FFFFFF", false },
	{ "sugar", 6e14, 2450, "#FF80AB", "#FFFFFF", false },
	{ "storm", 9e15, 2800, "#90CAF9", "#FFEB3B", true },
	{ "abyss", 1.3e17, 3150, "#1A237E", "#00E5FF", true },
	{ "prism", 2e18, 3450, "#E1BEE7", "#EA80FC", true },
	{ "galaxy", 3e19, 3700, "#311B92", "#FFD54F", true },
}
for _, entry in MORE do
	table.insert(List, {
		Id = entry[1],
		Order = #List + 1,
		NameKey = "Rod_" .. entry[1],
		Price = entry[2],
		Power = entry[3],
		Color = Color3.fromHex(entry[4]),
		Accent = Color3.fromHex(entry[5]),
		Neon = entry[6],
	})
end

local ById: { [string]: Rod } = {}
for _, rod in List do
	ById[rod.Id] = rod
end

local Rods = {
	List = List,
	ById = ById,
	DefaultId = "wooden",
	MaxLevel = 25,
	PowerPerLevel = 0.05,
}

function Rods.get(id: string): Rod?
	return ById[id]
end

-- Força da vara num nível.
function Rods.power(id: string, level: number): number
	local rod = ById[id] or ById[Rods.DefaultId]
	return math.floor(rod.Power * (1 + Rods.PowerPerLevel * math.clamp(level, 0, Rods.MaxLevel)))
end

-- Custo para subir do nível `level` para o próximo.
function Rods.upgradeCost(id: string, level: number): number
	local rod = ById[id] or ById[Rods.DefaultId]
	-- 25 níveis: crescimento menor que antes (1.55) para o nível máximo não ficar impossível
	return math.floor(math.max(50, rod.Price * 0.12) * 1.35 ^ level)
end

return Rods
