--!strict
-- Visual do Mapa do Mar (estilo Dark Pixel-Voxel): à esquerda o canal visto de cima, da doca (embaixo) até
-- o portal da Galáxia (em cima), com cada área na cor do seu mar, margens no tema dela, portal de entrada
-- e placa com nome e Força. A área-alvo tem borda amarela e etiqueta 🎯; a área aberta no painel tem
-- borda branca. À direita, o painel da área: nome, distância, renda, status, animais e os botões.
-- Módulo de frontend: o SeaMapController (backend) só chama Create, SetVisible, Refresh, SelectZone e
-- ScrollToZone.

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

local DOCK_LENGTH = 170 -- studs de doca desenhados embaixo
local PORTAL_LENGTH = 150 -- studs do portal da Galáxia em cima
local TOTAL = PORTAL_LENGTH + Zones.SeaEndDistance + DOCK_LENGTH
local CANVAS_SCALE = 9 -- altura do mapa = 9 alturas do quadro (as áreas pequenas continuam legíveis)
local BANK = 0.17 -- largura de cada margem (fração da largura do mapa)

local TARGET_COLOR = Color3.fromHex("#FFE066")
local REACH_COLOR = Color3.fromHex("#FF5A2E")
local WOOD = Color3.fromHex("#8D5A2B")
local WOOD_DARK = Color3.fromHex("#5C3A1A")

type Band = {
	zone: Zones.Zone,
	frame: Frame,
	water: Frame,
	targetStroke: UIStroke,
	selectStroke: UIStroke,
	lock: Frame,
	tag: TextLabel,
}

-- Posição vertical no mapa (0 = topo, 1 = embaixo) de uma distância do mar.
local function yOf(distance: number): number
	return (PORTAL_LENGTH + Zones.SeaEndDistance - distance) / TOTAL
end

local function zoneEnd(zone: Zones.Zone): number
	return if zone.Order == #Zones.List then Zones.SeaEndDistance else zone.MaxDistance
end

local function frame(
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
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end

local function label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	color: Color3?,
	maxSize: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.Font = Theme.TitleFont
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = color or Theme.Text
	l.ZIndex = 5
	Theme.textStroke(l, 2)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize or 32
	limit.Parent = l
	l.Parent = parent
	return l
end

-- Pílula com texto (placas, etiquetas)
local function pill(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	fill: Color3,
	border: Color3,
	maxSize: number?
)
	local box = frame(parent, "Pill", pos, size, fill, 6)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	Theme.pixelCorner(box, 4)
	Theme.stroke(box, 2, border)
	local text_ = label(box, text, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), Theme.Text, maxSize)
	text_.ZIndex = 7
	return box, text_
end

---------------------------------------------------------------------
-- Uma área do canal
---------------------------------------------------------------------

local function buildBand(canvas: Instance, zone: Zones.Zone, onSelect: (Zones.Zone) -> ()): Band
	local top, bottom = yOf(zoneEnd(zone)), yOf(zone.MinDistance)
	local band =
		frame(canvas, zone.Id, UDim2.fromScale(0, top), UDim2.fromScale(1, bottom - top), zone.ThemeColor)
	band.BackgroundTransparency = 1

	-- margens nos dois lados: terra no tema da área, borda de grama clara e blocos de enfeite
	local bankColor = Theme.darken(zone.ThemeColor, 0.5)
	local rng = Random.new(zone.Order * 31)
	for _, side in { 0, 1 } do
		local x = if side == 0 then 0 else 1 - BANK
		local bank = frame(band, "Bank", UDim2.fromScale(x, 0), UDim2.fromScale(BANK, 1), bankColor, 1)
		local edgeX = if side == 0 then 1 - 0.12 else 0
		frame(
			bank,
			"Edge",
			UDim2.fromScale(edgeX, 0),
			UDim2.fromScale(0.12, 1),
			Theme.darken(zone.ThemeColor, 0.25),
			2
		)
		for _ = 1, 3 do
			local s = rng:NextNumber(0.18, 0.3)
			local block = frame(
				bank,
				"Decor",
				UDim2.fromScale(rng:NextNumber(0.1, 0.62), rng:NextNumber(0.08, 0.82)),
				UDim2.fromScale(s, s * 0.6),
				Theme.lighten(zone.ThemeColor, rng:NextNumber(0.05, 0.35)),
				2
			)
			local ratio = Instance.new("UIAspectRatioConstraint")
			ratio.AspectRatio = 1
			ratio.Parent = block
		end
	end

	-- água: cor do mar da área, mais escura nas beiras, com ondinhas
	local water =
		frame(band, "Water", UDim2.fromScale(BANK, 0), UDim2.fromScale(1 - BANK * 2, 1), zone.WaterColor, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.darken(zone.WaterColor, 0.3)),
		ColorSequenceKeypoint.new(0.5, Theme.lighten(zone.WaterColor, 0.08)),
		ColorSequenceKeypoint.new(1, Theme.darken(zone.WaterColor, 0.3)),
	})
	gradient.Parent = water
	for _ = 1, 4 do
		local wave = frame(
			water,
			"Wave",
			UDim2.fromScale(rng:NextNumber(0.05, 0.7), rng:NextNumber(0.05, 0.9)),
			UDim2.new(rng:NextNumber(0.1, 0.22), 0, 0, 3),
			Color3.new(1, 1, 1),
			2
		)
		wave.BackgroundTransparency = 0.65
	end

	-- portal na entrada da área (embaixo da faixa); a primeira área começa na doca
	if zone.MinDistance > 0 then
		local gate = frame(band, "Gate", UDim2.new(0, 0, 1, -5), UDim2.new(1, 0, 0, 5), zone.ThemeColor, 3)
		Theme.stroke(gate, 1)
		for _, x in { BANK - 0.03, 1 - BANK - 0.01 } do
			local pillar = frame(
				band,
				"GatePillar",
				UDim2.new(x, 0, 1, -16),
				UDim2.new(0.04, 0, 0, 16),
				Color3.fromHex("#F2EBDC"),
				4
			)
			Theme.stroke(pillar, 1)
		end
	end

	-- placa com o nome e a Força
	local need = Training.required(zone)
	local sign =
		frame(water, "Sign", UDim2.fromScale(0.5, 0.45), UDim2.fromScale(0.74, 0.5), Theme.PanelDeep, 5)
	sign.AnchorPoint = Vector2.new(0.5, 0.5)
	sign.BackgroundTransparency = 0.15
	Theme.pixelCorner(sign, 4)
	Theme.stroke(sign, 2, zone.ThemeColor)
	local signLimit = Instance.new("UISizeConstraint")
	signLimit.MaxSize = Vector2.new(math.huge, 74)
	signLimit.Parent = sign
	label(sign, T(zone.NameKey), UDim2.fromScale(0.92, 0.55), UDim2.fromScale(0.04, 0.06), Theme.Text, 26)
	local needLabel = label(
		sign,
		T("SeaMap_Power", { Format.short(need) }),
		UDim2.fromScale(0.5, 0.36),
		UDim2.fromScale(0.32, 0.6),
		Theme.Coins,
		20
	)
	needLabel.TextXAlignment = Enum.TextXAlignment.Left
	local strengthIcon = PixelIcons.Create("strength")
	if strengthIcon then
		strengthIcon.AnchorPoint = Vector2.new(1, 0.5)
		strengthIcon.Position = UDim2.fromScale(0.3, 0.78)
		strengthIcon.Size = UDim2.fromScale(0.3, 0.3)
		strengthIcon.ZIndex = 6
		strengthIcon.Parent = sign
	end

	-- bloqueada: escurece e mostra o cadeado na margem
	local lock = frame(band, "Lock", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 8)
	lock.BackgroundTransparency = 0.5
	local lockIcon = PixelIcons.Create("lock")
	if lockIcon then
		lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		lockIcon.Position = UDim2.fromScale(1 - BANK / 2, 0.5)
		lockIcon.Size = UDim2.fromScale(0.35, 0.35)
		lockIcon.ZIndex = 9
		lockIcon.Parent = lock
	end

	local targetStroke = Instance.new("UIStroke")
	targetStroke.Thickness = 4
	targetStroke.Color = TARGET_COLOR
	targetStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	targetStroke.Enabled = false
	targetStroke.Parent = water
	local selectStroke = Instance.new("UIStroke")
	selectStroke.Thickness = 3
	selectStroke.Color = Color3.new(1, 1, 1)
	selectStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	selectStroke.Enabled = false
	selectStroke.Parent = band

	local tagBox, tag = pill(
		band,
		"",
		UDim2.fromScale(BANK * 0.95, 0.28),
		UDim2.fromScale(BANK / 2, 0.5),
		Theme.PanelDeep,
		TARGET_COLOR,
		18
	)
	tag.TextColor3 = TARGET_COLOR
	tag.Position = UDim2.fromScale(0.42, 0.12)
	tag.Size = UDim2.fromScale(0.54, 0.76)
	local targetIcon = PixelIcons.Create("target")
	if targetIcon then
		targetIcon.AnchorPoint = Vector2.new(0, 0.5)
		targetIcon.Position = UDim2.fromScale(0.06, 0.5)
		targetIcon.Size = UDim2.fromScale(0.62, 0.62)
		targetIcon.ZIndex = 8
		targetIcon.Parent = tagBox
	end
	tagBox.Visible = false

	local button = Instance.new("TextButton")
	button.Name = "Hit"
	button.BackgroundTransparency = 1
	button.Text = ""
	button.Size = UDim2.fromScale(1, 1)
	button.ZIndex = 10
	button.Parent = band
	button.Activated:Connect(function()
		onSelect(zone)
	end)

	return {
		zone = zone,
		frame = band,
		water = water,
		targetStroke = targetStroke,
		selectStroke = selectStroke,
		lock = lock,
		tag = tag,
	}
end

---------------------------------------------------------------------
-- Tela
---------------------------------------------------------------------

function SeaMapView.Create(parent: Instance, callbacks: Callbacks): View
	local screen = Instance.new("ScreenGui")
	screen.Name = "SeaMapGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true -- o fundo cobre a tela toda; o conteúdo desce abaixo dos botões do Roblox
	screen.DisplayOrder = 8
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = parent

	local overlay = frame(screen, "SeaMap", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Theme.PanelDeep)
	overlay.BackgroundTransparency = 0.12
	overlay.Visible = false

	-- barra de cima: título, saltos rápidos e fechar
	local header =
		frame(overlay, "Header", UDim2.new(0.015, 0, 0, 62), UDim2.new(0.97, 0, 0.075, 0), Theme.Background)
	Theme.pixelCorner(header, 4)
	Theme.stroke(header, 3)
	Theme.pixelBevel(header, Theme.Background)
	local title = label(
		header,
		T("SeaMap_Title"),
		UDim2.fromScale(0.28, 0.7),
		UDim2.fromScale(0.015, 0.15),
		Theme.Coins,
		34
	)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local mapFrame = frame(
		overlay,
		"MapFrame",
		UDim2.new(0.015, 0, 0.075, 74),
		UDim2.new(0.555, 0, 0.925, -86),
		Theme.Background
	)
	Theme.pixelCorner(mapFrame, 4)
	Theme.stroke(mapFrame, 3)
	local canvas = Instance.new("ScrollingFrame")
	canvas.Name = "Canal"
	canvas.Position = UDim2.fromScale(0.015, 0.012)
	canvas.Size = UDim2.fromScale(0.97, 0.976)
	canvas.BackgroundColor3 = Theme.PanelDeep
	canvas.BorderSizePixel = 0
	canvas.CanvasSize = UDim2.fromScale(0, CANVAS_SCALE)
	canvas.ScrollingDirection = Enum.ScrollingDirection.Y
	canvas.ScrollBarThickness = 8
	canvas.ScrollBarImageColor3 = Theme.Coins
	canvas.ClipsDescendants = true
	canvas.Parent = mapFrame

	local viewing: Zones.Zone = Zones.List[1]
	local lastPower, lastTarget, lastAuto = 0, Zones.List[1], true
	local bands: { Band } = {}
	local view: View

	local function scrollTo(distanceMid: number)
		local h = canvas.AbsoluteCanvasSize.Y
		local window = canvas.AbsoluteWindowSize.Y
		local y = yOf(distanceMid) * h - window / 2
		canvas.CanvasPosition = Vector2.new(0, math.clamp(y, 0, math.max(0, h - window)))
	end

	for _, zone in Zones.List do
		table.insert(
			bands,
			buildBand(canvas, zone, function(z)
				view:SelectZone(z, lastPower, lastTarget, lastAuto)
			end)
		)
	end

	-- portal da Galáxia no topo
	local portal = frame(
		canvas,
		"EndPortal",
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, yOf(Zones.SeaEndDistance)),
		Color3.fromHex("#2A1B5A")
	)
	Theme.gradient(portal, Color3.fromHex("#7C4DFF"), Color3.fromHex("#1A0B3D"))
	pill(
		portal,
		T("SeaMap_EndPortal"),
		UDim2.fromScale(0.6, 0.35),
		UDim2.fromScale(0.5, 0.55),
		Theme.PanelDeep,
		Color3.fromHex("#B388FF"),
		22
	)

	-- doca embaixo: tábuas e a linha amarela
	local dockTop = yOf(0)
	local dock = frame(
		canvas,
		"Dock",
		UDim2.fromScale(0, dockTop),
		UDim2.fromScale(1, 1 - dockTop),
		Theme.darken(WOOD, 0.35)
	)
	for i = 0, 5 do
		frame(
			dock,
			"Plank",
			UDim2.fromScale(BANK, 0.08 + i * 0.15),
			UDim2.fromScale(1 - BANK * 2, 0.11),
			if i % 2 == 0 then WOOD else WOOD_DARK,
			2
		)
	end
	frame(dock, "YellowLine", UDim2.fromScale(BANK, 0.03), UDim2.new(1 - BANK * 2, 0, 0, 5), TARGET_COLOR, 3)
	pill(
		dock,
		T("SeaMap_Dock"),
		UDim2.fromScale(0.34, 0.24),
		UDim2.fromScale(0.5, 0.6),
		Theme.PanelDeep,
		WOOD,
		24
	)

	-- linha do alcance máximo da Força atual
	local reach = frame(canvas, "Reach", UDim2.fromScale(0, 0.5), UDim2.new(1, 0, 0, 3), REACH_COLOR, 11)
	reach.AnchorPoint = Vector2.new(0, 0.5)
	local reachPill = pill(
		reach,
		T("SeaMap_Reach"),
		UDim2.new(BANK * 0.95, 0, 0, 24),
		UDim2.new(1 - BANK / 2, 0, 0, 0), -- na margem direita, sem tampar a placa da área
		Theme.PanelDeep,
		REACH_COLOR,
		16
	)
	reachPill.ZIndex = 12

	-- saltos rápidos no cabeçalho
	local function jump(text: string, color: Color3, x: number, fn: () -> ())
		local b = Components.Button(text, color, fn)
		b.AnchorPoint = Vector2.new(0, 0.5)
		b.Position = UDim2.fromScale(x, 0.5)
		b.Size = UDim2.fromScale(0.12, 0.72)
		b.Parent = header
	end
	jump(T("SeaMap_JumpDock"), WOOD, 0.33, function()
		scrollTo(0)
	end)
	jump(T("SeaMap_JumpTarget"), Color3.fromHex("#E8730C"), 0.465, function()
		scrollTo((lastTarget.MinDistance + zoneEnd(lastTarget)) / 2)
	end)
	jump(T("SeaMap_JumpEnd"), Color3.fromHex("#5E35B1"), 0.6, function()
		scrollTo(Zones.SeaEndDistance)
	end)
	local close = Components.Button(T("SeaMap_Close"), Theme.Error, callbacks.OnClose)
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.fromScale(0.99, 0.5)
	close.Size = UDim2.fromScale(0.14, 0.72)
	close.Parent = header

	---------------------------------------------------------------------
	-- Painel da área (direita)
	---------------------------------------------------------------------

	local panel = frame(
		overlay,
		"Detail",
		UDim2.new(0.585, 0, 0.075, 74),
		UDim2.new(0.4, 0, 0.925, -86),
		Theme.Background
	)
	Theme.pixelCorner(panel, 4)
	Theme.stroke(panel, 3)

	local head = frame(panel, "Head", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.17), Theme.Accent, 2)
	local headGradient = Theme.gradient(head, Color3.new(1, 1, 1), Color3.new(0.6, 0.6, 0.6))
	local zoneName = label(head, "", UDim2.fromScale(0.66, 0.5), UDim2.fromScale(0.04, 0.1), Theme.Text, 34)
	zoneName.TextXAlignment = Enum.TextXAlignment.Left
	local range = label(head, "", UDim2.fromScale(0.66, 0.28), UDim2.fromScale(0.04, 0.62), Theme.Text, 18)
	range.Font = Theme.TextFont
	range.TextXAlignment = Enum.TextXAlignment.Left
	local _, income = pill(
		head,
		"",
		UDim2.fromScale(0.24, 0.5),
		UDim2.fromScale(0.84, 0.5),
		Theme.PanelDeep,
		Theme.Coins,
		22
	)
	income.TextColor3 = Theme.Coins

	local statusBox, status = pill(
		panel,
		"",
		UDim2.fromScale(0.92, 0.07),
		UDim2.fromScale(0.5, 0.225),
		Theme.PanelDeep,
		Theme.Success,
		20
	)

	local petsTitle = label(
		panel,
		T("SeaMap_Pets"),
		UDim2.fromScale(0.6, 0.05),
		UDim2.fromScale(0.04, 0.28),
		Theme.Coins,
		20
	)
	petsTitle.TextXAlignment = Enum.TextXAlignment.Left
	local discovered =
		label(panel, "", UDim2.fromScale(0.3, 0.05), UDim2.fromScale(0.66, 0.28), Theme.SubText, 20)
	discovered.TextXAlignment = Enum.TextXAlignment.Right

	local pets = Components.Scroll(panel, UDim2.fromScale(0.92, 0.42), UDim2.fromScale(0.04, 0.34))
	Components.ResponsiveGrid(pets, 3, 1.15, 6)

	local hint =
		label(panel, "", UDim2.fromScale(0.92, 0.07), UDim2.fromScale(0.04, 0.765), Theme.SubText, 18)
	hint.Font = Theme.TextFont
	hint.TextWrapped = true

	local choose = Components.Button(T("SeaMap_Choose"), Theme.Accent, function()
		if lastPower > viewing.MinDistance then
			callbacks.OnChooseZone(viewing.Id)
		end
	end)
	choose.Position = UDim2.fromScale(0.04, 0.845)
	choose.Size = UDim2.fromScale(0.6, 0.12)
	choose.Parent = panel
	local auto = Components.Button(T("SeaMap_AutoTag"), Theme.PanelLight, callbacks.OnAuto)
	auto.Position = UDim2.fromScale(0.67, 0.845)
	auto.Size = UDim2.fromScale(0.29, 0.12)
	auto.Parent = panel

	local shownPetsFor = ""
	local function showPets(zone: Zones.Zone, force: boolean)
		if zone.Id == shownPetsFor and not force then
			return
		end
		shownPetsFor = zone.Id
		for _, child in pets:GetChildren() do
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
			local card = Instance.new("Frame")
			card.Name = def.Id
			card.LayoutOrder = order
			card.BorderSizePixel = 0
			card.BackgroundColor3 = if isKnown then Theme.darken(rarity.Color, 0.6) else Theme.Panel
			Theme.pixelCorner(card, 4)
			Theme.stroke(card, 2, if isKnown then rarity.Color else Theme.PanelLight)
			local holder =
				frame(card, "Holder", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.74), Color3.new(), 2)
			holder.BackgroundTransparency = 1
			local model = CharacterFactory.create(
				def.Id,
				{ showName = false, silhouette = not isKnown, noEffects = true }
			)
			local viewport = Components.ModelViewport(model, 0.75)
			viewport.Parent = holder
			if not isKnown then
				viewport.Ambient = Color3.new(0, 0, 0)
				viewport.LightColor = Color3.new(0, 0, 0)
			end
			local name = label(
				card,
				if isKnown then def.Name else T(rarity.NameKey),
				UDim2.fromScale(0.92, 0.22),
				UDim2.fromScale(0.04, 0.75),
				rarity.Color,
				16
			)
			name.ZIndex = 3
			card.Parent = pets
		end
		discovered.Text = T("SeaMap_Discovered", { known, #list })
	end

	local function render(forcePets: boolean)
		local power = lastPower
		for _, band in bands do
			local zone = band.zone
			band.lock.Visible = power <= zone.MinDistance
			local isTarget = zone == lastTarget
			band.targetStroke.Enabled = isTarget
			band.tag.Parent.Visible = isTarget
			band.tag.Text = if isTarget and lastAuto then T("SeaMap_AutoTag") else ""
			band.selectStroke.Enabled = zone == viewing and not isTarget
			band.frame.ZIndex = if isTarget or zone == viewing then 3 else 1
		end
		reach.Position = UDim2.fromScale(0, yOf(math.min(power, Zones.SeaEndDistance)))

		-- painel
		local zone = viewing
		head.BackgroundColor3 = zone.ThemeColor
		headGradient.Enabled = true
		zoneName.Text = T(zone.NameKey)
		range.Text = T("SeaMap_Range", { Format.short(zone.MinDistance), Format.short(zoneEnd(zone)) })
		income.Text = T("SeaMap_IncomeMult", { Format.short(zone.IncomeScale) })
		local locked = power <= zone.MinDistance
		local stroke = statusBox:FindFirstChildOfClass("UIStroke") :: UIStroke
		if locked then
			status.Text = T("SeaMap_Need", { Format.short(Training.required(zone)) })
			status.TextColor3 = Theme.Error
			stroke.Color = Theme.Error
		else
			status.Text = T("SeaMap_InReach")
			status.TextColor3 = Theme.Success
			stroke.Color = Theme.Success
		end
		local needed = Formulas.meterToReach(zone, power)
		hint.Text = if locked
			then T("Train_Hint")
			elseif needed <= 0 then T("SeaMap_HintAny")
			else T("SeaMap_Hint", { needed })
		local isTarget = zone == lastTarget and not lastAuto
		choose.Visible = not locked
		choose.Text = if isTarget then T("SeaMap_Chosen") else T("SeaMap_Choose")
		Components.SetButtonColor(choose, if isTarget then Theme.Success else Theme.Accent)
		auto.Visible = not lastAuto
		showPets(zone, forcePets)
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
		scrollTo((zone.MinDistance + zoneEnd(zone)) / 2)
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
