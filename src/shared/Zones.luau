--!strict
-- Áreas do mar. Não há portões: cada área é uma faixa de distância a partir das docas, e só chega lá
-- quem tem força (vara) suficiente para lançar a isca tão longe. Quanto mais longe, mais fortes os bichos.

export type Zone = {
	Id: string,
	Order: number,
	NameKey: string,
	EggNameKey: string,
	MinDistance: number, -- distância (studs) da ponta da doca onde a área começa
	MaxDistance: number,
	Difficulty: number, -- multiplica a agitação do ovo no minigame
	WaterColor: Color3,
	WaterNeon: boolean,
	EggColor: Color3,
	EggAccent: Color3,
	EggPattern: string, -- "spots" | "stripes" | "cracks" | "holo" | "celestial"
	EggScale: number,
	ThemeColor: Color3,
	IncomeScale: number,
}

local List: { Zone } = {
	{
		Id = "sakura",
		Order = 1,
		NameKey = "Zone_sakura",
		EggNameKey = "Egg_sakura",
		MinDistance = 0,
		MaxDistance = 110,
		Difficulty = 1.0,
		WaterColor = Color3.fromHex("#5FD3F7"),
		WaterNeon = false,
		EggColor = Color3.fromHex("#FF9EC7"),
		EggAccent = Color3.fromHex("#FFFFFF"),
		EggPattern = "spots",
		EggScale = 1,
		ThemeColor = Color3.fromHex("#FF6FB5"),
		IncomeScale = 1,
	},
	{
		Id = "bamboo",
		Order = 2,
		NameKey = "Zone_bamboo",
		EggNameKey = "Egg_bamboo",
		MinDistance = 110,
		MaxDistance = 230,
		Difficulty = 1.3,
		WaterColor = Color3.fromHex("#1FB5A3"),
		WaterNeon = false,
		EggColor = Color3.fromHex("#4CAF50"),
		EggAccent = Color3.fromHex("#1B5E20"),
		EggPattern = "stripes",
		EggScale = 1.35,
		ThemeColor = Color3.fromHex("#43A047"),
		IncomeScale = 10,
	},
	{
		Id = "volcano",
		Order = 3,
		NameKey = "Zone_volcano",
		EggNameKey = "Egg_volcano",
		MinDistance = 230,
		MaxDistance = 380,
		Difficulty = 1.65,
		WaterColor = Color3.fromHex("#C2410C"),
		WaterNeon = false,
		EggColor = Color3.fromHex("#B71C1C"),
		EggAccent = Color3.fromHex("#FF9100"),
		EggPattern = "cracks",
		EggScale = 1.7,
		ThemeColor = Color3.fromHex("#FF5722"),
		IncomeScale = 100,
	},
	{
		Id = "neon",
		Order = 4,
		NameKey = "Zone_neon",
		EggNameKey = "Egg_neon",
		MinDistance = 380,
		MaxDistance = 560,
		Difficulty = 2.0,
		WaterColor = Color3.fromHex("#5B2BD6"),
		WaterNeon = true,
		EggColor = Color3.fromHex("#00E5FF"),
		EggAccent = Color3.fromHex("#E040FB"),
		EggPattern = "holo",
		EggScale = 2.1,
		ThemeColor = Color3.fromHex("#B388FF"),
		IncomeScale = 1000,
	},
}

-- Zonas depois da Cidade Neon: cada uma mais longe, com ovos maiores, bichos 10x mais rendosos
-- e puxão um pouco mais difícil. (id, nome, início, fim, padrão do ovo, cor do ovo, detalhe, tema)
local MORE = {
	{ "coral", 560, 760, "spots", "#FF8A80", "#FFF3E0", "#FF6F61" },
	{ "ice", 760, 980, "stripes", "#BBDEFB", "#FFFFFF", "#81D4FA" },
	{ "desert", 980, 1220, "spots", "#FFD27F", "#B7791F", "#FFB74D" },
	{ "swamp", 1220, 1480, "cracks", "#4E6B3A", "#B2FF59", "#8BC34A" },
	{ "mushroom", 1480, 1760, "spots", "#E53935", "#FFFFFF", "#EF5350" },
	{ "candy", 1760, 2060, "stripes", "#FF80AB", "#FFFFFF", "#FF4081" },
	{ "sky", 2060, 2380, "stripes", "#E3F2FD", "#FFD54F", "#64B5F6" },
	{ "abyss", 2380, 2720, "holo", "#0D1B4C", "#00E5FF", "#3D5AFE" },
	{ "crystal", 2720, 3080, "holo", "#E1BEE7", "#EA80FC", "#CE93D8" },
	{ "cosmic", 3080, 3500, "celestial", "#1A0B3D", "#FFD54F", "#7C4DFF" },
}
for i, entry in MORE do
	local order = #List + 1
	table.insert(List, {
		Id = entry[1],
		Order = order,
		NameKey = "Zone_" .. entry[1],
		EggNameKey = "Egg_" .. entry[1],
		MinDistance = entry[2],
		MaxDistance = entry[3],
		Difficulty = 2.0 + i * 0.16,
		WaterColor = Color3.fromHex(entry[7]),
		WaterNeon = false,
		EggColor = Color3.fromHex(entry[5]),
		EggAccent = Color3.fromHex(entry[6]),
		EggPattern = entry[4],
		EggScale = 2.1 + i * 0.3,
		ThemeColor = Color3.fromHex(entry[7]),
		IncomeScale = 10 ^ (order - 1),
	})
end

local Event: Zone = {
	Id = "event",
	Order = 99,
	NameKey = "Zone_event",
	EggNameKey = "Egg_event",
	MinDistance = 30,
	MaxDistance = 100,
	Difficulty = 1.6,
	WaterColor = Color3.fromHex("#80DEEA"),
	WaterNeon = false,
	EggColor = Color3.fromHex("#FFFFFF"),
	EggAccent = Color3.fromHex("#FFC400"),
	EggPattern = "celestial",
	EggScale = 3,
	ThemeColor = Color3.fromHex("#FFD54F"),
	IncomeScale = 1,
}

local ById: { [string]: Zone } = {}
for _, zone in List do
	ById[zone.Id] = zone
end
ById[Event.Id] = Event

local DOCK_XS = { -105, -63, -21, 21, 63, 105 }

local Zones = {
	List = List,
	ById = ById,
	Event = Event,
	FirstId = "sakura",

	-- Geometria do litoral (usada pelo MapService, FishingService e cliente)
	WaterLevel = 0.9, -- altura da superfície do mar
	ShoreZ = -60, -- onde a areia encontra o mar (mar em Z menor)
	DockStartZ = -52, -- começo da doca (na areia)
	DockTipZ = -92, -- ponta da doca: distâncias são medidas a partir daqui (para -Z)
	DockWidth = 9,
	DockDeckY = 2.4, -- topo do deck
	DockXs = DOCK_XS,
	SeaHalfWidth = 1000,
	CanalHalfWidth = 60, -- o mar é um canal reto: água de -60 a 60 em X (= Models.Map.Layout.CanalHalfWidth)
	EggHalfWidth = 40, -- ovos boiam nesta faixa de X (meio do canal)
	CastLineZ = -86, -- linha amarela da doca: só lança quem passou dela (Z menor)
	SeaEndDistance = 3520, -- fim do mar (depois da última zona, a Galáxia)
	EventDistance = 65, -- Ovo Celestial: distância da ponta das docas, em X = 0
}

function Zones.get(id: string): Zone?
	return ById[id]
end

-- Distância (para dentro do mar) de um ponto, medida a partir da linha das pontas das docas.
function Zones.seaDistance(position: Vector3): number
	return Zones.DockTipZ - position.Z
end

-- Ponto do mar a uma distância d, na coordenada X informada.
function Zones.seaPoint(x: number, distance: number): Vector3
	return Vector3.new(x, Zones.WaterLevel, Zones.DockTipZ - distance)
end

-- Jogador em cima da doca e depois da linha amarela (onde pode lançar). tolerance = folga de lag.
function Zones.inCastArea(position: Vector3, tolerance: number?): boolean
	local t = tolerance or 0
	return position.Z <= Zones.CastLineZ + t
		and position.Z >= Zones.DockTipZ - 4 - t
		and math.abs(position.X) <= Zones.CanalHalfWidth + t
		and position.Y > Zones.DockDeckY - 1
		and position.Y < Zones.DockDeckY + 10
end

-- Área do mar correspondente a uma distância.
function Zones.forDistance(distance: number): Zone
	for i = #List, 1, -1 do
		if distance >= List[i].MinDistance then
			return List[i]
		end
	end
	return List[1]
end

return Zones
