--!strict
-- Visual do Mapa do Mar no estilo do Figma (Frame 3/4 — "ATLAS DA DOCA / Mapa do Mar"):
-- modal azul-petróleo profundo com cabeçalho creme ("01 / 14 áreas abertas" + botão X coral),
-- coluna esquerda "01 / ROTA DE PESCA" com as 14 faixas horizontais coloridas (01..14, status
-- ABERTA/ALVO, Força necessária e check/cadeado pixel), e coluna direita em pergaminho creme
-- com banner ilustrado voxel do bioma, 3 caixas de status (Distância, Renda, Força), grade de
-- animais 3D com silhuetas/cadeado e botão PESCAR AQUI (+ AUTO).
-- Mantém 100% da API esperada pelo SeaMapController (Create, SetVisible, Refresh, SelectZone,
-- ScrollToZone, GetViewing, Destroy).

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

local T = Localization.T

-- Cores pastéis das 14 faixas da Rota de Pesca (fidelidade ao Frame 3/4 do Figma)
local ROW_COLORS: { [string]: Color3 } = {
	sakura = Color3.fromHex("#F59BC4"),
	bamboo = Color3.fromHex("#84E09A"),
	volcano = Color3.fromHex("#F8AC60"),
	neon = Color3.fromHex("#BB98F7"),
	coral = Color3.fromHex("#F7A49A"),
	ice = Color3.fromHex("#A4DEF7"),
	desert = Color3.fromHex("#F7D980"),
	swamp = Color3.fromHex("#A4BA8B"),
	mushroom = Color3.fromHex("#EA9EC2"),
	candy = Color3.fromHex("#F4A8D4"),
	sky = Color3.fromHex("#BED6F7"),
	abyss = Color3.fromHex("#9DB7E8"),
	crystal = Color3.fromHex("#8CE1D3"),
	cosmic = Color3.fromHex("#A59AEF"),
}

type BannerPalette = {
	sky: Color3,
	water: Color3,
	bank: Color3,
	hill: Color3,
	prop: Color3,
	accent: Color3,
}

local BANNER_PALETTES: { [string]: BannerPalette } = {
	sakura = {
		sky = Color3.fromHex("#BDE9F7"),
		water = Color3.fromHex("#4CBCE6"),
		bank = Color3.fromHex("#82D986"),
		hill = Color3.fromHex("#64BE6E"),
		prop = Color3.fromHex("#FF8EC6"),
		accent = Color3.fromHex("#D93848"),
	},
	bamboo = {
		sky = Color3.fromHex("#B2F0DB"),
		water = Color3.fromHex("#368999"),
		bank = Color3.fromHex("#7BD189"),
		hill = Color3.fromHex("#5BB56B"),
		prop = Color3.fromHex("#2F8A47"),
		accent = Color3.fromHex("#A5F09B"),
	},
	volcano = {
		sky = Color3.fromHex("#592A2E"),
		water = Color3.fromHex("#D94B1E"),
		bank = Color3.fromHex("#4A3E42"),
		hill = Color3.fromHex("#30272B"),
		prop = Color3.fromHex("#FF8A2B"),
		accent = Color3.fromHex("#FFD24C"),
	},
	neon = {
		sky = Color3.fromHex("#1E1642"),
		water = Color3.fromHex("#5731BA"),
		bank = Color3.fromHex("#2D2159"),
		hill = Color3.fromHex("#1F173F"),
		prop = Color3.fromHex("#00E5FF"),
		accent = Color3.fromHex("#F45BFF"),
	},
	coral = {
		sky = Color3.fromHex("#B5F0F5"),
		water = Color3.fromHex("#3CB8CF"),
		bank = Color3.fromHex("#F7DDA6"),
		hill = Color3.fromHex("#E6C281"),
		prop = Color3.fromHex("#FF7D75"),
		accent = Color3.fromHex("#FFD56B"),
	},
	ice = {
		sky = Color3.fromHex("#D8F2FF"),
		water = Color3.fromHex("#5CB4E0"),
		bank = Color3.fromHex("#EDF8FF"),
		hill = Color3.fromHex("#BFE4FA"),
		prop = Color3.fromHex("#84D2F7"),
		accent = Color3.fromHex("#FFFFFF"),
	},
	desert = {
		sky = Color3.fromHex("#FFE7AE"),
		water = Color3.fromHex("#4BB8CC"),
		bank = Color3.fromHex("#F4C86C"),
		hill = Color3.fromHex("#DDA84E"),
		prop = Color3.fromHex("#C98A32"),
		accent = Color3.fromHex("#5EB354"),
	},
	swamp = {
		sky = Color3.fromHex("#7D9478"),
		water = Color3.fromHex("#476953"),
		bank = Color3.fromHex("#667D52"),
		hill = Color3.fromHex("#4A5C3B"),
		prop = Color3.fromHex("#3D4730"),
		accent = Color3.fromHex("#C8FF6B"),
	},
	mushroom = {
		sky = Color3.fromHex("#9E82BA"),
		water = Color3.fromHex("#5B438A"),
		bank = Color3.fromHex("#6A9975"),
		hill = Color3.fromHex("#4D755A"),
		prop = Color3.fromHex("#E84A5F"),
		accent = Color3.fromHex("#FFF3E0"),
	},
	candy = {
		sky = Color3.fromHex("#FFD4E9"),
		water = Color3.fromHex("#FF8EC6"),
		bank = Color3.fromHex("#FFF0F6"),
		hill = Color3.fromHex("#F5C6DE"),
		prop = Color3.fromHex("#FF5C9E"),
		accent = Color3.fromHex("#7CE8D8"),
	},
	sky = {
		sky = Color3.fromHex("#9ED6FF"),
		water = Color3.fromHex("#69B7F5"),
		bank = Color3.fromHex("#FFFFFF"),
		hill = Color3.fromHex("#DCEEFF"),
		prop = Color3.fromHex("#FFE27A"),
		accent = Color3.fromHex("#FFF7D6"),
	},
	abyss = {
		sky = Color3.fromHex("#0F2347"),
		water = Color3.fromHex("#193D7A"),
		bank = Color3.fromHex("#1B2D52"),
		hill = Color3.fromHex("#111E38"),
		prop = Color3.fromHex("#2CE6FF"),
		accent = Color3.fromHex("#7A9CFF"),
	},
	crystal = {
		sky = Color3.fromHex("#2B1F4D"),
		water = Color3.fromHex("#4D87A8"),
		bank = Color3.fromHex("#43336B"),
		hill = Color3.fromHex("#2E224F"),
		prop = Color3.fromHex("#D58CFF"),
		accent = Color3.fromHex("#7CF5E2"),
	},
	cosmic = {
		sky = Color3.fromHex("#150E33"),
		water = Color3.fromHex("#4B2E99"),
		bank = Color3.fromHex("#2C2254"),
		hill = Color3.fromHex("#1E163D"),
		prop = Color3.fromHex("#FFD466"),
		accent = Color3.fromHex("#B88CFF"),
	},
}

local function zoneEnd(zone: Zones.Zone): number
	return if zone.Order == #Zones.List then Zones.SeaEndDistance else zone.MaxDistance
end

local function makeBox(
	parent: Instance,
	name: string,
	pos: UDim2,
	size: UDim2,
	color: Color3,
	z: number?
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color
	f.ZIndex = z or 2
	f.Parent = parent
	return f
end

-- Desenha uma paisagem voxel em degraus no banner do bioma (inspirada no Frame 3/4 do Figma)
local function renderBiomeArtwork(holder: Frame, zone: Zones.Zone)
	holder:ClearAllChildren()
	local pal = BANNER_PALETTES[zone.Id]
		or {
			sky = zone.ThemeColor:Lerp(Color3.new(1, 1, 1), 0.5),
			water = zone.WaterColor,
			bank = zone.ThemeColor:Lerp(Color3.new(1, 1, 1), 0.2),
			hill = Theme.darken(zone.ThemeColor, 0.25),
			prop = zone.ThemeColor,
			accent = Theme.Coins,
		}

	-- Céu
	local sky = makeBox(holder, "Sky", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), pal.sky, 1)
	Theme.gradient(sky, pal.sky, Theme.lighten(pal.sky, 0.14))

	-- Estrelas / nuvens discretas no céu
	local rng = Random.new(zone.Order * 97 + 13)
	if zone.Id == "cosmic" or zone.Id == "neon" or zone.Id == "abyss" or zone.Id == "crystal" then
		for i = 1, 14 do
			local s = rng:NextNumber(0.012, 0.022)
			makeBox(
				holder,
				"Star_" .. i,
				UDim2.fromScale(rng:NextNumber(0.05, 0.94), rng:NextNumber(0.06, 0.34)),
				UDim2.fromScale(s, s * 2.2),
				if i % 3 == 0 then pal.accent else Color3.new(1, 1, 1),
				2
			)
		end
	else
		for i = 1, 3 do
			local cx = 0.14 + (i - 1) * 0.31 + rng:NextNumber(-0.04, 0.04)
			local cy = rng:NextNumber(0.08, 0.22)
			local cloud = makeBox(
				holder,
				"Cloud_" .. i,
				UDim2.fromScale(cx, cy),
				UDim2.fromScale(0.16, 0.11),
				Color3.new(1, 1, 1),
				2
			)
			cloud.BackgroundTransparency = 0.45
		end
	end

	-- Canal central de água em perspectiva (igual ao banner da Floresta de Bambu no Figma!)
	makeBox(holder, "WaterBase", UDim2.fromScale(0, 0.42), UDim2.fromScale(1, 0.58), pal.water, 2)
	-- Margem esquerda em degraus
	makeBox(holder, "BankL1", UDim2.fromScale(0, 0.42), UDim2.fromScale(0.56, 0.18), pal.bank, 3)
	makeBox(holder, "BankL2", UDim2.fromScale(0, 0.58), UDim2.fromScale(0.46, 0.2), pal.bank, 3)
	makeBox(holder, "BankL3", UDim2.fromScale(0, 0.76), UDim2.fromScale(0.36, 0.24), pal.hill, 3)
	-- Margem direita em degraus
	makeBox(holder, "BankR1", UDim2.fromScale(0.66, 0.42), UDim2.fromScale(0.34, 0.18), pal.bank, 3)
	makeBox(holder, "BankR2", UDim2.fromScale(0.58, 0.58), UDim2.fromScale(0.42, 0.2), pal.bank, 3)
	makeBox(holder, "BankR3", UDim2.fromScale(0.5, 0.76), UDim2.fromScale(0.5, 0.24), pal.hill, 3)

	-- Ondinhas brancas horizontais na água do canal
	for i = 1, 5 do
		local t = (i - 1) / 4
		local wx = 0.52 - t * 0.16 + rng:NextNumber(-0.02, 0.02)
		local wy = 0.49 + t * 0.41
		local w = makeBox(
			holder,
			"Wave_" .. i,
			UDim2.fromScale(wx, wy),
			UDim2.new(0.08 + t * 0.05, 0, 0, 3),
			Color3.new(1, 1, 1),
			4
		)
		w.BackgroundTransparency = 0.35
	end

	-- Elementos temáticos voxel nas margens esquerda e direita
	local leftXs = { 0.06, 0.16, 0.27, 0.38 }
	local rightXs = { 0.73, 0.82, 0.91 }

	if zone.Id == "bamboo" then
		for _, x in leftXs do
			makeBox(holder, "StalkL", UDim2.fromScale(x, 0.18), UDim2.fromScale(0.022, 0.4), pal.prop, 5)
			makeBox(
				holder,
				"LeafL1",
				UDim2.fromScale(x - 0.024, 0.24),
				UDim2.fromScale(0.032, 0.06),
				pal.prop,
				5
			)
			makeBox(
				holder,
				"LeafL2",
				UDim2.fromScale(x + 0.018, 0.32),
				UDim2.fromScale(0.032, 0.06),
				pal.accent,
				5
			)
		end
		for _, x in rightXs do
			makeBox(holder, "StalkR", UDim2.fromScale(x, 0.44), UDim2.fromScale(0.022, 0.44), pal.prop, 5)
			makeBox(
				holder,
				"LeafR1",
				UDim2.fromScale(x - 0.022, 0.52),
				UDim2.fromScale(0.03, 0.06),
				pal.prop,
				5
			)
			makeBox(
				holder,
				"LeafR2",
				UDim2.fromScale(x + 0.018, 0.62),
				UDim2.fromScale(0.03, 0.06),
				pal.accent,
				5
			)
		end
	elseif zone.Id == "volcano" then
		-- Cone do vulcão com lava escorrendo
		makeBox(holder, "Cone1", UDim2.fromScale(0.07, 0.26), UDim2.fromScale(0.28, 0.3), pal.hill, 4)
		makeBox(holder, "Cone2", UDim2.fromScale(0.12, 0.14), UDim2.fromScale(0.18, 0.16), pal.hill, 4)
		makeBox(holder, "LavaTop", UDim2.fromScale(0.15, 0.12), UDim2.fromScale(0.12, 0.07), pal.prop, 5)
		makeBox(holder, "LavaFlow", UDim2.fromScale(0.19, 0.18), UDim2.fromScale(0.04, 0.36), pal.accent, 5)
		for _, x in rightXs do
			makeBox(holder, "EmberR", UDim2.fromScale(x, 0.56), UDim2.fromScale(0.05, 0.22), pal.prop, 5)
		end
	elseif zone.Id == "neon" then
		local heights = { 0.38, 0.5, 0.32, 0.44 }
		for idx, x in leftXs do
			local h = heights[idx] or 0.36
			makeBox(holder, "TowerL", UDim2.fromScale(x, 0.54 - h), UDim2.fromScale(0.075, h), pal.hill, 4)
			makeBox(
				holder,
				"NeonL",
				UDim2.fromScale(x + 0.015, 0.58 - h),
				UDim2.fromScale(0.045, 0.04),
				pal.prop,
				5
			)
			makeBox(
				holder,
				"NeonL2",
				UDim2.fromScale(x + 0.015, 0.68 - h),
				UDim2.fromScale(0.045, 0.04),
				pal.accent,
				5
			)
		end
		for idx, x in rightXs do
			local h = 0.28 + (idx % 2) * 0.12
			makeBox(holder, "TowerR", UDim2.fromScale(x, 0.86 - h), UDim2.fromScale(0.068, h), pal.hill, 4)
			makeBox(
				holder,
				"NeonR",
				UDim2.fromScale(x + 0.014, 0.9 - h),
				UDim2.fromScale(0.04, 0.04),
				pal.accent,
				5
			)
		end
	elseif zone.Id == "desert" then
		-- Pirâmide em degraus
		makeBox(holder, "Pyr1", UDim2.fromScale(0.08, 0.34), UDim2.fromScale(0.28, 0.16), pal.prop, 4)
		makeBox(holder, "Pyr2", UDim2.fromScale(0.13, 0.22), UDim2.fromScale(0.18, 0.14), pal.prop, 4)
		makeBox(holder, "Pyr3", UDim2.fromScale(0.18, 0.12), UDim2.fromScale(0.08, 0.12), pal.hill, 4)
		for _, x in rightXs do
			makeBox(holder, "Cactus", UDim2.fromScale(x, 0.56), UDim2.fromScale(0.028, 0.26), pal.accent, 5)
		end
	elseif zone.Id == "mushroom" then
		for idx, x in leftXs do
			local topY = 0.2 + (idx % 2) * 0.08
			makeBox(
				holder,
				"StemL",
				UDim2.fromScale(x + 0.02, topY + 0.14),
				UDim2.fromScale(0.03, 0.24),
				pal.accent,
				4
			)
			makeBox(holder, "CapL", UDim2.fromScale(x - 0.015, topY), UDim2.fromScale(0.1, 0.15), pal.prop, 5)
			makeBox(
				holder,
				"DotL",
				UDim2.fromScale(x + 0.01, topY + 0.04),
				UDim2.fromScale(0.022, 0.045),
				pal.accent,
				6
			)
		end
		for _, x in rightXs do
			makeBox(
				holder,
				"StemR",
				UDim2.fromScale(x + 0.015, 0.6),
				UDim2.fromScale(0.028, 0.22),
				pal.accent,
				4
			)
			makeBox(
				holder,
				"CapR",
				UDim2.fromScale(x - 0.015, 0.48),
				UDim2.fromScale(0.085, 0.14),
				pal.prop,
				5
			)
		end
	else
		-- Árvores / cristais / corais / icebergs / nuvens voxel estilizados
		for idx, x in leftXs do
			local topY = 0.18 + (idx % 2) * 0.09
			makeBox(
				holder,
				"TrunkL",
				UDim2.fromScale(x + 0.025, topY + 0.16),
				UDim2.fromScale(0.024, 0.22),
				Theme.darken(pal.hill, 0.3),
				4
			)
			makeBox(
				holder,
				"CrownL",
				UDim2.fromScale(x - 0.01, topY),
				UDim2.fromScale(0.09, 0.18),
				pal.prop,
				5
			)
			makeBox(
				holder,
				"CrownTopL",
				UDim2.fromScale(x + 0.01, topY - 0.05),
				UDim2.fromScale(0.05, 0.08),
				pal.accent,
				5
			)
		end
		for idx, x in rightXs do
			local topY = 0.46 + (idx % 2) * 0.08
			makeBox(
				holder,
				"TrunkR",
				UDim2.fromScale(x + 0.02, topY + 0.14),
				UDim2.fromScale(0.022, 0.2),
				Theme.darken(pal.hill, 0.3),
				4
			)
			makeBox(
				holder,
				"CrownR",
				UDim2.fromScale(x - 0.01, topY),
				UDim2.fromScale(0.08, 0.16),
				pal.prop,
				5
			)
		end
	end
end

type ZoneRow = {
	zone: Zones.Zone,
	button: TextButton,
	stroke: UIStroke,
	statusPill: Frame,
	statusLabel: TextLabel,
	targetIcon: Frame?,
	checkIcon: Frame?,
	lockIcon: Frame?,
}

function SeaMapView.Create(parent: Instance, callbacks: Callbacks): View
	local screen = Instance.new("ScreenGui")
	screen.Name = "SeaMapGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 8
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = parent

	-- Fundo escurecido translúcido atrás do modal
	local overlay =
		makeBox(screen, "SeaMap", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Theme.PanelDeep, 1)
	overlay.BackgroundTransparency = 0.24
	overlay.Visible = false

	-- Janela modal centralizada (azul-petróleo profundo #153341, igual ao Frame 3/4)
	local modal = makeBox(
		overlay,
		"Modal",
		UDim2.fromScale(0.5, 0.52),
		UDim2.fromScale(0.86, 0.84),
		Theme.Background,
		2
	)
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.ClipsDescendants = true
	Theme.corner(modal, nil, 16)
	Theme.stroke(modal, 3.2, Theme.Stroke)
	local modalLimit = Instance.new("UISizeConstraint")
	modalLimit.MaxSize = Vector2.new(1120, 680)
	modalLimit.Parent = modal

	-- ========================================================================
	-- CABEÇALHO CREME: ATLAS DA DOCA / Mapa do Mar + contador + botão X coral
	-- ========================================================================
	local header = makeBox(modal, "Header", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.13), Theme.Cream, 4)
	Theme.gradient(header, Theme.CreamLight, Theme.Cream)
	Theme.pixelBevel(header, Theme.Cream, 4)

	local headerDivider =
		makeBox(header, "Divider", UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 3), Theme.Stroke, 6)
	headerDivider.AnchorPoint = Vector2.new(0, 1)

	local mapBadge = makeBox(
		header,
		"IconBadge",
		UDim2.fromScale(0.018, 0.48),
		UDim2.fromScale(0.68, 0.68),
		Color3.fromHex("#B5EBE2"),
		6
	)
	mapBadge.AnchorPoint = Vector2.new(0, 0.5)
	mapBadge.SizeConstraint = Enum.SizeConstraint.RelativeYY
	Theme.corner(mapBadge, nil, 9)
	Theme.stroke(mapBadge, 2.2, Theme.Stroke)
	local mapIco = PixelIcons.Create("map")
	if mapIco then
		mapIco.AnchorPoint = Vector2.new(0.5, 0.5)
		mapIco.Position = UDim2.fromScale(0.5, 0.5)
		mapIco.Size = UDim2.fromScale(0.74, 0.74)
		mapIco.ZIndex = 7
		mapIco.Parent = mapBadge
	end

	local eyebrowHdr = Components.Label({
		Name = "Eyebrow",
		Text = T("SeaMap_Eyebrow"),
		Font = Theme.TextFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.5, 0.24),
		Position = UDim2.fromScale(0.088, 0.12),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 13,
		Stroke = false,
		Parent = header,
	})
	eyebrowHdr.ZIndex = 6

	local titleHdr = Components.Label({
		Name = "Title",
		Text = T("SeaMap_Title"),
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.5, 0.56),
		Position = UDim2.fromScale(0.088, 0.34),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 34,
		Stroke = false,
		Parent = header,
	})
	titleHdr.ZIndex = 6

	-- Pílula azul-petróleo "01 / 14 áreas abertas"
	local openPill = makeBox(
		header,
		"OpenCountPill",
		UDim2.new(0.982, -66, 0.48, 0),
		UDim2.fromScale(0.19, 0.58),
		Theme.Panel,
		6
	)
	openPill.AnchorPoint = Vector2.new(1, 0.5)
	Theme.corner(openPill, nil, 10)
	Theme.stroke(openPill, 2.2, Theme.Stroke)
	local openPillLimit = Instance.new("UISizeConstraint")
	openPillLimit.MinSize = Vector2.new(125, 28)
	openPillLimit.MaxSize = Vector2.new(210, 46)
	openPillLimit.Parent = openPill

	local openCountLbl = Components.Label({
		Name = "Count",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Text,
		Size = UDim2.fromScale(0.9, 0.8),
		Position = UDim2.fromScale(0.05, 0.1),
		MaxSize = 16,
		Stroke = false,
		Parent = openPill,
	})
	openCountLbl.ZIndex = 7

	local closeBtn = Components.Button("X", Theme.Error, callbacks.OnClose)
	closeBtn.Name = "Close"
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.fromScale(0.982, 0.48)
	closeBtn.Size = UDim2.fromScale(0.62, 0.62)
	closeBtn.SizeConstraint = Enum.SizeConstraint.RelativeYY
	closeBtn.ZIndex = 6
	closeBtn.Parent = header

	-- Área útil abaixo do cabeçalho
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromScale(0, 0.13)
	body.Size = UDim2.fromScale(1, 0.87)
	body.ZIndex = 3
	body.Parent = modal
	Theme.padding(body, 0.02)

	-- ========================================================================
	-- COLUNA ESQUERDA: 01 / ROTA DE PESCA (14 faixas horizontais coloridas)
	-- ========================================================================
	local leftBox =
		makeBox(body, "RoutePanel", UDim2.fromScale(0, 0), UDim2.fromScale(0.525, 1), Theme.PanelDeep, 3)
	Theme.corner(leftBox, nil, 12)
	Theme.stroke(leftBox, 2.2, Theme.Stroke)

	local routeHdr = Components.Label({
		Text = T("SeaMap_Route"),
		Font = Theme.TextFont,
		Color = Theme.Eyebrow,
		Size = UDim2.fromScale(0.55, 0.048),
		Position = UDim2.fromScale(0.025, 0.015),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 12,
		Stroke = false,
		Parent = leftBox,
	})
	routeHdr.ZIndex = 4

	local needHdr = Components.Label({
		Text = T("SeaMap_NeedCol"),
		Font = Theme.TextFont,
		Color = Theme.Eyebrow,
		Size = UDim2.fromScale(0.4, 0.048),
		Position = UDim2.fromScale(0.575, 0.015),
		XAlign = Enum.TextXAlignment.Right,
		MaxSize = 12,
		Stroke = false,
		Parent = leftBox,
	})
	needHdr.ZIndex = 4

	local routeScroll = Components.Scroll(leftBox, UDim2.fromScale(0.96, 0.915), UDim2.fromScale(0.02, 0.07))
	routeScroll.ScrollBarThickness = 6
	routeScroll.ZIndex = 4

	local routeLayout = Instance.new("UIListLayout")
	routeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	routeLayout.Padding = UDim.new(0, 4)
	routeLayout.Parent = routeScroll
	Components.FitCanvas(routeScroll, routeLayout)

	local viewing: Zones.Zone = Zones.List[1]
	local lastPower, lastTarget, lastAuto = 0, Zones.List[1], true
	local zoneRows: { ZoneRow } = {}
	local view: View

	for _, zone in Zones.List do
		local stripColor = ROW_COLORS[zone.Id] or zone.ThemeColor:Lerp(Color3.new(1, 1, 1), 0.34)
		local btn = Instance.new("TextButton")
		btn.Name = zone.Id
		btn.LayoutOrder = zone.Order
		btn.AutoButtonColor = false
		btn.Text = ""
		btn.BackgroundColor3 = stripColor
		btn.BorderSizePixel = 0
		btn.Size = UDim2.new(1, -8, 0, 32)
		btn.ZIndex = 5
		btn.Parent = routeScroll
		Theme.corner(btn, nil, 7)
		local rowStroke = Theme.stroke(btn, 2, Theme.Stroke)

		-- Crachá escuro do número da área (01..14)
		local numPill =
			makeBox(btn, "Num", UDim2.fromScale(0.015, 0.5), UDim2.fromScale(0.072, 0.72), Theme.Ink, 6)
		numPill.AnchorPoint = Vector2.new(0, 0.5)
		Theme.corner(numPill, nil, 5)
		local numLbl = Components.Label({
			Text = string.format("%02d", zone.Order),
			Font = Theme.TitleFont,
			Color = Theme.Text,
			Size = UDim2.fromScale(0.9, 0.86),
			Position = UDim2.fromScale(0.05, 0.07),
			MaxSize = 13,
			Stroke = false,
			Parent = numPill,
		})
		numLbl.ZIndex = 7

		-- Nome da área em azul-tinta escuro
		local zName = Components.Label({
			Text = T(zone.NameKey),
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(0.42, 0.78),
			Position = UDim2.fromScale(0.102, 0.11),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 15,
			Stroke = false,
			Parent = btn,
		})
		zName.ZIndex = 6

		-- Ícone de alvo (visível apenas na área-alvo)
		local tIco = PixelIcons.Create("target")
		if tIco then
			tIco.AnchorPoint = Vector2.new(1, 0.5)
			tIco.Position = UDim2.fromScale(0.615, 0.5)
			tIco.Size = UDim2.fromScale(0.68, 0.68)
			tIco.ZIndex = 7
			tIco.Visible = false
			tIco.Parent = btn
		end

		-- Etiqueta escura ABERTA / ALVO
		local statusPill = makeBox(
			btn,
			"StatusPill",
			UDim2.fromScale(0.625, 0.5),
			UDim2.fromScale(0.145, 0.66),
			Theme.PanelDeep,
			6
		)
		statusPill.AnchorPoint = Vector2.new(0, 0.5)
		statusPill.Visible = false
		Theme.corner(statusPill, nil, 5)
		local statusLbl = Components.Label({
			Text = "",
			Font = Theme.TitleFont,
			Color = Theme.Text,
			Size = UDim2.fromScale(0.9, 0.84),
			Position = UDim2.fromScale(0.05, 0.08),
			MaxSize = 11,
			Stroke = false,
			Parent = statusPill,
		})
		statusLbl.ZIndex = 7

		-- Força necessária à direita
		local reqText = Components.Label({
			Text = Format.short(Training.required(zone)),
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(0.135, 0.76),
			Position = UDim2.fromScale(0.78, 0.12),
			XAlign = Enum.TextXAlignment.Right,
			MaxSize = 14,
			Stroke = false,
			Parent = btn,
		})
		reqText.ZIndex = 6

		-- Ícone pixel check (aberta) ou lock (bloqueada) na extremidade direita
		local checkIco = PixelIcons.Create("check")
		if checkIco then
			checkIco.AnchorPoint = Vector2.new(1, 0.5)
			checkIco.Position = UDim2.fromScale(0.985, 0.5)
			checkIco.Size = UDim2.fromScale(0.66, 0.66)
			checkIco.ZIndex = 7
			checkIco.Visible = false
			checkIco.Parent = btn
		end

		local lockIco = PixelIcons.Create("lock")
		if lockIco then
			lockIco.AnchorPoint = Vector2.new(1, 0.5)
			lockIco.Position = UDim2.fromScale(0.985, 0.5)
			lockIco.Size = UDim2.fromScale(0.66, 0.66)
			lockIco.ZIndex = 7
			lockIco.Visible = false
			lockIco.Parent = btn
		end

		btn.Activated:Connect(function()
			Theme.press(btn)
			view:SelectZone(zone, lastPower, lastTarget, lastAuto)
		end)

		table.insert(zoneRows, {
			zone = zone,
			button = btn,
			stroke = rowStroke,
			statusPill = statusPill,
			statusLabel = statusLbl,
			targetIcon = tIco,
			checkIcon = checkIco,
			lockIcon = lockIco,
		})
	end

	-- Ajusta a altura das 14 linhas para caberem juntas em telas largas e rolarem no celular
	local function fitRowHeights()
		local avail = routeScroll.AbsoluteSize.Y
		local count = math.max(#zoneRows, 1)
		local rowH = math.max(28, math.floor((avail - (count - 1) * 4 - 4) / count))
		for _, row in zoneRows do
			row.button.Size = UDim2.new(1, -8, 0, rowH)
		end
	end
	routeScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRowHeights)
	fitRowHeights()

	-- ========================================================================
	-- COLUNA DIREITA: CARTÃO CREME DO BIOMA SELECIONADO
	-- ========================================================================
	local detail = Components.Card(Theme.Cream)
	detail.Name = "DetailCard"
	detail.Position = UDim2.fromScale(0.542, 0)
	detail.Size = UDim2.fromScale(0.458, 1)
	detail.ZIndex = 3
	detail.Parent = body

	-- Banner ilustrado voxel do bioma
	local bannerFrame = makeBox(
		detail,
		"BiomeBanner",
		UDim2.fromScale(0.035, 0.03),
		UDim2.fromScale(0.93, 0.25),
		Theme.Panel,
		4
	)
	bannerFrame.ClipsDescendants = true
	Theme.corner(bannerFrame, nil, 10)
	Theme.stroke(bannerFrame, 2.4, Theme.Stroke)

	local artHolder = Instance.new("Frame")
	artHolder.Name = "Artwork"
	artHolder.BackgroundTransparency = 1
	artHolder.Size = UDim2.fromScale(1, 1)
	artHolder.ZIndex = 4
	artHolder.Parent = bannerFrame

	-- Selo dourado "ÁREA-ALVO" no canto superior esquerdo do banner
	local targetBadge = makeBox(
		bannerFrame,
		"TargetBadge",
		UDim2.fromScale(0.03, 0.08),
		UDim2.fromScale(0.32, 0.24),
		Theme.Coins,
		8
	)
	Theme.corner(targetBadge, nil, 7)
	Theme.stroke(targetBadge, 1.8, Theme.Stroke)
	local tbIcon = PixelIcons.Create("target")
	if tbIcon then
		tbIcon.AnchorPoint = Vector2.new(0, 0.5)
		tbIcon.Position = UDim2.fromScale(0.06, 0.5)
		tbIcon.Size = UDim2.fromScale(0.68, 0.68)
		tbIcon.ZIndex = 9
		tbIcon.Parent = targetBadge
	end
	local tbLbl = Components.Label({
		Text = T("SeaMap_TargetBadge"),
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.7, 0.8),
		Position = UDim2.fromScale(0.26, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 12,
		Stroke = false,
		Parent = targetBadge,
	})
	tbLbl.ZIndex = 9

	-- Micro-título + título do bioma
	local biomeEyebrow = Components.Label({
		Name = "BiomeEyebrow",
		Text = "",
		Font = Theme.TextFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.93, 0.036),
		Position = UDim2.fromScale(0.035, 0.295),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 12,
		Stroke = false,
		Parent = detail,
	})
	biomeEyebrow.ZIndex = 4

	local biomeTitle = Components.Label({
		Name = "BiomeTitle",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.93, 0.072),
		Position = UDim2.fromScale(0.035, 0.33),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 30,
		Stroke = false,
		Parent = detail,
	})
	biomeTitle.ZIndex = 4

	-- 3 caixas de status lado a lado (Distância, Renda, Força) em areia quente (#EBD09B)
	local function makeStatBox(x: number, w: number, captionText: string, iconId: string?): TextLabel
		local box = makeBox(
			detail,
			"Stat_" .. captionText,
			UDim2.fromScale(x, 0.415),
			UDim2.fromScale(w, 0.125),
			Theme.CreamDark,
			4
		)
		Theme.corner(box, nil, 8)
		Theme.stroke(box, 1.6, Theme.CreamBorder)

		local cap = Components.Label({
			Text = captionText,
			Font = Theme.TextFont,
			Color = Theme.InkMuted,
			Size = UDim2.fromScale(0.88, 0.32),
			Position = UDim2.fromScale(0.06, 0.1),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 12,
			Stroke = false,
			Parent = box,
		})
		cap.ZIndex = 5

		local hasIcon = iconId ~= nil
		if iconId then
			local ico = PixelIcons.Create(iconId)
			if ico then
				ico.AnchorPoint = Vector2.new(1, 0.5)
				ico.Position = UDim2.fromScale(0.94, 0.68)
				ico.Size = UDim2.fromScale(0.42, 0.42)
				ico.ZIndex = 5
				ico.Parent = box
			end
		end

		local val = Components.Label({
			Text = "",
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(if hasIcon then 0.66 else 0.88, 0.46),
			Position = UDim2.fromScale(0.06, 0.45),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 19,
			Stroke = false,
			Parent = box,
		})
		val.ZIndex = 5
		return val
	end

	local distValue = makeStatBox(0.035, 0.295, T("SeaMap_StatDist"), nil)
	local incomeValue = makeStatBox(0.352, 0.295, T("SeaMap_StatIncome"), "coin")
	local powerValue = makeStatBox(0.67, 0.295, T("SeaMap_StatPower"), "strength")

	-- Cabeçalho da grade de animais + contador de descobertos
	local petsHdr = Components.Label({
		Text = T("SeaMap_PetsHeader"),
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.46, 0.048),
		Position = UDim2.fromScale(0.035, 0.558),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 18,
		Stroke = false,
		Parent = detail,
	})
	petsHdr.ZIndex = 4

	local petsFoundLbl = Components.Label({
		Text = "",
		Font = Theme.TextFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.46, 0.042),
		Position = UDim2.fromScale(0.505, 0.562),
		XAlign = Enum.TextXAlignment.Right,
		MaxSize = 12,
		Stroke = false,
		Parent = detail,
	})
	petsFoundLbl.ZIndex = 4

	-- Grade 3 colunas dos animais da área (cartões menta-suave com silhuetas e cadeado)
	local petsScroll = Components.Scroll(detail, UDim2.fromScale(0.93, 0.205), UDim2.fromScale(0.035, 0.612))
	petsScroll.ScrollBarThickness = 5
	petsScroll.ScrollBarImageColor3 = Theme.CreamBorder
	petsScroll.ZIndex = 4
	local petsGrid = Components.ResponsiveGrid(petsScroll, 3, 0.78, 7)
	Components.FitCanvas(petsScroll, petsGrid)

	-- Linha de ação embaixo: botão PESCAR AQUI + botão AUTO (quando manual ativo)
	local chooseBtn = Components.Button(T("SeaMap_Choose"), Theme.Coins, function()
		if lastPower > viewing.MinDistance then
			callbacks.OnChooseZone(viewing.Id)
		end
	end)
	chooseBtn.Name = "ChooseButton"
	chooseBtn.Position = UDim2.fromScale(0.035, 0.835)
	chooseBtn.Size = UDim2.fromScale(0.93, 0.095)
	chooseBtn.ZIndex = 5
	chooseBtn.Parent = detail

	local chooseLockIcon = PixelIcons.Create("lock")
	if chooseLockIcon then
		chooseLockIcon.AnchorPoint = Vector2.new(0, 0.5)
		chooseLockIcon.Position = UDim2.fromScale(0.045, 0.48)
		chooseLockIcon.Size = UDim2.fromScale(0.58, 0.58)
		chooseLockIcon.ZIndex = 6
		chooseLockIcon.Visible = false
		chooseLockIcon.Parent = chooseBtn
	end

	local autoBtn = Components.Button(T("SeaMap_AutoTag"), Theme.Secondary, callbacks.OnAuto)
	autoBtn.Name = "AutoButton"
	autoBtn.Position = UDim2.fromScale(0.715, 0.835)
	autoBtn.Size = UDim2.fromScale(0.25, 0.095)
	autoBtn.ZIndex = 5
	autoBtn.Visible = false
	autoBtn.Parent = detail

	local helperHint = Components.Label({
		Name = "HelperHint",
		Text = "",
		Font = Theme.TextFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.93, 0.048),
		Position = UDim2.fromScale(0.035, 0.94),
		MaxSize = 13,
		Stroke = false,
		Parent = detail,
	})
	helperHint.ZIndex = 4

	local shownPetsFor = ""
	local shownArtFor = ""

	local function showPets(zone: Zones.Zone, force: boolean)
		if zone.Id == shownPetsFor and not force then
			return
		end
		shownPetsFor = zone.Id
		for _, child in petsScroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local index = DataController:Get("Index") or {}
		local list = Characters.ByZone[zone.Id] or {}
		local known = 0
		for order, def in list do
			local isKnown = index[def.Id] == true
			if isKnown then
				known += 1
			end
			local rarity = Rarities.get(def.Rarity)
			local cardBg = if isKnown
				then Theme.CreamLight:Lerp(rarity.Color, 0.16)
				else Color3.fromHex("#DCEAD6")

			local card = makeBox(petsScroll, def.Id, UDim2.new(), UDim2.new(), cardBg, 5)
			card.LayoutOrder = order
			card.ClipsDescendants = true
			Theme.corner(card, nil, 9)
			Theme.stroke(card, 1.8, if isKnown then rarity.Color else Color3.fromHex("#5A7269"))

			local holder = makeBox(
				card,
				"Holder",
				UDim2.fromScale(0.05, 0.04),
				UDim2.fromScale(0.9, 0.72),
				Color3.new(),
				5
			)
			holder.BackgroundTransparency = 1
			local model = CharacterFactory.create(
				def.Id,
				{ showName = false, silhouette = not isKnown, noEffects = true }
			)
			local viewport = Components.ModelViewport(model, 0.76)
			viewport.ZIndex = 6
			viewport.Parent = holder
			if not isKnown then
				viewport.Ambient = Color3.new(0, 0, 0)
				viewport.LightColor = Color3.new(0, 0, 0)
				local pLock = PixelIcons.Create("lock")
				if pLock then
					pLock.AnchorPoint = Vector2.new(1, 0)
					pLock.Position = UDim2.fromScale(0.95, 0.08)
					pLock.Size = UDim2.fromScale(0.28, 0.28)
					pLock.ZIndex = 7
					pLock.Parent = card
				end
			end

			local nameLbl = Components.Label({
				Text = if isKnown then def.Name else T(rarity.NameKey),
				Font = Theme.TitleFont,
				Color = Theme.Ink,
				Size = UDim2.fromScale(0.92, 0.22),
				Position = UDim2.fromScale(0.04, 0.75),
				MaxSize = 13,
				Stroke = false,
				Parent = card,
			})
			nameLbl.ZIndex = 7
		end
		petsFoundLbl.Text = T("SeaMap_PetsFound", { known, #list })
	end

	local function render(forcePets: boolean)
		local power = lastPower
		local strength = tonumber(DataController:Get("Strength")) or 0

		local openCount = 0
		for _, row in zoneRows do
			local z = row.zone
			local unlocked = power > z.MinDistance
			if unlocked then
				openCount += 1
			end
			local isTarget = z == lastTarget
			local isViewing = z == viewing

			row.stroke.Color = if isViewing then Color3.new(1, 1, 1) else Theme.Stroke
			row.stroke.Thickness = if isViewing then 3.2 else 2

			if row.targetIcon then
				row.targetIcon.Visible = isTarget
			end
			if isTarget then
				row.statusPill.Visible = true
				row.statusPill.BackgroundColor3 = Theme.Ink
				row.statusLabel.Text = T("SeaMap_TargetTag")
				row.statusLabel.TextColor3 = Theme.Coins
			elseif unlocked then
				row.statusPill.Visible = true
				row.statusPill.BackgroundColor3 = Theme.PanelDeep
				row.statusLabel.Text = T("SeaMap_OpenTag")
				row.statusLabel.TextColor3 = Theme.Text
			else
				row.statusPill.Visible = false
			end

			if row.checkIcon then
				row.checkIcon.Visible = unlocked
			end
			if row.lockIcon then
				row.lockIcon.Visible = not unlocked
			end
		end

		openCountLbl.Text = T("SeaMap_OpenCount", { string.format("%02d", openCount), #Zones.List })

		-- Painel direito do bioma selecionado
		local zone = viewing
		if zone.Id ~= shownArtFor then
			shownArtFor = zone.Id
			renderBiomeArtwork(artHolder, zone)
		end

		local req = Training.required(zone)
		local locked = power <= zone.MinDistance
		targetBadge.Visible = zone == lastTarget
		biomeEyebrow.Text = string.format("%02d / %s", zone.Order, string.upper(T(zone.EggNameKey)))
		biomeTitle.Text = T(zone.NameKey)

		distValue.Text = Format.short(zoneEnd(zone)) .. " m"
		incomeValue.Text = "x" .. Format.short(zone.IncomeScale)
		powerValue.Text = Format.short(strength) .. " / " .. Format.short(req)

		local showAuto = not lastAuto
		autoBtn.Visible = showAuto
		chooseBtn.Size = UDim2.fromScale(if showAuto then 0.66 else 0.93, 0.095)

		local isChosenManual = zone == lastTarget and not lastAuto
		if locked then
			chooseBtn.Text = T("SeaMap_Choose")
			Components.SetButtonColor(chooseBtn, Theme.Disabled)
			if chooseLockIcon then
				chooseLockIcon.Visible = true
			end
			local missing = math.max(req - strength, 0)
			helperHint.Text = T("SeaMap_NeedMore", { Format.short(missing) })
		elseif isChosenManual then
			chooseBtn.Text = T("SeaMap_Chosen")
			Components.SetButtonColor(chooseBtn, Theme.Success)
			if chooseLockIcon then
				chooseLockIcon.Visible = false
			end
			local needed = Formulas.meterToReach(zone, power)
			helperHint.Text = if needed <= 0 then T("SeaMap_HintAny") else T("SeaMap_Hint", { needed })
		else
			chooseBtn.Text = T("SeaMap_Choose")
			Components.SetButtonColor(chooseBtn, Theme.Coins)
			if chooseLockIcon then
				chooseLockIcon.Visible = false
			end
			local needed = Formulas.meterToReach(zone, power)
			helperHint.Text = if needed <= 0 then T("SeaMap_HintAny") else T("SeaMap_Hint", { needed })
		end

		showPets(zone, forcePets)
	end

	local function scrollToZone(zone: Zones.Zone)
		for _, row in zoneRows do
			if row.zone == zone then
				local relY = row.button.AbsolutePosition.Y
					- routeScroll.AbsolutePosition.Y
					+ routeScroll.CanvasPosition.Y
				local centerOffset =
					math.max(0, routeScroll.AbsoluteWindowSize.Y * 0.5 - row.button.AbsoluteSize.Y * 0.5)
				local maxY = math.max(0, routeScroll.AbsoluteCanvasSize.Y - routeScroll.AbsoluteWindowSize.Y)
				routeScroll.CanvasPosition = Vector2.new(0, math.clamp(relY - centerOffset, 0, maxY))
				break
			end
		end
	end

	view = {
		Screen = screen,
	} :: any

	function view.SetVisible(_self: View, visible: boolean)
		overlay.Visible = visible
	end

	function view.Refresh(_self: View, power: number, targetZone: Zones.Zone, isAuto: boolean)
		lastPower, lastTarget, lastAuto = power, targetZone, isAuto
		render(true)
	end

	function view.SelectZone(
		_self: View,
		zone: Zones.Zone,
		power: number,
		targetZone: Zones.Zone,
		isAuto: boolean
	)
		viewing = zone
		lastPower, lastTarget, lastAuto = power, targetZone, isAuto
		render(false)
	end

	function view.ScrollToZone(_self: View, zone: Zones.Zone)
		scrollToZone(zone)
	end

	function view.GetViewing(_self: View): Zones.Zone
		return viewing
	end

	function view.Destroy(_self: View)
		screen:Destroy()
	end

	return view
end

return SeaMapView
