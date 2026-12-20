--!strict
-- Visual ultra-detalhado do Mapa do Mar (estilo Dark Pixel-Voxel) com os 14 mares ilustrados
-- de cima (margens em degraus, marcos voxel em miniatura, portais de área, água em 3 camadas,
-- Portal da Galáxia no topo, Doca com linha amarela embaixo, botões de salto rápido e inspetor).
-- Módulo de frontend desacoplado: o SeaMapController (backend) só chama Create, SetVisible,
-- Refresh, SelectZone e ScrollToZone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Factories.CharacterFactory)
local Characters = require(Shared.Characters)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Training = require(Shared.Training)
local Zones = require(Shared.Zones)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local SeaMapView = {}

export type Callbacks = {
	OnClose: () -> (),
	OnChooseZone: (zoneId: string) -> (),
	OnAuto: () -> (),
}

export type View = {
	Screen: ScreenGui,
	SetVisible: (self: View, visible: boolean) -> (),
	Refresh: (self: View, power: number, targetZone: Zones.Zone, isAuto: boolean) -> (),
	SelectZone: (self: View, zone: Zones.Zone, power: number, targetZone: Zones.Zone, isAuto: boolean) -> (),
	ScrollToZone: (self: View, zone: Zones.Zone) -> (),
	GetViewing: (self: View) -> Zones.Zone,
	Destroy: (self: View) -> (),
}

local END_PORTAL_LENGTH = 180
local DOCK_LENGTH = 200
local TOTAL_LENGTH = END_PORTAL_LENGTH + Zones.SeaEndDistance + DOCK_LENGTH
local CANVAS_SCALE = 11.2

local TARGET_COLOR = Color3.fromHex("#FFE066")
local REACH_COLOR = Color3.fromHex("#FF5A2E")
local SELECT_COLOR = Color3.fromHex("#FFFFFF")

type ZonePalette = {
	hill: Color3,
	plateau: Color3,
	beach: Color3,
	waterDeep: Color3,
	waterMid: Color3,
	waterLight: Color3,
	foam: Color3,
	accent: Color3,
}

local PALETTES: { [string]: ZonePalette } = {
	sakura = {
		hill = Color3.fromHex("#4F8A47"),
		plateau = Color3.fromHex("#73B85A"),
		beach = Color3.fromHex("#E8CC8C"),
		waterDeep = Color3.fromHex("#2EA9DE"),
		waterMid = Color3.fromHex("#4DC3EE"),
		waterLight = Color3.fromHex("#7BD8F8"),
		foam = Color3.fromHex("#E8F9FF"),
		accent = Color3.fromHex("#FF7EB6"),
	},
	bamboo = {
		hill = Color3.fromHex("#1F5C35"),
		plateau = Color3.fromHex("#348C4E"),
		beach = Color3.fromHex("#9EBA76"),
		waterDeep = Color3.fromHex("#128379"),
		waterMid = Color3.fromHex("#1DA899"),
		waterLight = Color3.fromHex("#3EC7B7"),
		foam = Color3.fromHex("#C8FAF2"),
		accent = Color3.fromHex("#66BB6A"),
	},
	volcano = {
		hill = Color3.fromHex("#24191B"),
		plateau = Color3.fromHex("#3C2729"),
		beach = Color3.fromHex("#5C3629"),
		waterDeep = Color3.fromHex("#8F2608"),
		waterMid = Color3.fromHex("#C2410C"),
		waterLight = Color3.fromHex("#EA580C"),
		foam = Color3.fromHex("#FDBA74"),
		accent = Color3.fromHex("#FF6D00"),
	},
	neon = {
		hill = Color3.fromHex("#140E2E"),
		plateau = Color3.fromHex("#251952"),
		beach = Color3.fromHex("#3E297A"),
		waterDeep = Color3.fromHex("#3B1696"),
		waterMid = Color3.fromHex("#5B2BD6"),
		waterLight = Color3.fromHex("#7C4DFF"),
		foam = Color3.fromHex("#00E5FF"),
		accent = Color3.fromHex("#E040FB"),
	},
	coral = {
		hill = Color3.fromHex("#C86D51"),
		plateau = Color3.fromHex("#F09D78"),
		beach = Color3.fromHex("#FFE0B2"),
		waterDeep = Color3.fromHex("#0D8FA8"),
		waterMid = Color3.fromHex("#1FB6CC"),
		waterLight = Color3.fromHex("#57D4E3"),
		foam = Color3.fromHex("#FFE5EC"),
		accent = Color3.fromHex("#FF6F61"),
	},
	ice = {
		hill = Color3.fromHex("#72A9CE"),
		plateau = Color3.fromHex("#B3DBFA"),
		beach = Color3.fromHex("#E3F2FD"),
		waterDeep = Color3.fromHex("#1A6EA8"),
		waterMid = Color3.fromHex("#2D92D4"),
		waterLight = Color3.fromHex("#63B8EE"),
		foam = Color3.fromHex("#FFFFFF"),
		accent = Color3.fromHex("#81D4FA"),
	},
	desert = {
		hill = Color3.fromHex("#B67B35"),
		plateau = Color3.fromHex("#DCA24E"),
		beach = Color3.fromHex("#F5CA7A"),
		waterDeep = Color3.fromHex("#1B8A99"),
		waterMid = Color3.fromHex("#2EABBA"),
		waterLight = Color3.fromHex("#5AC7D4"),
		foam = Color3.fromHex("#FFF3D1"),
		accent = Color3.fromHex("#FFB74D"),
	},
	swamp = {
		hill = Color3.fromHex("#23331F"),
		plateau = Color3.fromHex("#38522E"),
		beach = Color3.fromHex("#4F693A"),
		waterDeep = Color3.fromHex("#2C4724"),
		waterMid = Color3.fromHex("#426932"),
		waterLight = Color3.fromHex("#5B8A3F"),
		foam = Color3.fromHex("#B2FF59"),
		accent = Color3.fromHex("#9CCC65"),
	},
	mushroom = {
		hill = Color3.fromHex("#3A214A"),
		plateau = Color3.fromHex("#5C3573"),
		beach = Color3.fromHex("#7D4E91"),
		waterDeep = Color3.fromHex("#6E2258"),
		waterMid = Color3.fromHex("#9E3372"),
		waterLight = Color3.fromHex("#C95290"),
		foam = Color3.fromHex("#FFD1E8"),
		accent = Color3.fromHex("#EF5350"),
	},
	candy = {
		hill = Color3.fromHex("#D4578C"),
		plateau = Color3.fromHex("#FF85B8"),
		beach = Color3.fromHex("#FFC2DC"),
		waterDeep = Color3.fromHex("#E84A94"),
		waterMid = Color3.fromHex("#FF6FB5"),
		waterLight = Color3.fromHex("#FF9ECE"),
		foam = Color3.fromHex("#FFF5FA"),
		accent = Color3.fromHex("#FF4081"),
	},
	sky = {
		hill = Color3.fromHex("#93C5FD"),
		plateau = Color3.fromHex("#DBEAFE"),
		beach = Color3.fromHex("#F8FAFC"),
		waterDeep = Color3.fromHex("#2E8BE8"),
		waterMid = Color3.fromHex("#54A8FA"),
		waterLight = Color3.fromHex("#8CC8FF"),
		foam = Color3.fromHex("#FFFFFF"),
		accent = Color3.fromHex("#FFD54F"),
	},
	abyss = {
		hill = Color3.fromHex("#090E29"),
		plateau = Color3.fromHex("#111D4A"),
		beach = Color3.fromHex("#1B2E70"),
		waterDeep = Color3.fromHex("#081038"),
		waterMid = Color3.fromHex("#122266"),
		waterLight = Color3.fromHex("#1F3894"),
		foam = Color3.fromHex("#00E5FF"),
		accent = Color3.fromHex("#00E5FF"),
	},
	crystal = {
		hill = Color3.fromHex("#391957"),
		plateau = Color3.fromHex("#5E2D8A"),
		beach = Color3.fromHex("#834AB5"),
		waterDeep = Color3.fromHex("#5C2594"),
		waterMid = Color3.fromHex("#803AC2"),
		waterLight = Color3.fromHex("#A861E6"),
		foam = Color3.fromHex("#F5D0FE"),
		accent = Color3.fromHex("#EA80FC"),
	},
	cosmic = {
		hill = Color3.fromHex("#0E0824"),
		plateau = Color3.fromHex("#1E1247"),
		beach = Color3.fromHex("#321F6E"),
		waterDeep = Color3.fromHex("#120933"),
		waterMid = Color3.fromHex("#271366"),
		waterLight = Color3.fromHex("#45239E"),
		foam = Color3.fromHex("#FFE066"),
		accent = Color3.fromHex("#B388FF"),
	},
}

-- Posição vertical (0 = topo do portal galáctico, 1 = fundo da doca) de uma distância do mar.
local function yOf(distance: number): number
	return (END_PORTAL_LENGTH + (Zones.SeaEndDistance - distance)) / TOTAL_LENGTH
end

local function zoneEnd(zone: Zones.Zone): number
	return if zone.Order == #Zones.List then Zones.SeaEndDistance else zone.MaxDistance
end

local function rect(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	z: number?,
	transparency: number?
): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency or 0
	f.ZIndex = z or 2
	f.Parent = parent
	return f
end

local function getIndexSafe(): { [string]: boolean }
	local ok, data = pcall(function()
		return DataController:Get("Index")
	end)
	if ok and type(data) == "table" then
		return data :: { [string]: boolean }
	end
	return {}
end

-- Decorações procedurais vistas de cima exclusivas de cada uma das 14 zonas
local function decorateZone(band: GuiObject, zoneId: string, pal: ZonePalette)
	-- Ondas horizontais voxel na água + espuma nas bordas do canal
	for i = 1, 4 do
		local wy = 0.14 + (i - 1) * 0.22
		local wx = if i % 2 == 0 then 0.32 else 0.44
		rect(band, wx, wy, 0.22, 0.022, pal.foam, 2, 0.52)
	end
	rect(band, 0.24, 0, 0.012, 1, pal.foam, 2, 0.35)
	rect(band, 0.748, 0, 0.012, 1, pal.foam, 2, 0.35)

	if zoneId == "sakura" then
		-- Esquerda: Portal Torii vermelho visto de cima + cerejeiras
		rect(band, 0.09, 0.22, 0.11, 0.09, Color3.fromHex("#D92B2B"), 3)
		rect(band, 0.08, 0.24, 0.13, 0.03, Color3.fromHex("#1F2937"), 4)
		rect(band, 0.1, 0.56, 0.08, 0.18, Color3.fromHex("#FF9EC7"), 3)
		rect(band, 0.12, 0.6, 0.04, 0.08, Color3.fromHex("#FF6FB5"), 4)
		-- Direita: Bosque de cerejeiras + lanterna de pedra
		rect(band, 0.81, 0.16, 0.09, 0.22, Color3.fromHex("#FF9EC7"), 3)
		rect(band, 0.83, 0.2, 0.05, 0.12, Color3.fromHex("#FFD1E6"), 4)
		rect(band, 0.8, 0.55, 0.1, 0.24, Color3.fromHex("#FF7EB6"), 3)
		rect(band, 0.83, 0.61, 0.04, 0.08, Color3.fromHex("#FFF0F6"), 4)
		-- Pétalas boiando no canal
		rect(band, 0.31, 0.32, 0.02, 0.03, Color3.fromHex("#FFB3D9"), 3)
		rect(band, 0.66, 0.68, 0.02, 0.03, Color3.fromHex("#FFB3D9"), 3)
	elseif zoneId == "bamboo" then
		-- Esquerda: Pagode de Jade em camadas
		rect(band, 0.09, 0.25, 0.11, 0.28, Color3.fromHex("#1B5E20"), 3)
		rect(band, 0.105, 0.29, 0.08, 0.2, Color3.fromHex("#43A047"), 4)
		rect(band, 0.13, 0.35, 0.03, 0.08, Color3.fromHex("#FFD54F"), 5)
		-- Direita: Moitas de bambu + vitórias-régias na água
		for i = 0, 2 do
			local by = 0.16 + i * 0.26
			rect(band, 0.81 + (i % 2) * 0.03, by, 0.06, 0.14, Color3.fromHex("#66BB6A"), 3)
			rect(band, 0.825 + (i % 2) * 0.03, by + 0.03, 0.03, 0.06, Color3.fromHex("#A5D6A7"), 4)
		end
		rect(band, 0.28, 0.42, 0.04, 0.06, Color3.fromHex("#4CAF50"), 3)
		rect(band, 0.67, 0.22, 0.04, 0.06, Color3.fromHex("#4CAF50"), 3)
	elseif zoneId == "volcano" then
		-- Esquerda: Cratera vulcânica em degraus com lava brilhante
		rect(band, 0.07, 0.22, 0.13, 0.34, Color3.fromHex("#1A1214"), 3)
		rect(band, 0.09, 0.28, 0.09, 0.22, Color3.fromHex("#FF5722"), 4)
		rect(band, 0.11, 0.33, 0.05, 0.12, Color3.fromHex("#FFD54F"), 5)
		-- Direita: Rio de lava descendo + rochas negras
		rect(band, 0.88, 0.14, 0.06, 0.12, Color3.fromHex("#FF6D00"), 3)
		rect(band, 0.83, 0.24, 0.07, 0.14, Color3.fromHex("#FF6D00"), 3)
		rect(band, 0.78, 0.36, 0.07, 0.12, Color3.fromHex("#FF9100"), 3)
		rect(band, 0.82, 0.62, 0.09, 0.18, Color3.fromHex("#1F1416"), 3)
		-- Brasas na água
		rect(band, 0.33, 0.28, 0.025, 0.03, Color3.fromHex("#FFAB40"), 3)
		rect(band, 0.65, 0.66, 0.025, 0.03, Color3.fromHex("#FFAB40"), 3)
	elseif zoneId == "neon" then
		-- Esquerda e Direita: Torres cyberpunk com telhados neon ciano e magenta
		rect(band, 0.09, 0.18, 0.1, 0.24, Color3.fromHex("#120A2A"), 3)
		rect(band, 0.1, 0.21, 0.08, 0.18, Color3.fromHex("#00E5FF"), 4)
		rect(band, 0.115, 0.25, 0.05, 0.1, Color3.fromHex("#1E1247"), 5)
		rect(band, 0.09, 0.56, 0.1, 0.2, Color3.fromHex("#E040FB"), 3)
		rect(band, 0.81, 0.22, 0.1, 0.22, Color3.fromHex("#E040FB"), 3)
		rect(band, 0.825, 0.26, 0.07, 0.14, Color3.fromHex("#160D33"), 4)
		rect(band, 0.81, 0.58, 0.1, 0.22, Color3.fromHex("#00E5FF"), 3)
		-- Grade holográfica sutil no canal
		rect(band, 0.38, 0, 0.01, 1, Color3.fromHex("#00E5FF"), 2, 0.68)
		rect(band, 0.61, 0, 0.01, 1, Color3.fromHex("#E040FB"), 2, 0.68)
	elseif zoneId == "coral" then
		-- Esquerda: Concha gigante com pérola + corais vibrantes
		rect(band, 0.09, 0.24, 0.1, 0.22, Color3.fromHex("#FF8A80"), 3)
		rect(band, 0.115, 0.3, 0.05, 0.1, Color3.fromHex("#FFFFFF"), 4)
		rect(band, 0.1, 0.58, 0.08, 0.16, Color3.fromHex("#FFD54F"), 3)
		-- Direita: Recife de corais roxo/rosa/laranja
		rect(band, 0.81, 0.18, 0.09, 0.18, Color3.fromHex("#FF5252"), 3)
		rect(band, 0.83, 0.44, 0.08, 0.16, Color3.fromHex("#CE93D8"), 3)
		rect(band, 0.8, 0.68, 0.09, 0.15, Color3.fromHex("#FFAB40"), 3)
		-- Bancos de areia rasos na água
		rect(band, 0.27, 0.5, 0.06, 0.12, Color3.fromHex("#80DEEA"), 2, 0.35)
		rect(band, 0.67, 0.25, 0.06, 0.12, Color3.fromHex("#80DEEA"), 2, 0.35)
	elseif zoneId == "ice" then
		-- Esquerda: Castelo de Gelo com torres cristalinas
		rect(band, 0.08, 0.2, 0.12, 0.34, Color3.fromHex("#4FC3F7"), 3)
		rect(band, 0.1, 0.25, 0.08, 0.24, Color3.fromHex("#E1F5FE"), 4)
		rect(band, 0.08, 0.2, 0.035, 0.07, Color3.fromHex("#0288D1"), 5)
		rect(band, 0.165, 0.47, 0.035, 0.07, Color3.fromHex("#0288D1"), 5)
		-- Direita: Pinheiros nevados + blocos de gelo boiando
		rect(band, 0.82, 0.22, 0.08, 0.18, Color3.fromHex("#2E7D32"), 3)
		rect(band, 0.835, 0.26, 0.05, 0.1, Color3.fromHex("#FFFFFF"), 4)
		rect(band, 0.81, 0.56, 0.09, 0.2, Color3.fromHex("#FFFFFF"), 3)
		rect(band, 0.29, 0.22, 0.07, 0.08, Color3.fromHex("#E1F5FE"), 3)
		rect(band, 0.65, 0.64, 0.07, 0.09, Color3.fromHex("#E1F5FE"), 3)
	elseif zoneId == "desert" then
		-- Esquerda: Pirâmide em degraus dourados
		rect(band, 0.08, 0.2, 0.12, 0.34, Color3.fromHex("#C68A32"), 3)
		rect(band, 0.1, 0.25, 0.08, 0.24, Color3.fromHex("#E6AE4C"), 4)
		rect(band, 0.12, 0.31, 0.04, 0.12, Color3.fromHex("#FFE082"), 5)
		-- Direita: Oásis turquesa + palmeira e cactos
		rect(band, 0.8, 0.26, 0.1, 0.24, Color3.fromHex("#26C6DA"), 3)
		rect(band, 0.87, 0.2, 0.06, 0.12, Color3.fromHex("#43A047"), 4)
		rect(band, 0.82, 0.64, 0.04, 0.12, Color3.fromHex("#2E7D32"), 3)
		rect(band, 0.88, 0.68, 0.04, 0.1, Color3.fromHex("#2E7D32"), 3)
	elseif zoneId == "swamp" then
		-- Esquerda: Cabana de palafita com musgo
		rect(band, 0.09, 0.24, 0.11, 0.26, Color3.fromHex("#5D4037"), 3)
		rect(band, 0.1, 0.28, 0.09, 0.18, Color3.fromHex("#689F38"), 4)
		rect(band, 0.12, 0.62, 0.07, 0.14, Color3.fromHex("#B2FF59"), 3, 0.25)
		-- Direita: Salgueiros escuros + bolhas neon tóxicas no canal
		rect(band, 0.8, 0.18, 0.1, 0.24, Color3.fromHex("#33691E"), 3)
		rect(band, 0.81, 0.56, 0.09, 0.22, Color3.fromHex("#558B2F"), 3)
		rect(band, 0.3, 0.35, 0.03, 0.04, Color3.fromHex("#B2FF59"), 3)
		rect(band, 0.66, 0.58, 0.035, 0.045, Color3.fromHex("#B2FF59"), 3)
	elseif zoneId == "mushroom" then
		-- Esquerda: Cogumelo gigante vermelho com bolinhas brancas
		rect(band, 0.08, 0.22, 0.12, 0.32, Color3.fromHex("#E53935"), 3)
		rect(band, 0.1, 0.26, 0.03, 0.06, Color3.fromHex("#FFFFFF"), 4)
		rect(band, 0.15, 0.38, 0.03, 0.06, Color3.fromHex("#FFFFFF"), 4)
		rect(band, 0.11, 0.64, 0.07, 0.14, Color3.fromHex("#FF9800"), 3)
		-- Direita: Cogumelos roxos brilhantes + esporos no canal
		rect(band, 0.8, 0.2, 0.1, 0.22, Color3.fromHex("#AB47BC"), 3)
		rect(band, 0.83, 0.26, 0.04, 0.08, Color3.fromHex("#F3E5F5"), 4)
		rect(band, 0.81, 0.56, 0.09, 0.22, Color3.fromHex("#EC407A"), 3)
		rect(band, 0.32, 0.64, 0.025, 0.03, Color3.fromHex("#FFEB3B"), 3)
		rect(band, 0.65, 0.26, 0.025, 0.03, Color3.fromHex("#FFEB3B"), 3)
	elseif zoneId == "candy" then
		-- Esquerda: Castelo de Doces rosa e creme
		rect(band, 0.08, 0.2, 0.12, 0.34, Color3.fromHex("#FF4081"), 3)
		rect(band, 0.1, 0.25, 0.08, 0.24, Color3.fromHex("#FFF0F5"), 4)
		rect(band, 0.12, 0.31, 0.04, 0.12, Color3.fromHex("#40C4FF"), 5)
		-- Direita: Pirulitos espirais + balas coloridas
		rect(band, 0.81, 0.18, 0.09, 0.18, Color3.fromHex("#FFEB3B"), 3)
		rect(band, 0.83, 0.22, 0.05, 0.1, Color3.fromHex("#FF4081"), 4)
		rect(band, 0.81, 0.52, 0.09, 0.18, Color3.fromHex("#69F0AE"), 3)
		rect(band, 0.83, 0.56, 0.05, 0.1, Color3.fromHex("#FFFFFF"), 4)
	elseif zoneId == "sky" then
		-- Esquerda: Templo do Sol dourado sobre nuvens brancas
		rect(band, 0.08, 0.22, 0.12, 0.32, Color3.fromHex("#FFFFFF"), 3)
		rect(band, 0.1, 0.27, 0.08, 0.22, Color3.fromHex("#FFD54F"), 4)
		rect(band, 0.12, 0.33, 0.04, 0.1, Color3.fromHex("#FFF8E1"), 5)
		-- Direita: Ilhas de nuvem fofas + raios dourados
		rect(band, 0.8, 0.16, 0.11, 0.22, Color3.fromHex("#FFFFFF"), 3)
		rect(band, 0.81, 0.54, 0.1, 0.24, Color3.fromHex("#FFFFFF"), 3)
		rect(band, 0.28, 0.44, 0.06, 0.07, Color3.fromHex("#FFFFFF"), 3, 0.25)
		rect(band, 0.65, 0.22, 0.06, 0.07, Color3.fromHex("#FFFFFF"), 3, 0.25)
	elseif zoneId == "abyss" then
		-- Esquerda: Ruínas submersas de Atlântida + orbe ciano
		rect(band, 0.09, 0.22, 0.11, 0.3, Color3.fromHex("#1E3A8A"), 3)
		rect(band, 0.11, 0.28, 0.07, 0.18, Color3.fromHex("#0F172A"), 4)
		rect(band, 0.125, 0.33, 0.04, 0.08, Color3.fromHex("#00E5FF"), 5)
		-- Direita: Fendas bioluminescentes ciano na trincheira
		rect(band, 0.82, 0.2, 0.03, 0.55, Color3.fromHex("#00E5FF"), 3)
		rect(band, 0.86, 0.32, 0.03, 0.38, Color3.fromHex("#38BDF8"), 3)
		rect(band, 0.31, 0.52, 0.04, 0.08, Color3.fromHex("#00E5FF"), 3, 0.2)
		rect(band, 0.65, 0.28, 0.04, 0.08, Color3.fromHex("#00E5FF"), 3, 0.2)
	elseif zoneId == "crystal" then
		-- Esquerda: Geodo de ametista gigante com brilho branco
		rect(band, 0.08, 0.2, 0.12, 0.34, Color3.fromHex("#9C27B0"), 3)
		rect(band, 0.1, 0.25, 0.08, 0.22, Color3.fromHex("#EA80FC"), 4)
		rect(band, 0.12, 0.3, 0.04, 0.1, Color3.fromHex("#FFFFFF"), 5)
		-- Direita: Torres de prisma ciano e magenta
		rect(band, 0.81, 0.18, 0.08, 0.18, Color3.fromHex("#E040FB"), 3)
		rect(band, 0.83, 0.44, 0.08, 0.18, Color3.fromHex("#40C4FF"), 3)
		rect(band, 0.8, 0.68, 0.09, 0.16, Color3.fromHex("#CE93D8"), 3)
	elseif zoneId == "cosmic" then
		-- Esquerda: Observatório de Saturno com anéis dourados
		rect(band, 0.07, 0.3, 0.15, 0.07, Color3.fromHex("#FFD54F"), 4)
		rect(band, 0.1, 0.22, 0.09, 0.24, Color3.fromHex("#7C4DFF"), 3)
		rect(band, 0.12, 0.28, 0.05, 0.12, Color3.fromHex("#00E5FF"), 5)
		-- Direita: Crateras lunares + estrelas brilhantes no mar cósmico
		rect(band, 0.81, 0.18, 0.09, 0.2, Color3.fromHex("#4527A0"), 3)
		rect(band, 0.83, 0.22, 0.05, 0.12, Color3.fromHex("#1A0B3D"), 4)
		rect(band, 0.81, 0.56, 0.09, 0.2, Color3.fromHex("#311B92"), 3)
		rect(band, 0.3, 0.2, 0.02, 0.025, Color3.fromHex("#FFE066"), 3)
		rect(band, 0.67, 0.38, 0.02, 0.025, Color3.fromHex("#00E5FF"), 3)
		rect(band, 0.34, 0.72, 0.02, 0.025, Color3.fromHex("#FFFFFF"), 3)
		rect(band, 0.64, 0.78, 0.02, 0.025, Color3.fromHex("#FFE066"), 3)
	end
end

function SeaMapView.Create(parent: Instance, callbacks: Callbacks): View
	local T = Localization.T

	local screen = Instance.new("ScreenGui")
	screen.Name = "SeaMapGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 8
	screen.Parent = parent

	local overlay = Instance.new("Frame")
	overlay.Name = "SeaMapOverlay"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromHex("#0B0F1E")
	overlay.BackgroundTransparency = 0.14
	overlay.BorderSizePixel = 0
	overlay.Visible = false
	overlay.Parent = screen
	Theme.pixelBackdropGrid(overlay)

	---------------------------------------------------------------------
	-- Barra de topo (título + força atual + botões de salto rápido + fechar)
	---------------------------------------------------------------------
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromScale(0.02, 0.018)
	header.Size = UDim2.fromScale(0.96, 0.075)
	header.BackgroundColor3 = Theme.Panel
	header.BorderSizePixel = 0
	header.ZIndex = 4
	header.Parent = overlay
	Theme.pixelCorner(header, 2)
	Theme.stroke(header, 3, Theme.Stroke)
	Theme.pixelBevel(header, Theme.Panel, 3)

	local mapIcon = PixelIcons.Create("map")
	if mapIcon then
		mapIcon.AnchorPoint = Vector2.new(0, 0.5)
		mapIcon.Position = UDim2.fromScale(0.012, 0.5)
		mapIcon.Size = UDim2.fromScale(0.7, 0.7)
		mapIcon.ZIndex = 6
		mapIcon.Parent = header
	end

	local titleLbl = Components.Label({
		Name = "Title",
		Text = T("SeaMap_Title"),
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.24, 0.8),
		Position = UDim2.fromScale(0.055, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 30,
		Parent = header,
	})
	titleLbl.ZIndex = 6

	-- Pílula da força atual
	local powerBox = Instance.new("Frame")
	powerBox.Name = "PowerBadge"
	powerBox.BackgroundColor3 = Theme.PanelDeep
	powerBox.BorderSizePixel = 0
	powerBox.AnchorPoint = Vector2.new(0, 0.5)
	powerBox.Position = UDim2.fromScale(0.305, 0.5)
	powerBox.Size = UDim2.fromScale(0.15, 0.7)
	powerBox.ZIndex = 6
	powerBox.Parent = header
	Theme.pixelCorner(powerBox, 2)
	Theme.stroke(powerBox, 2, Color3.fromHex("#38BDF8"))

	local boltArt = PixelIcons.Create("bolt")
	if boltArt then
		boltArt.AnchorPoint = Vector2.new(0, 0.5)
		boltArt.Position = UDim2.fromScale(0.06, 0.5)
		boltArt.Size = UDim2.fromScale(0.68, 0.68)
		boltArt.ZIndex = 7
		boltArt.Parent = powerBox
	end
	local headerPowerLabel = Components.Label({
		Name = "PowerValue",
		Text = "0",
		Font = Theme.TitleFont,
		Color = Color3.fromHex("#7DD3FC"),
		Size = UDim2.fromScale(0.7, 0.82),
		Position = UDim2.fromScale(0.26, 0.09),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 20,
		Parent = powerBox,
	})
	headerPowerLabel.ZIndex = 7

	-- Estado interno
	local viewing: Zones.Zone = Zones.List[1]
	local lastPower = 0
	local lastTarget: Zones.Zone = Zones.List[1]
	local lastAuto = true

	-- Botões de salto rápido (Doca / Alvo / Galáxia)
	local mapScroll: ScrollingFrame
	local function scrollToNormalized(normY: number)
		local canvas = mapScroll.AbsoluteCanvasSize.Y
		local win = mapScroll.AbsoluteWindowSize.Y
		local y = normY * canvas - win * 0.5
		mapScroll.CanvasPosition = Vector2.new(0, math.clamp(y, 0, math.max(0, canvas - win)))
	end

	local jumpDock = Components.Button("⚓ " .. T("SeaMap_JumpDock"), Color3.fromHex("#8D5A2B"), function()
		scrollToNormalized(1)
	end)
	jumpDock.AnchorPoint = Vector2.new(0, 0.5)
	jumpDock.Position = UDim2.fromScale(0.475, 0.5)
	jumpDock.Size = UDim2.fromScale(0.108, 0.72)
	jumpDock.ZIndex = 6
	jumpDock.Parent = header

	local jumpTarget = Components.Button(
		"🎯 " .. T("SeaMap_JumpTarget"),
		Color3.fromHex("#D97706"),
		function()
			local mid = (yOf(lastTarget.MinDistance) + yOf(zoneEnd(lastTarget))) * 0.5
			scrollToNormalized(mid)
		end
	)
	jumpTarget.AnchorPoint = Vector2.new(0, 0.5)
	jumpTarget.Position = UDim2.fromScale(0.593, 0.5)
	jumpTarget.Size = UDim2.fromScale(0.108, 0.72)
	jumpTarget.ZIndex = 6
	jumpTarget.Parent = header

	local jumpEnd = Components.Button("✦ " .. T("SeaMap_JumpEnd"), Color3.fromHex("#7C4DFF"), function()
		scrollToNormalized(0)
	end)
	jumpEnd.AnchorPoint = Vector2.new(0, 0.5)
	jumpEnd.Position = UDim2.fromScale(0.711, 0.5)
	jumpEnd.Size = UDim2.fromScale(0.122, 0.72)
	jumpEnd.ZIndex = 6
	jumpEnd.Parent = header

	local closeButton = Components.Button(T("SeaMap_Close"), Theme.Error, function()
		callbacks.OnClose()
	end)
	closeButton.AnchorPoint = Vector2.new(1, 0.5)
	closeButton.Position = UDim2.fromScale(0.99, 0.5)
	closeButton.Size = UDim2.fromScale(0.135, 0.74)
	closeButton.ZIndex = 6
	closeButton.Parent = header

	---------------------------------------------------------------------
	-- Mapa do canal ilustrado (esquerda)
	---------------------------------------------------------------------
	local mapFrame = Instance.new("Frame")
	mapFrame.Name = "MapFrame"
	mapFrame.Position = UDim2.fromScale(0.02, 0.108)
	mapFrame.Size = UDim2.fromScale(0.54, 0.87)
	mapFrame.BackgroundColor3 = Theme.PanelDeep
	mapFrame.BorderSizePixel = 0
	mapFrame.ZIndex = 3
	mapFrame.Parent = overlay
	Theme.pixelCorner(mapFrame, 3)
	Theme.stroke(mapFrame, 3.5, Theme.Stroke)

	mapScroll = Instance.new("ScrollingFrame")
	mapScroll.Name = "MapScroll"
	mapScroll.Position = UDim2.fromOffset(4, 4)
	mapScroll.Size = UDim2.new(1, -8, 1, -8)
	mapScroll.BackgroundColor3 = Theme.PanelDeep
	mapScroll.BorderSizePixel = 0
	mapScroll.CanvasSize = UDim2.fromScale(0, CANVAS_SCALE)
	mapScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	mapScroll.ScrollBarThickness = 10
	mapScroll.ScrollBarImageColor3 = Theme.Coins
	mapScroll.ClipsDescendants = true
	mapScroll.ZIndex = 4
	mapScroll.Parent = mapFrame

	-- Topo: Portal do Fim do Canal (CanalEnd)
	local endPortal = Instance.new("Frame")
	endPortal.Name = "CanalEnd"
	endPortal.BorderSizePixel = 0
	endPortal.Position = UDim2.fromScale(0, 0)
	endPortal.Size = UDim2.fromScale(1, yOf(Zones.SeaEndDistance))
	endPortal.BackgroundColor3 = Color3.fromHex("#080517")
	endPortal.ZIndex = 2
	endPortal.Parent = mapScroll
	-- Mini vulcão (esquerda) e torres neon (direita) fechando o horizonte
	rect(endPortal, 0, 0, 0.24, 1, Color3.fromHex("#1A0F24"), 2)
	rect(endPortal, 0.04, 0.25, 0.14, 0.45, Color3.fromHex("#361B1D"), 3)
	rect(endPortal, 0.08, 0.38, 0.06, 0.18, Color3.fromHex("#FF6D00"), 4)
	rect(endPortal, 0.76, 0, 0.24, 1, Color3.fromHex("#120C2E"), 2)
	rect(endPortal, 0.8, 0.24, 0.07, 0.46, Color3.fromHex("#00E5FF"), 3)
	rect(endPortal, 0.89, 0.34, 0.07, 0.36, Color3.fromHex("#E040FB"), 3)
	-- Anel do Portal Galáctico no centro
	rect(endPortal, 0.38, 0.2, 0.24, 0.56, Color3.fromHex("#7C4DFF"), 3)
	rect(endPortal, 0.41, 0.28, 0.18, 0.4, Color3.fromHex("#00E5FF"), 4)
	rect(endPortal, 0.44, 0.36, 0.12, 0.24, Color3.fromHex("#FFFFFF"), 5)
	local endLabel = Components.Label({
		Text = T("SeaMap_EndPortal"),
		Font = Theme.TitleFont,
		Color = TARGET_COLOR,
		Size = UDim2.fromScale(0.76, 0.3),
		Position = UDim2.fromScale(0.12, 0.66),
		MaxSize = 20,
		Parent = endPortal,
	})
	endLabel.ZIndex = 6

	-- Base: Praia com palmeiras + Doca de tábuas com Linha Amarela
	local dockTop = yOf(0)
	local dock = Instance.new("Frame")
	dock.Name = "Dock"
	dock.BorderSizePixel = 0
	dock.Position = UDim2.fromScale(0, dockTop)
	dock.Size = UDim2.fromScale(1, 1 - dockTop)
	dock.BackgroundColor3 = Color3.fromHex("#E6C682")
	dock.ZIndex = 2
	dock.Parent = mapScroll
	-- Grama da ilha inicial no extremo inferior + palmeiras nas laterais
	rect(dock, 0, 0.52, 1, 0.48, Color3.fromHex("#64B554"), 2)
	rect(dock, 0.06, 0.18, 0.1, 0.28, Color3.fromHex("#3FA34D"), 3)
	rect(dock, 0.09, 0.26, 0.04, 0.1, Color3.fromHex("#8D5B3E"), 4)
	rect(dock, 0.84, 0.18, 0.1, 0.28, Color3.fromHex("#3FA34D"), 3)
	rect(dock, 0.87, 0.26, 0.04, 0.1, Color3.fromHex("#8D5B3E"), 4)
	-- Deck largo da doca de madeira com tábuas listradas
	rect(dock, 0.23, 0, 0.54, 0.72, Color3.fromHex("#8D5A2B"), 3)
	for p = 0, 5 do
		rect(dock, 0.24, 0.08 + p * 0.1, 0.52, 0.04, Color3.fromHex("#A8713E"), 4)
	end
	-- Linha Amarela obrigatória na ponta da doca + 4 lanternas
	rect(dock, 0.23, 0.03, 0.54, 0.065, TARGET_COLOR, 5)
	for _, lx in { 0.25, 0.41, 0.57, 0.73 } do
		rect(dock, lx, 0.14, 0.024, 0.08, Color3.fromHex("#FFF59D"), 6)
	end
	local dockBadge = Instance.new("Frame")
	dockBadge.BackgroundColor3 = Theme.PanelDeep
	dockBadge.BorderSizePixel = 0
	dockBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	dockBadge.Position = UDim2.fromScale(0.5, 0.46)
	dockBadge.Size = UDim2.fromScale(0.38, 0.34)
	dockBadge.ZIndex = 6
	dockBadge.Parent = dock
	Theme.pixelCorner(dockBadge, 2)
	Theme.stroke(dockBadge, 2, TARGET_COLOR)
	local dockLabel = Components.Label({
		Text = T("SeaMap_Dock"),
		Font = Theme.TitleFont,
		Color = TARGET_COLOR,
		Size = UDim2.fromScale(0.92, 0.85),
		Position = UDim2.fromScale(0.04, 0.075),
		MaxSize = 22,
		Parent = dockBadge,
	})
	dockLabel.ZIndex = 7

	-- Linha do alcance máximo da força atual
	local reachLine = Instance.new("Frame")
	reachLine.Name = "ReachLine"
	reachLine.AnchorPoint = Vector2.new(0, 0.5)
	reachLine.BorderSizePixel = 0
	reachLine.Size = UDim2.new(1, 0, 0, 4)
	reachLine.BackgroundColor3 = REACH_COLOR
	reachLine.ZIndex = 12
	reachLine.Parent = mapScroll

	local reachGlow = Instance.new("Frame")
	reachGlow.BorderSizePixel = 0
	reachGlow.AnchorPoint = Vector2.new(0, 0.5)
	reachGlow.Position = UDim2.fromScale(0, 0.5)
	reachGlow.Size = UDim2.new(1, 0, 0, 10)
	reachGlow.BackgroundColor3 = REACH_COLOR
	reachGlow.BackgroundTransparency = 0.72
	reachGlow.ZIndex = 11
	reachGlow.Parent = reachLine

	local reachTag = Instance.new("Frame")
	reachTag.Name = "ReachTag"
	reachTag.BackgroundColor3 = Color3.fromHex("#2B110B")
	reachTag.BorderSizePixel = 0
	reachTag.Position = UDim2.new(0.015, 0, 0, -29)
	reachTag.Size = UDim2.new(0.36, 0, 0, 24)
	reachTag.ZIndex = 13
	reachTag.Parent = reachLine
	Theme.pixelCorner(reachTag, 2)
	Theme.stroke(reachTag, 2, REACH_COLOR)

	local reachLabel = Components.Label({
		Text = T("SeaMap_Reach"),
		Font = Theme.TitleFont,
		Color = Color3.fromHex("#FF9E80"),
		Size = UDim2.fromScale(0.92, 0.86),
		Position = UDim2.fromScale(0.04, 0.07),
		MaxSize = 15,
		Parent = reachTag,
	})
	reachLabel.ZIndex = 14

	---------------------------------------------------------------------
	-- Painel lateral direito (inspetor da área selecionada)
	---------------------------------------------------------------------
	local panel = Components.Card(Theme.Panel)
	panel.Name = "InspectorPanel"
	panel.Position = UDim2.fromScale(0.575, 0.108)
	panel.Size = UDim2.fromScale(0.405, 0.87)
	panel.ZIndex = 4
	panel.Parent = overlay

	-- Banner colorido da zona no topo do inspetor
	local zoneBanner = Instance.new("Frame")
	zoneBanner.Name = "ZoneBanner"
	zoneBanner.BackgroundColor3 = Zones.List[1].ThemeColor
	zoneBanner.BorderSizePixel = 0
	zoneBanner.Size = UDim2.fromScale(1, 0.145)
	zoneBanner.ZIndex = 5
	zoneBanner.Parent = panel
	Theme.pixelBevel(zoneBanner, Zones.List[1].ThemeColor, 4)
	Theme.pixelRivets(zoneBanner)

	local bannerDiv = Instance.new("Frame")
	bannerDiv.BorderSizePixel = 0
	bannerDiv.AnchorPoint = Vector2.new(0, 1)
	bannerDiv.Position = UDim2.fromScale(0, 1)
	bannerDiv.Size = UDim2.new(1, 0, 0, 3)
	bannerDiv.BackgroundColor3 = Theme.Stroke
	bannerDiv.ZIndex = 7
	bannerDiv.Parent = zoneBanner

	local detailName = Components.Label({
		Name = "ZoneName",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Text,
		Size = UDim2.fromScale(0.72, 0.56),
		Position = UDim2.fromScale(0.04, 0.08),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 30,
		Parent = zoneBanner,
	})
	detailName.ZIndex = 7

	local detailRange = Components.Label({
		Name = "ZoneRange",
		Text = "",
		Font = Theme.TextFont,
		Color = Color3.fromHex("#F1F5F9"),
		Size = UDim2.fromScale(0.7, 0.3),
		Position = UDim2.fromScale(0.04, 0.63),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 16,
		Parent = zoneBanner,
	})
	detailRange.ZIndex = 7

	-- Badge de multiplicador de renda da zona
	local multBadge = Instance.new("Frame")
	multBadge.Name = "IncomeMult"
	multBadge.BackgroundColor3 = Theme.PanelDeep
	multBadge.BorderSizePixel = 0
	multBadge.AnchorPoint = Vector2.new(1, 0.5)
	multBadge.Position = UDim2.fromScale(0.96, 0.5)
	multBadge.Size = UDim2.fromScale(0.22, 0.54)
	multBadge.ZIndex = 7
	multBadge.Parent = zoneBanner
	Theme.pixelCorner(multBadge, 2)
	Theme.stroke(multBadge, 2, Theme.Coins)

	local multLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.92, 0.84),
		Position = UDim2.fromScale(0.04, 0.08),
		MaxSize = 18,
		Parent = multBadge,
	})
	multLabel.ZIndex = 8

	-- Pílula de status (No seu alcance / Precisa de força)
	local statusBox = Instance.new("Frame")
	statusBox.Name = "StatusBox"
	statusBox.BackgroundColor3 = Theme.PanelDeep
	statusBox.BorderSizePixel = 0
	statusBox.Position = UDim2.fromScale(0.04, 0.165)
	statusBox.Size = UDim2.fromScale(0.92, 0.062)
	statusBox.ZIndex = 5
	statusBox.Parent = panel
	Theme.pixelCorner(statusBox, 2)
	local statusStroke = Theme.stroke(statusBox, 2, Theme.Success)

	local detailStatus = Components.Label({
		Name = "ZoneStatus",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Success,
		Size = UDim2.fromScale(0.94, 0.84),
		Position = UDim2.fromScale(0.03, 0.08),
		MaxSize = 19,
		Parent = statusBox,
	})
	detailStatus.ZIndex = 6

	-- Cabeçalho dos animais + barra segmentada de descoberta
	local petsTitle = Components.Label({
		Text = T("SeaMap_Pets"),
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.5, 0.045),
		Position = UDim2.fromScale(0.04, 0.24),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 18,
		Parent = panel,
	})
	petsTitle.ZIndex = 5

	local discBar = Components.ProgressBar(Theme.Coins, 8)
	discBar.Frame.Position = UDim2.fromScale(0.55, 0.24)
	discBar.Frame.Size = UDim2.fromScale(0.41, 0.045)
	discBar.Frame.ZIndex = 5
	discBar.Frame.Parent = panel

	local petsScroll = Components.Scroll(panel, UDim2.fromScale(0.92, 0.42), UDim2.fromScale(0.04, 0.295))
	petsScroll.ZIndex = 5
	Components.ResponsiveGrid(petsScroll, 3, 1.18, 6)

	-- Caixa de dica do medidor de força
	local hintBox = Instance.new("Frame")
	hintBox.Name = "HintBox"
	hintBox.BackgroundColor3 = Theme.PanelDeep
	hintBox.BorderSizePixel = 0
	hintBox.Position = UDim2.fromScale(0.04, 0.728)
	hintBox.Size = UDim2.fromScale(0.92, 0.082)
	hintBox.ZIndex = 5
	hintBox.Parent = panel
	Theme.pixelCorner(hintBox, 2)
	Theme.stroke(hintBox, 2, Theme.PanelLight)

	local detailHint = Components.Label({
		Text = "",
		Font = Theme.TextFont,
		Color = Theme.SubText,
		Size = UDim2.fromScale(0.94, 0.86),
		Position = UDim2.fromScale(0.03, 0.07),
		MaxSize = 16,
		Parent = hintBox,
	})
	detailHint.ZIndex = 6

	local chooseButton = Components.Button(T("SeaMap_Choose"), Theme.Accent, function()
		if lastPower > viewing.MinDistance then
			callbacks.OnChooseZone(viewing.Id)
		end
	end)
	chooseButton.Position = UDim2.fromScale(0.04, 0.825)
	chooseButton.Size = UDim2.fromScale(0.92, 0.082)
	chooseButton.ZIndex = 5
	chooseButton.Parent = panel

	local autoButton = Components.Button(T("SeaMap_Auto"), Theme.PanelLight, function()
		callbacks.OnAuto()
	end)
	autoButton.Position = UDim2.fromScale(0.14, 0.917)
	autoButton.Size = UDim2.fromScale(0.72, 0.066)
	autoButton.ZIndex = 5
	autoButton.Parent = panel

	---------------------------------------------------------------------
	-- Construção das 14 faixas de mar detalhadas
	---------------------------------------------------------------------
	type BandRef = {
		zone: Zones.Zone,
		button: TextButton,
		targetStroke: UIStroke,
		selectFrame: Frame,
		lockOverlay: Frame,
		badge: Frame,
		badgeLabel: TextLabel,
	}
	local bands: { BandRef } = {}

	local function renderPets(zone: Zones.Zone)
		for _, child in petsScroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local index = getIndexSafe()
		local defs = Characters.ByZone[zone.Id] or {}
		local found = 0
		for order, def in defs do
			local known = index[def.Id] == true
			if known then
				found += 1
			end
			local rarity = Rarities.get(def.Rarity)
			local card =
				Components.Card(if known then Theme.Panel:Lerp(rarity.Color, 0.16) else Theme.PanelDeep)
			card.Name = def.Id
			card.LayoutOrder = order
			card.Parent = petsScroll
			local st = card:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = if known then rarity.Color else Theme.PanelLight
			end
			if known then
				local topStrip = Instance.new("Frame")
				topStrip.BorderSizePixel = 0
				topStrip.Size = UDim2.new(1, 0, 0, 3)
				topStrip.BackgroundColor3 = rarity.Color
				topStrip.ZIndex = 3
				topStrip.Parent = card
			end
			local holder = Instance.new("Frame")
			holder.BackgroundTransparency = 1
			holder.Position = UDim2.fromScale(0.05, 0.06)
			holder.Size = UDim2.fromScale(0.9, 0.66)
			holder.ZIndex = 3
			holder.Parent = card
			local model = CharacterFactory.create(
				def.Id,
				{ showName = false, silhouette = not known, noEffects = true }
			)
			local viewport = Components.ModelViewport(model, 0.75)
			viewport.ZIndex = 4
			viewport.Parent = holder
			if not known then
				viewport.Ambient = Color3.new(0, 0, 0)
				viewport.LightColor = Color3.new(0, 0, 0)
			end
			local nameLbl = Components.Label({
				Text = if known then def.Name else T(rarity.NameKey),
				Font = Theme.TitleFont,
				Color = rarity.Color,
				Size = UDim2.fromScale(0.92, 0.24),
				Position = UDim2.fromScale(0.04, 0.73),
				MaxSize = 15,
				Parent = card,
			})
			nameLbl.ZIndex = 4
		end
		local total = #defs
		discBar.Fill.BackgroundColor3 = zone.ThemeColor
		discBar:Set(if total > 0 then found / total else 0, T("SeaMap_Discovered", { found, total }))
	end

	local function updateBandStates()
		for _, band in bands do
			local locked = lastPower <= band.zone.MinDistance
			local isTarget = band.zone == lastTarget
			local isSelected = band.zone == viewing
			band.lockOverlay.Visible = locked
			band.targetStroke.Enabled = isTarget
			band.selectFrame.Visible = isSelected and not isTarget
			band.button.ZIndex = if isTarget then 6 elseif isSelected then 5 else 2
			band.badge.Visible = isTarget
			band.badgeLabel.Text = if lastAuto then "🎯 " .. T("SeaMap_AutoTag") else "🎯"
		end
	end

	local function renderInspector(zone: Zones.Zone)
		viewing = zone
		local locked = lastPower <= zone.MinDistance
		zoneBanner.BackgroundColor3 = zone.ThemeColor
		Theme.pixelBevel(zoneBanner, zone.ThemeColor, 4)

		detailName.Text = T(zone.NameKey)
		detailRange.Text = T("SeaMap_Range", { Format.short(zone.MinDistance), Format.short(zoneEnd(zone)) })
		multLabel.Text = T("SeaMap_IncomeMult", { Format.short(zone.IncomeScale) })

		if locked then
			detailStatus.Text = T("SeaMap_Need", { Format.short(Training.required(zone)) })
			detailStatus.TextColor3 = Color3.fromHex("#FCA5A5")
			statusStroke.Color = Theme.Error
		else
			detailStatus.Text = T("SeaMap_InReach")
			detailStatus.TextColor3 = Color3.fromHex("#4ADE80")
			statusStroke.Color = Theme.Success
		end

		local isTarget = lastTarget == zone and not lastAuto
		local needed = Formulas.meterToReach(zone, lastPower)
		detailHint.Text = if locked
			then T("SeaMap_Locked")
			elseif needed <= 0 then T("SeaMap_HintAny")
			else T("SeaMap_Hint", { needed })

		chooseButton.Visible = not locked
		chooseButton.Text = if isTarget then T("SeaMap_Chosen") else T("SeaMap_Choose")
		Components.SetButtonColor(chooseButton, if isTarget then Theme.Success else Theme.Accent)
		autoButton.Visible = not lastAuto

		updateBandStates()
		renderPets(zone)
	end

	for _, zone in Zones.List do
		local pal = PALETTES[zone.Id]
			or {
				hill = Theme.darken(zone.ThemeColor, 0.45),
				plateau = Theme.darken(zone.ThemeColor, 0.25),
				beach = zone.ThemeColor,
				waterDeep = Theme.darken(zone.WaterColor, 0.18),
				waterMid = zone.WaterColor,
				waterLight = Theme.lighten(zone.WaterColor, 0.16),
				foam = Color3.new(1, 1, 1),
				accent = zone.ThemeColor,
			}

		local topY = yOf(zoneEnd(zone))
		local botY = yOf(zone.MinDistance)

		local button = Instance.new("TextButton")
		button.Name = "Zone_" .. zone.Id
		button.AutoButtonColor = false
		button.Text = ""
		button.BorderSizePixel = 0
		button.Position = UDim2.fromScale(0, topY)
		button.Size = UDim2.fromScale(1, botY - topY)
		button.BackgroundColor3 = pal.hill
		button.ClipsDescendants = true
		button.ZIndex = 2
		button.Parent = mapScroll

		local targetStroke = Instance.new("UIStroke")
		targetStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		targetStroke.Thickness = 4
		targetStroke.Color = TARGET_COLOR
		targetStroke.Enabled = false
		targetStroke.Parent = button

		-- Margens em degraus (Montanha -> Patamar -> Praia) dos dois lados
		rect(button, 0, 0, 0.08, 1, pal.hill, 1)
		rect(button, 0.08, 0, 0.13, 1, pal.plateau, 1)
		rect(button, 0.21, 0, 0.03, 1, pal.beach, 1)
		rect(button, 0.76, 0, 0.03, 1, pal.beach, 1)
		rect(button, 0.79, 0, 0.13, 1, pal.plateau, 1)
		rect(button, 0.92, 0, 0.08, 1, pal.hill, 1)
		-- Sombras sutis dos degraus
		rect(button, 0.076, 0, 0.008, 1, Color3.new(0, 0, 0), 2, 0.65)
		rect(button, 0.916, 0, 0.008, 1, Color3.new(0, 0, 0), 2, 0.65)

		-- Canal central em 3 camadas de profundidade
		rect(button, 0.24, 0, 0.52, 1, pal.waterLight, 1)
		rect(button, 0.285, 0, 0.43, 1, pal.waterMid, 1)
		rect(button, 0.355, 0, 0.29, 1, pal.waterDeep, 1)

		-- Miniaturas procedurais voxel exclusivas da área
		decorateZone(button, zone.Id, pal)

		-- Portal da Área (ZoneGate) com torres gêmeas na entrada (base da faixa)
		local gateBeam = Instance.new("Frame")
		gateBeam.Name = "ZoneGate"
		gateBeam.BorderSizePixel = 0
		gateBeam.AnchorPoint = Vector2.new(0, 1)
		gateBeam.Position = UDim2.fromScale(0.22, 1)
		gateBeam.Size = UDim2.new(0.56, 0, 0, 4)
		gateBeam.BackgroundColor3 = Theme.lighten(zone.ThemeColor, 0.28)
		gateBeam.ZIndex = 4
		gateBeam.Parent = button

		for _, tx in { 0.185, 0.765 } do
			local tower = Instance.new("Frame")
			tower.BorderSizePixel = 0
			tower.AnchorPoint = Vector2.new(0, 1)
			tower.Position = UDim2.fromScale(tx, 1)
			tower.Size = UDim2.new(0.05, 0, 0, 12)
			tower.BackgroundColor3 = Color3.fromHex("#CBD5E1")
			tower.ZIndex = 5
			tower.Parent = button
			Theme.stroke(tower, 1.5, Theme.Stroke)
			local cap = Instance.new("Frame")
			cap.BorderSizePixel = 0
			cap.Size = UDim2.new(1, 0, 0, 4)
			cap.BackgroundColor3 = zone.ThemeColor
			cap.ZIndex = 6
			cap.Parent = tower
		end

		-- Cartão central legível com Nome da Área + Força necessária
		local infoPill = Instance.new("Frame")
		infoPill.Name = "ZoneInfo"
		infoPill.AnchorPoint = Vector2.new(0.5, 0.5)
		infoPill.Position = UDim2.fromScale(0.5, 0.5)
		infoPill.Size = UDim2.fromScale(0.46, 0.56)
		infoPill.BackgroundColor3 = Color3.fromHex("#0D1224")
		infoPill.BackgroundTransparency = 0.22
		infoPill.BorderSizePixel = 0
		infoPill.ZIndex = 5
		infoPill.Parent = button
		Theme.pixelCorner(infoPill, 2)
		Theme.stroke(infoPill, 2, pal.accent)
		local pillLimit = Instance.new("UISizeConstraint")
		pillLimit.MaxSize = Vector2.new(320, 74)
		pillLimit.MinSize = Vector2.new(110, 40)
		pillLimit.Parent = infoPill

		local nameLbl = Components.Label({
			Text = T(zone.NameKey),
			Font = Theme.TitleFont,
			Color = Theme.Text,
			Size = UDim2.fromScale(0.94, 0.54),
			Position = UDim2.fromScale(0.03, 0.06),
			MaxSize = 23,
			Parent = infoPill,
		})
		nameLbl.ZIndex = 6

		local pwrLbl = Components.Label({
			Text = T("SeaMap_Power", { Format.short(Training.required(zone)) }),
			Font = Theme.TitleFont,
			Color = Theme.Coins,
			Size = UDim2.fromScale(0.94, 0.36),
			Position = UDim2.fromScale(0.03, 0.6),
			MaxSize = 16,
			Parent = infoPill,
		})
		pwrLbl.ZIndex = 6

		-- Seleção atual (moldura branca sutil)
		local selectFrame = Instance.new("Frame")
		selectFrame.Name = "SelectOutline"
		selectFrame.BackgroundTransparency = 1
		selectFrame.Position = UDim2.fromOffset(2, 2)
		selectFrame.Size = UDim2.new(1, -4, 1, -4)
		selectFrame.Visible = false
		selectFrame.ZIndex = 8
		selectFrame.Parent = button
		Theme.stroke(selectFrame, 3, SELECT_COLOR)

		-- Véu de bloqueio
		local lockOverlay = Instance.new("Frame")
		lockOverlay.Name = "LockOverlay"
		lockOverlay.BackgroundColor3 = Color3.fromHex("#060812")
		lockOverlay.BackgroundTransparency = 0.42
		lockOverlay.BorderSizePixel = 0
		lockOverlay.Size = UDim2.fromScale(1, 1)
		lockOverlay.Visible = false
		lockOverlay.ZIndex = 7
		lockOverlay.Parent = button
		local lockIcon = Components.Label({
			Text = "🔒",
			Size = UDim2.fromScale(0.14, 0.48),
			Position = UDim2.fromScale(0.03, 0.26),
			MaxSize = 28,
			Stroke = false,
			Parent = lockOverlay,
		})
		lockIcon.ZIndex = 8

		-- Badge do alvo ativo
		local badge = Instance.new("Frame")
		badge.Name = "TargetBadge"
		badge.AnchorPoint = Vector2.new(1, 0.5)
		badge.Position = UDim2.fromScale(0.98, 0.5)
		badge.Size = UDim2.new(0.2, 0, 0, 28)
		badge.BackgroundColor3 = Theme.PanelDeep
		badge.BorderSizePixel = 0
		badge.Visible = false
		badge.ZIndex = 9
		badge.Parent = button
		Theme.pixelCorner(badge, 2)
		Theme.stroke(badge, 2, TARGET_COLOR)
		local badgeLabel = Components.Label({
			Text = "🎯",
			Font = Theme.TitleFont,
			Color = TARGET_COLOR,
			Size = UDim2.fromScale(0.92, 0.86),
			Position = UDim2.fromScale(0.04, 0.07),
			MaxSize = 16,
			Parent = badge,
		})
		badgeLabel.ZIndex = 10

		button.Activated:Connect(function()
			renderInspector(zone)
		end)

		table.insert(bands, {
			zone = zone,
			button = button,
			targetStroke = targetStroke,
			selectFrame = selectFrame,
			lockOverlay = lockOverlay,
			badge = badge,
			badgeLabel = badgeLabel,
		})
	end

	---------------------------------------------------------------------
	-- Objeto público View
	---------------------------------------------------------------------
	local view = {
		Screen = screen,
	} :: any

	function view.SetVisible(_self: View, visible: boolean)
		overlay.Visible = visible
	end

	function view.Refresh(_self: View, power: number, targetZone: Zones.Zone, isAuto: boolean)
		lastPower = power
		lastTarget = targetZone
		lastAuto = isAuto
		headerPowerLabel.Text = Format.short(power)
		reachLine.Position = UDim2.fromScale(0, yOf(math.clamp(power, 0, Zones.SeaEndDistance)))
		updateBandStates()
		if overlay.Visible then
			renderInspector(viewing)
		end
	end

	function view.SelectZone(
		_self: View,
		zone: Zones.Zone,
		power: number,
		targetZone: Zones.Zone,
		isAuto: boolean
	)
		lastPower = power
		lastTarget = targetZone
		lastAuto = isAuto
		headerPowerLabel.Text = Format.short(power)
		reachLine.Position = UDim2.fromScale(0, yOf(math.clamp(power, 0, Zones.SeaEndDistance)))
		renderInspector(zone)
	end

	function view.ScrollToZone(_self: View, zone: Zones.Zone)
		local mid = (yOf(zone.MinDistance) + yOf(zoneEnd(zone))) * 0.5
		scrollToNormalized(mid)
	end

	function view.GetViewing(_self: View): Zones.Zone
		return viewing
	end

	function view.Destroy(_self: View)
		screen:Destroy()
	end

	return view :: View
end

return SeaMapView
