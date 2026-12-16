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
		MaxDistance = 720,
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
	SeaHalfWidth = 700,
	EggHalfWidth = 170, -- ovos boiam nesta faixa de X (dentro do campo de visão das docas)
	SeaEndDistance = 760,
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
