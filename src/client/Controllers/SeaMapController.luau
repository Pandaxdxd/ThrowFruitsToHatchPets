--!strict
-- Mapa do Mar 🗺️ (ferramenta da hotbar 2). Mostra o canal visto de cima, com as áreas uma atrás da
-- outra, da doca (embaixo) até a Galáxia (em cima). Tocar numa área mostra os animais dela (silhueta se
-- o jogador ainda não registrou no Índice). "Pescar aqui" escolhe a área: se o medidor de força alcança o
-- começo dela, a isca cai dentro dela; se ficar curto, cai antes. O servidor decide (FishingService).
-- Sem área escolhida, vale o automático: a mais longe que a força alcança.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Factories.CharacterFactory)
local Characters = require(Shared.Characters)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Training = require(Shared.Training)
local Zones = require(Shared.Zones)

local DataController = require(script.Parent.DataController)
local FishingController = require(script.Parent.FishingController)
local Components = require(script.Parent.Parent.UI.Components)
local Theme = require(script.Parent.Parent.UI.Theme)

local SeaMapController = {}

local T = Localization.T
local player = Players.LocalPlayer

local TOOL_NAME = "Mapa"
local DOCK_LENGTH = 150 -- studs de "doca" desenhados embaixo do mapa
local CANVAS_SCALE = 7 -- altura do mapa = 7 telas do quadro (as áreas pequenas continuam legíveis)
local TARGET_COLOR = Color3.fromHex("#FFE066")
local REACH_COLOR = Color3.fromHex("#FF5A2E")

type Band = {
	zone: Zones.Zone,
	button: TextButton,
	stroke: UIStroke,
	lock: TextLabel,
	badge: TextLabel,
}

local screen: ScreenGui
local overlay: Frame
local mapScroll: ScrollingFrame
local reachLine: Frame
local bands: { Band } = {}
local detailName: TextLabel
local detailRange: TextLabel
local detailStatus: TextLabel
local detailHint: TextLabel
local petsScroll: ScrollingFrame
local chooseButton: TextButton
local autoButton: TextButton
local isOpen = false
local viewing: Zones.Zone = Zones.List[1]
local hiddenGuis: { ScreenGui } = {}

-- Esconde o resto da interface enquanto o mapa está aberto (e devolve ao fechar).
local function hideOtherGuis(hide: boolean)
	if hide then
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		for _, gui in if playerGui then playerGui:GetChildren() else {} do
			if gui:IsA("ScreenGui") and gui ~= screen and gui.Enabled then
				gui.Enabled = false
				table.insert(hiddenGuis, gui)
			end
		end
	else
		for _, gui in hiddenGuis do
			if gui.Parent then
				gui.Enabled = true
			end
		end
		table.clear(hiddenGuis)
	end
end

local function controls(): any?
	local module = player:FindFirstChild("PlayerScripts")
		and player.PlayerScripts:FindFirstChild("PlayerModule")
	if not module then
		return nil
	end
	local ok, playerModule = pcall(require, module)
	return if ok and playerModule then (playerModule :: any):GetControls() else nil
end

-- Posição vertical (0 = topo do mapa, 1 = embaixo) de uma distância do mar.
local function yOf(distance: number): number
	return 1 - (distance + DOCK_LENGTH) / (Zones.SeaEndDistance + DOCK_LENGTH)
end

local function zoneEnd(zone: Zones.Zone): number
	return if zone.Order == #Zones.List then Zones.SeaEndDistance else zone.MaxDistance
end

-- Área para onde a isca vai agora: a escolhida (se alcança) ou a mais longe que a força alcança.
local function currentTarget(power: number): (Zones.Zone, boolean)
	local chosen = Formulas.targetZone(DataController:Get(), power)
	if chosen then
		return chosen, false
	end
	return Zones.forDistance(math.min(power, Zones.SeaEndDistance) - 1), true
end

local function text(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	color: Color3?,
	maxSize: number?
): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.Font = Theme.TitleFont
	label.TextScaled = true
	label.TextColor3 = color or Theme.Text
	label.Text = ""
	Theme.textStroke(label, 2)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize or 40
	limit.Parent = label
	label.Parent = parent
	return label
end

---------------------------------------------------------------------
-- Painel da área (direita)
---------------------------------------------------------------------

local function showPets(zone: Zones.Zone)
	for _, child in petsScroll:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local index = DataController:Get("Index") or {}
	for order, def in Characters.ByZone[zone.Id] or {} do
		local known = index[def.Id] == true
		local rarity = Rarities.get(def.Rarity)
		local card = Instance.new("Frame")
		card.Name = def.Id
		card.LayoutOrder = order
		card.BackgroundColor3 = if known then Theme.darken(rarity.Color, 0.55) else Theme.Panel
		Theme.corner(card, 0.12)
		Theme.stroke(card, 2, if known then rarity.Color else Theme.PanelLight)
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromScale(1, 0.74)
		holder.Parent = card
		local model =
			CharacterFactory.create(def.Id, { showName = false, silhouette = not known, noEffects = true })
		local viewport = Components.ModelViewport(model, 0.75)
		viewport.Parent = holder
		if not known then
			viewport.Ambient = Color3.new(0, 0, 0)
			viewport.LightColor = Color3.new(0, 0, 0)
		end
		local name = text(card, UDim2.fromScale(0.92, 0.24), UDim2.fromScale(0.04, 0.74), rarity.Color, 18)
		name.Text = if known then def.Name else T(rarity.NameKey)
		card.Parent = petsScroll
	end
end

local function showZone(zone: Zones.Zone)
	viewing = zone
	local power = FishingController:GetPower()
	local target, auto = currentTarget(power)
	local locked = power <= zone.MinDistance
	detailName.Text = T(zone.NameKey)
	detailName.TextColor3 = zone.ThemeColor
	detailRange.Text = T("SeaMap_Range", { Format.short(zone.MinDistance), Format.short(zoneEnd(zone)) })
	if locked then
		detailStatus.Text = T("SeaMap_Need", { Format.short(Training.required(zone)) })
		detailStatus.TextColor3 = Theme.Error
	else
		detailStatus.Text = T("SeaMap_InReach")
		detailStatus.TextColor3 = Theme.Success
	end
	local isTarget = target == zone and not auto
	local needed = Formulas.meterToReach(zone, power)
	detailHint.Text = if locked
		then ""
		elseif needed <= 0 then T("SeaMap_HintAny")
		else T("SeaMap_Hint", { needed })
	chooseButton.Visible = not locked
	chooseButton.Text = if isTarget then T("SeaMap_Chosen") else T("SeaMap_Choose")
	Components.SetButtonColor(chooseButton, if isTarget then Theme.Success else Theme.Accent)
	autoButton.Visible = not auto
	showPets(zone)
end

---------------------------------------------------------------------
-- Mapa (esquerda)
---------------------------------------------------------------------

local function refresh()
	local power = FishingController:GetPower()
	local target, auto = currentTarget(power)
	for _, band in bands do
		local locked = power <= band.zone.MinDistance
		band.lock.Visible = locked
		band.stroke.Enabled = band.zone == target
		band.button.ZIndex = if band.zone == target then 3 else 1 -- borda amarela por cima das vizinhas
		band.badge.Visible = band.zone == target
		band.badge.Text = if auto then "🎯 " .. T("SeaMap_AutoTag") else "🎯"
	end
	reachLine.Position = UDim2.fromScale(0, yOf(math.min(power, Zones.SeaEndDistance)))
	if isOpen then
		showZone(viewing)
	end
end

local function scrollTo(zone: Zones.Zone)
	local canvas = mapScroll.AbsoluteCanvasSize.Y
	local middle = (yOf(zone.MinDistance) + yOf(zoneEnd(zone))) / 2
	local y = middle * canvas - mapScroll.AbsoluteWindowSize.Y / 2
	mapScroll.CanvasPosition =
		Vector2.new(0, math.clamp(y, 0, math.max(0, canvas - mapScroll.AbsoluteWindowSize.Y)))
end

local function buildBand(zone: Zones.Zone)
	local top, bottom = yOf(zoneEnd(zone)), yOf(zone.MinDistance)
	local button = Instance.new("TextButton")
	button.Name = zone.Id
	button.AutoButtonColor = false
	button.Text = ""
	button.BorderSizePixel = 0
	button.Position = UDim2.fromScale(0, top)
	button.Size = UDim2.fromScale(1, bottom - top)
	button.BackgroundColor3 = Theme.darken(zone.ThemeColor, 0.35) -- margens
	button.Parent = mapScroll
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 4
	stroke.Color = TARGET_COLOR
	stroke.Enabled = false
	stroke.Parent = button

	local water = Instance.new("Frame")
	water.Name = "Water"
	water.BorderSizePixel = 0
	water.Position = UDim2.fromScale(0.2, 0)
	water.Size = UDim2.fromScale(0.6, 1)
	water.BackgroundColor3 = zone.WaterColor
	water.Parent = button
	-- portal da área (linha clara no começo dela)
	local gate = Instance.new("Frame")
	gate.Name = "Gate"
	gate.BorderSizePixel = 0
	gate.AnchorPoint = Vector2.new(0, 1)
	gate.Position = UDim2.fromScale(0, 1)
	gate.Size = UDim2.new(1, 0, 0, 3)
	gate.BackgroundColor3 = Theme.lighten(zone.ThemeColor, 0.3)
	gate.Parent = button

	local name = text(water, UDim2.fromScale(0.9, 0.42), UDim2.fromScale(0.05, 0.12), Theme.Text, 30)
	name.Text = T(zone.NameKey)
	local power = text(water, UDim2.fromScale(0.6, 0.26), UDim2.fromScale(0.2, 0.58), Theme.Coins, 22)
	power.Text = T("SeaMap_Power", { Format.short(Training.required(zone)) })

	local lock = text(button, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), Theme.Text, 34)
	lock.BackgroundTransparency = 0.45
	lock.BackgroundColor3 = Color3.new(0, 0, 0)
	lock.Text = "🔒"
	lock.Visible = false

	local badge = text(button, UDim2.fromScale(0.19, 0.5), UDim2.fromScale(0.805, 0.25), TARGET_COLOR, 24)
	badge.Visible = false

	button.Activated:Connect(function()
		showZone(zone)
	end)
	table.insert(bands, { zone = zone, button = button, stroke = stroke, lock = lock, badge = badge })
end

---------------------------------------------------------------------
-- Abrir / fechar
---------------------------------------------------------------------

local function unequip()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:UnequipTools()
	end
end

function SeaMapController:Close()
	if not isOpen then
		return
	end
	isOpen = false
	player:SetAttribute("ScopeOpen", false) -- o FishingController não lança com o mapa aberto
	overlay.Visible = false
	hideOtherGuis(false)
	local c = controls()
	if c then
		c:Enable()
	end
end

function SeaMapController:Open()
	if isOpen then
		return
	end
	isOpen = true
	player:SetAttribute("ScopeOpen", true)
	overlay.Visible = true
	hideOtherGuis(true)
	local c = controls()
	if c then
		c:Disable()
	end
	local target = currentTarget(FishingController:GetPower())
	viewing = target
	refresh()
	task.defer(scrollTo, target)
end

---------------------------------------------------------------------
-- Construção da UI
---------------------------------------------------------------------

local function buildGui()
	screen = Instance.new("ScreenGui")
	screen.Name = "SeaMapGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 8
	screen.Parent = player:WaitForChild("PlayerGui")

	overlay = Instance.new("Frame")
	overlay.Name = "SeaMap"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Theme.Background
	overlay.BackgroundTransparency = 0.25
	overlay.Visible = false
	overlay.Parent = screen

	local title = text(overlay, UDim2.fromScale(0.5, 0.07), UDim2.fromScale(0.25, 0.025), Theme.Coins, 46)
	title.Text = T("SeaMap_Title")

	local close = Components.Button(T("SeaMap_Close"), Theme.Error, unequip)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(0.975, 0.03)
	close.Size = UDim2.fromScale(0.13, 0.07)
	close.Parent = overlay

	-- Mapa do canal (esquerda): rola para cima e para baixo
	local mapFrame = Instance.new("Frame")
	mapFrame.Name = "MapFrame"
	mapFrame.Position = UDim2.fromScale(0.03, 0.12)
	mapFrame.Size = UDim2.fromScale(0.5, 0.84)
	mapFrame.BackgroundColor3 = Theme.Panel
	Theme.corner(mapFrame, 0.03)
	Theme.stroke(mapFrame, 3, Theme.Stroke)
	mapFrame.Parent = overlay

	mapScroll = Instance.new("ScrollingFrame")
	mapScroll.Name = "Map"
	mapScroll.Position = UDim2.fromScale(0.02, 0.015)
	mapScroll.Size = UDim2.fromScale(0.96, 0.97)
	mapScroll.BackgroundTransparency = 1
	mapScroll.BorderSizePixel = 0
	mapScroll.CanvasSize = UDim2.fromScale(0, CANVAS_SCALE)
	mapScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	mapScroll.ScrollBarThickness = 10
	mapScroll.ScrollBarImageColor3 = Theme.Coins
	mapScroll.ClipsDescendants = true
	mapScroll.Parent = mapFrame

	for _, zone in Zones.List do
		buildBand(zone)
	end

	-- Doca embaixo (onde o jogador está)
	local dock = Instance.new("Frame")
	dock.Name = "Dock"
	dock.BorderSizePixel = 0
	dock.Position = UDim2.fromScale(0, yOf(0))
	dock.Size = UDim2.fromScale(1, 1 - yOf(0))
	dock.BackgroundColor3 = Color3.fromHex("#8D5A2B")
	dock.Parent = mapScroll
	local dockLabel = text(dock, UDim2.fromScale(0.6, 0.5), UDim2.fromScale(0.2, 0.25), Theme.Text, 30)
	dockLabel.Text = T("SeaMap_Dock")

	-- Linha do alcance máximo da força atual
	reachLine = Instance.new("Frame")
	reachLine.Name = "Reach"
	reachLine.AnchorPoint = Vector2.new(0, 0.5)
	reachLine.BorderSizePixel = 0
	reachLine.Size = UDim2.new(1, 0, 0, 4)
	reachLine.BackgroundColor3 = REACH_COLOR
	reachLine.ZIndex = 5
	reachLine.Parent = mapScroll
	local reachLabel = text(reachLine, UDim2.new(0.4, 0, 0, 26), UDim2.new(0.01, 0, 0, -28), REACH_COLOR, 22)
	reachLabel.TextXAlignment = Enum.TextXAlignment.Left
	reachLabel.ZIndex = 5
	reachLabel.Text = T("SeaMap_Reach")

	-- Painel da área (direita)
	local panel = Instance.new("Frame")
	panel.Name = "Detail"
	panel.Position = UDim2.fromScale(0.55, 0.12)
	panel.Size = UDim2.fromScale(0.42, 0.84)
	panel.BackgroundColor3 = Theme.Panel
	Theme.corner(panel, 0.03)
	Theme.stroke(panel, 3, Theme.Stroke)
	panel.Parent = overlay

	detailName = text(panel, UDim2.fromScale(0.9, 0.09), UDim2.fromScale(0.05, 0.02), Theme.Text, 40)
	detailRange = text(panel, UDim2.fromScale(0.9, 0.05), UDim2.fromScale(0.05, 0.115), Theme.SubText, 24)
	detailStatus = text(panel, UDim2.fromScale(0.9, 0.05), UDim2.fromScale(0.05, 0.17), Theme.Success, 24)
	local petsTitle = text(panel, UDim2.fromScale(0.9, 0.045), UDim2.fromScale(0.05, 0.235), Theme.Coins, 22)
	petsTitle.Text = T("SeaMap_Pets")

	petsScroll = Components.Scroll(panel, UDim2.fromScale(0.9, 0.43), UDim2.fromScale(0.05, 0.285))
	Components.ResponsiveGrid(petsScroll, 3, 1.15, 6)

	detailHint = text(panel, UDim2.fromScale(0.9, 0.08), UDim2.fromScale(0.05, 0.725), Theme.SubText, 20)
	detailHint.Font = Theme.TextFont
	detailHint.TextWrapped = true

	chooseButton = Components.Button(T("SeaMap_Choose"), Theme.Accent, function()
		if FishingController:GetPower() > viewing.MinDistance then
			Components.Invoke("SelectTargetZone", viewing.Id)
		end
	end)
	chooseButton.Position = UDim2.fromScale(0.05, 0.815)
	chooseButton.Size = UDim2.fromScale(0.9, 0.08)
	chooseButton.Parent = panel

	autoButton = Components.Button(T("SeaMap_Auto"), Theme.PanelLight, function()
		Components.Invoke("SelectTargetZone", "")
	end)
	autoButton.Position = UDim2.fromScale(0.15, 0.905)
	autoButton.Size = UDim2.fromScale(0.7, 0.065)
	autoButton.Parent = panel
end

function SeaMapController:Init()
	buildGui()

	UserInputService.InputBegan:Connect(function(input, processed)
		if
			isOpen
			and not processed
			and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Q)
		then
			unequip()
		end
	end)

	-- Atualiza quando muda a área escolhida, a vara (força) ou o Índice (silhuetas)
	for _, path in { "TargetZone", "Index" } do
		DataController:OnChanged(path, function()
			refresh()
		end)
	end
	-- A Força sobe a cada segundo no treino: só redesenha quando uma área nova entra no alcance
	local reachable = -1
	DataController:OnChanged("Strength", function()
		local power = FishingController:GetPower()
		local count = 0
		for _, zone in Zones.List do
			if power > zone.MinDistance then
				count += 1
			end
		end
		if count ~= reachable then
			reachable = count
			refresh()
		end
	end)

	-- O mapa é a ferramenta da hotbar 2: na mão = aberto; guardado = fechado
	local function watch(character: Model)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child.Name == TOOL_NAME then
				SeaMapController:Open()
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") and child.Name == TOOL_NAME then
				SeaMapController:Close()
			end
		end)
	end
	player.CharacterAdded:Connect(function(character)
		SeaMapController:Close()
		watch(character)
	end)
	if player.Character then
		watch(player.Character)
	end
end

return SeaMapController
