--!strict
-- Varas de pescar. A vara NÃO muda o alcance (isso é a Força, do treino): ela multiplica a sorte dos
-- dados (Luck). Cada vara nova dá ~17% a mais de sorte que a anterior (x1 na de madeira, ~x10,5 na última).

export type Rod = {
	Id: string,
	Order: number,
	NameKey: string,
	Price: number,
	Luck: number, -- multiplica a sorte do lançamento (preenchido pela ordem da vara)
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
		Color = Color3.fromHex("#D7B98E"),
		Accent = Color3.fromHex("#5D4037"),
		Neon = false,
	},
	{
		Id = "fiberglass",
		Order = 2,
		NameKey = "Rod_fiberglass",
		Price = 2500,
		Color = Color3.fromHex("#4FC3F7"),
		Accent = Color3.fromHex("#263238"),
		Neon = false,
	},
	{
		Id = "carbon",
		Order = 3,
		NameKey = "Rod_carbon",
		Price = 35000,
		Color = Color3.fromHex("#37474F"),
		Accent = Color3.fromHex("#FF5252"),
		Neon = false,
	},
	{
		Id = "golden",
		Order = 4,
		NameKey = "Rod_golden",
		Price = 450000,
		Color = Color3.fromHex("#FFC107"),
		Accent = Color3.fromHex("#FFFFFF"),
		Neon = false,
	},
	{
		Id = "neon",
		Order = 5,
		NameKey = "Rod_neon",
		Price = 6000000,
		Color = Color3.fromHex("#E040FB"),
		Accent = Color3.fromHex("#00E5FF"),
		Neon = true,
	},
	{
		Id = "celestial",
		Order = 6,
		NameKey = "Rod_celestial",
		Price = 80000000,
		Color = Color3.fromHex("#FFF8E1"),
		Accent = Color3.fromHex("#FFC400"),
		Neon = true,
	},
}

-- Varas das zonas novas. (id, preço, força antiga (não usada), cor, detalhe, neon)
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
	table.insert(
		List,
		{
			Id = entry[1],
			Order = #List + 1,
			NameKey = "Rod_" .. entry[1],
			Price = entry[2],
			Color = Color3.fromHex(entry[4]),
			Accent = Color3.fromHex(entry[5]),
			Neon = entry[6],
		} :: any
	)
end
for _, rod in List do
	rod.Luck = math.floor(1.17 ^ (rod.Order - 1) * 100 + 0.5) / 100
end

local ById: { [string]: Rod } = {}
for _, rod in List do
	ById[rod.Id] = rod
end

local Rods = {
	List = List,
	ById = ById,
	DefaultId = "wooden",
}

function Rods.get(id: string): Rod?
	return ById[id]
end

-- Multiplicador de sorte da vara (1 se não existir).
function Rods.luck(id: string): number
	local rod = ById[id]
	return if rod then rod.Luck else 1
end

return Rods
