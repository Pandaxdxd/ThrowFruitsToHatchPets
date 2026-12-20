--!strict
-- HUD principal no estilo do Figma ("Componentes da Doca"):
-- topo-esquerdo com pílulas azul-petróleo de Moedas (+/s) e Força (bíceps pixel),
-- topo-centro com banner roxo do Evento Celestial (ovo + troféu pixel),
-- esquerda com "MENU DA DOCA" + grade 3x3 de quadrados pastéis,
-- direita com cartão creme "PRÓXIMA FASE" + barra de progresso + botão Auto integrado,
-- e embaixo a Hotbar personalizada ([1] Vara em 3D + [2] Mapa pixel).
-- Mantém todas as chamadas aos controllers e a tabela `windows` (AGENTS.md §7.3).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Localization = require(Shared.Localization)
local Rods = require(Shared.Rods)
local Training = require(Shared.Training)
local Zones = require(Shared.Zones)

local AdminWindow = require(script.Parent.AdminWindow)
local Components = require(script.Parent.Components)
local IndexWindow = require(script.Parent.IndexWindow)
local InventoryWindow = require(script.Parent.InventoryWindow)
local PixelIcons = require(script.Parent.PixelIcons)
local RebirthWindow = require(script.Parent.RebirthWindow)
local RodShopWindow = require(script.Parent.RodShopWindow)
local SettingsWindow = require(script.Parent.SettingsWindow)
local ShopWindow = require(script.Parent.ShopWindow)
local StoreWindow = require(script.Parent.StoreWindow)
local Theme = require(script.Parent.Theme)
local UpgradesWindow = require(script.Parent.UpgradesWindow)

local Controllers = script.Parent.Parent.Controllers
local DataController = require(Controllers.DataController)
local FishingController = require(Controllers.FishingController)
local NotificationController = require(Controllers.NotificationController)
local WorldController = require(Controllers.WorldController)

local HUD = {}

local ROD_TOOL = "FishingRod"
local MAP_TOOL = "Mapa"

local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local connections: { any } = {}
local windows: { [string]: Components.Window } = {}

local function track(connection: any)
	table.insert(connections, connection)
end

local function cleanup()
	for _, connection in connections do
		if
			typeof(connection) == "RBXScriptConnection"
			or (type(connection) == "table" and connection.Disconnect)
		then
			connection:Disconnect()
		end
	end
	connections = {}
	windows = {}
	if gui then
		gui:Destroy()
		gui = nil
	end
end

local function makeDarkPill(parent: Instance, name: string): Frame
	local pill = Instance.new("Frame")
	pill.Name = name
	pill.BackgroundColor3 = Theme.Panel
	pill.BackgroundTransparency = 0.02
	pill.BorderSizePixel = 0
	pill.Parent = parent
	Theme.corner(pill, nil, 12)
	Theme.stroke(pill, 2.5, Theme.Stroke)
	Theme.gradient(pill, Theme.PanelLight, Theme.Background)
	Theme.pixelBevel(pill, Theme.Background, 3)
	return pill
end

local function buildCoins(root: ScreenGui)
	local T = Localization.T

	-- Pílula superior de Moedas + selo +/s embutido à direita (Figma Frame 1/4)
	local panel = makeDarkPill(root, "Coins")
	panel.Position = UDim2.fromScale(0.012, 0.018)
	panel.Size = UDim2.fromScale(0.365, 0.068)
	panel.SizeConstraint = Enum.SizeConstraint.RelativeYY

	local coinIcon = PixelIcons.Create("coin")
	if coinIcon then
		coinIcon.AnchorPoint = Vector2.new(0, 0.5)
		coinIcon.Position = UDim2.fromScale(0.045, 0.48)
		coinIcon.Size = UDim2.fromScale(0.68, 0.68)
		coinIcon.ZIndex = 3
		coinIcon.Parent = panel
	end

	local amount = Components.Label({
		Name = "Amount",
		Text = "0",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.41, 0.72),
		Position = UDim2.fromScale(0.215, 0.12),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 30,
		Stroke = true,
		Parent = panel,
	})
	amount.ZIndex = 3

	local incomeBadge = Instance.new("Frame")
	incomeBadge.Name = "IncomeBadge"
	incomeBadge.AnchorPoint = Vector2.new(1, 0.5)
	incomeBadge.BackgroundColor3 = Theme.PanelDeep
	incomeBadge.BorderSizePixel = 0
	incomeBadge.Position = UDim2.fromScale(0.965, 0.48)
	incomeBadge.Size = UDim2.fromScale(0.34, 0.62)
	incomeBadge.ZIndex = 3
	incomeBadge.Parent = panel
	Theme.corner(incomeBadge, nil, 8)
	Theme.stroke(incomeBadge, 1.5, Theme.Stroke)

	local income = Components.Label({
		Name = "Income",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Secondary,
		Size = UDim2.fromScale(0.9, 0.84),
		Position = UDim2.fromScale(0.05, 0.08),
		MaxSize = 15,
		Stroke = false,
		Parent = incomeBadge,
	})
	income.ZIndex = 4

	local shown = Instance.new("NumberValue")
	shown.Value = DataController:Get("Coins") or 0
	shown.Parent = panel
	local function render()
		amount.Text = Format.short(math.floor(shown.Value))
	end
	track(shown.Changed:Connect(render))
	render()
	local lastTarget = shown.Value
	track(DataController:OnChanged("Coins", function(value)
		local target = tonumber(value) or 0
		local bump = target > lastTarget and target - lastTarget > 0
		lastTarget = target
		TweenService:Create(shown, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Value = target }):Play()
		if bump then
			Theme.press(amount)
		end
	end))

	local function renderIncome()
		local value = player:GetAttribute("Income")
		income.Text = T("HUD_PerSecond", { Format.short(tonumber(value) or 0) })
	end
	track(player:GetAttributeChangedSignal("Income"):Connect(renderIncome))
	renderIncome()

	-- Pílula de Força logo abaixo das moedas (bíceps pixel + valor + etiqueta FORÇA)
	local powerPanel = makeDarkPill(root, "Power")
	powerPanel.Position = UDim2.fromScale(0.012, 0.098)
	powerPanel.Size = UDim2.fromScale(0.285, 0.06)
	powerPanel.SizeConstraint = Enum.SizeConstraint.RelativeYY

	local strengthIcon = PixelIcons.Create("strength")
	if strengthIcon then
		strengthIcon.AnchorPoint = Vector2.new(0, 0.5)
		strengthIcon.Position = UDim2.fromScale(0.055, 0.48)
		strengthIcon.Size = UDim2.fromScale(0.68, 0.68)
		strengthIcon.ZIndex = 3
		strengthIcon.Parent = powerPanel
	end

	local powerLabel = Components.Label({
		Name = "Amount",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Text,
		Size = UDim2.fromScale(0.4, 0.72),
		Position = UDim2.fromScale(0.255, 0.12),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 24,
		Stroke = true,
		Parent = powerPanel,
	})
	powerLabel.ZIndex = 3

	local strengthTag = Components.Label({
		Name = "Tag",
		Text = T("HUD_StrengthTag"),
		Font = Theme.TextFont,
		Color = Theme.Eyebrow,
		Size = UDim2.fromScale(0.31, 0.46),
		Position = UDim2.fromScale(0.65, 0.27),
		XAlign = Enum.TextXAlignment.Right,
		MaxSize = 13,
		Stroke = false,
		Parent = powerPanel,
	})
	strengthTag.ZIndex = 3

	local function renderPower()
		powerLabel.Text = Format.short(tonumber(DataController:Get("Strength")) or 0)
	end
	track(DataController:OnChanged("Strength", renderPower))
	renderPower()
end

-- Cartão pergaminho creme "PRÓXIMA FASE" à direita + botão Auto integrado embaixo (Figma Frame 1/4)
local function buildNextZoneAndAuto(root: ScreenGui)
	local T = Localization.T

	local card = Components.Card(Theme.Cream)
	card.Name = "NextZone"
	card.AnchorPoint = Vector2.new(1, 0)
	card.Position = UDim2.fromScale(0.985, 0.165)
	card.Size = UDim2.fromScale(0.335, 0.215)
	card.SizeConstraint = Enum.SizeConstraint.RelativeYY
	card.Parent = root

	local cardLimit = Instance.new("UISizeConstraint")
	cardLimit.MaxSize = Vector2.new(290, 175)
	cardLimit.Parent = card

	-- Faixa superior colorida da próxima fase (clicável para mostrar dica de treino)
	local headerBtn = Instance.new("TextButton")
	headerBtn.Name = "StageBanner"
	headerBtn.AutoButtonColor = false
	headerBtn.Text = ""
	headerBtn.BackgroundColor3 = Theme.Success
	headerBtn.BorderSizePixel = 0
	headerBtn.Position = UDim2.fromScale(0.055, 0.075)
	headerBtn.Size = UDim2.fromScale(0.89, 0.34)
	headerBtn.ZIndex = 3
	headerBtn.Parent = card
	Theme.corner(headerBtn, nil, 9)
	Theme.stroke(headerBtn, 2, Theme.Stroke)

	local stageEyebrow = Components.Label({
		Name = "Eyebrow",
		Text = "",
		Font = Theme.TextFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.9, 0.32),
		Position = UDim2.fromScale(0.05, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 11,
		Stroke = false,
		Parent = headerBtn,
	})
	stageEyebrow.ZIndex = 4

	local stageTitle = Components.Label({
		Name = "Title",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.9, 0.52),
		Position = UDim2.fromScale(0.05, 0.42),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 20,
		Stroke = false,
		Parent = headerBtn,
	})
	stageTitle.ZIndex = 4

	local strengthCaption = Components.Label({
		Name = "StrengthCaption",
		Text = T("HUD_StrengthLabel"),
		Font = Theme.TextFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.38, 0.115),
		Position = UDim2.fromScale(0.055, 0.455),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 14,
		Stroke = false,
		Parent = card,
	})
	strengthCaption.ZIndex = 3

	local progressText = Components.Label({
		Name = "ProgressText",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.5, 0.115),
		Position = UDim2.fromScale(0.445, 0.455),
		XAlign = Enum.TextXAlignment.Right,
		MaxSize = 14,
		Stroke = false,
		Parent = card,
	})
	progressText.ZIndex = 3

	local bar = Components.ProgressBar(Theme.Success)
	bar.Frame.Position = UDim2.fromScale(0.055, 0.59)
	bar.Frame.Size = UDim2.fromScale(0.89, 0.088)
	bar.Frame.ZIndex = 3
	bar.Frame.Parent = card

	-- Botão Auto integrado na base do cartão creme (visível apenas para quem tem o passe ou Admin)
	local autoButton = Components.Button("", Theme.Disabled, function()
		local settings = DataController:Get("Settings") or {}
		Components.Invoke("SetSetting", "AutoThrow", not settings.AutoThrow)
	end)
	autoButton.Name = "AutoButton"
	autoButton.Position = UDim2.fromScale(0.055, 0.725)
	autoButton.Size = UDim2.fromScale(0.89, 0.215)
	autoButton.ZIndex = 3
	autoButton.Parent = card

	local function refreshLayout(showAuto: boolean)
		autoButton.Visible = showAuto
		if showAuto then
			card.Size = UDim2.fromScale(0.335, 0.215)
			headerBtn.Position = UDim2.fromScale(0.055, 0.075)
			headerBtn.Size = UDim2.fromScale(0.89, 0.34)
			strengthCaption.Position = UDim2.fromScale(0.055, 0.455)
			strengthCaption.Size = UDim2.fromScale(0.38, 0.115)
			progressText.Position = UDim2.fromScale(0.445, 0.455)
			progressText.Size = UDim2.fromScale(0.5, 0.115)
			bar.Frame.Position = UDim2.fromScale(0.055, 0.59)
			bar.Frame.Size = UDim2.fromScale(0.89, 0.088)
		else
			card.Size = UDim2.fromScale(0.335, 0.15)
			headerBtn.Position = UDim2.fromScale(0.055, 0.1)
			headerBtn.Size = UDim2.fromScale(0.89, 0.46)
			strengthCaption.Position = UDim2.fromScale(0.055, 0.61)
			strengthCaption.Size = UDim2.fromScale(0.38, 0.15)
			progressText.Position = UDim2.fromScale(0.445, 0.61)
			progressText.Size = UDim2.fromScale(0.5, 0.15)
			bar.Frame.Position = UDim2.fromScale(0.055, 0.79)
			bar.Frame.Size = UDim2.fromScale(0.89, 0.125)
		end
	end

	local function renderStage()
		local strength = tonumber(DataController:Get("Strength")) or 0
		local nextZone: Zones.Zone? = nil
		for _, zone in Zones.List do
			if Training.required(zone) >= strength and Training.required(zone) > 0 then
				nextZone = zone
				break
			end
		end
		if not nextZone then
			stageEyebrow.Text = T("HUD_NextStageMaxEyebrow")
			stageTitle.Text = T("HUD_AllZones")
			headerBtn.BackgroundColor3 = Theme.Coins
			bar.Fill.BackgroundColor3 = Theme.Coins
			progressText.Text = T("HUD_Power", { Format.short(strength) })
			bar:Set(1, "")
			return
		end
		local need = Training.required(nextZone)
		local previous = 0
		for _, zone in Zones.List do
			local required = Training.required(zone)
			if required < strength and required > previous then
				previous = required
			end
		end
		local pastelBg = nextZone.ThemeColor:Lerp(Color3.new(1, 1, 1), 0.34)
		stageEyebrow.Text = T("HUD_NextStageEyebrow", { string.format("%02d", nextZone.Order) })
		stageTitle.Text = T(nextZone.NameKey)
		headerBtn.BackgroundColor3 = pastelBg
		bar.Fill.BackgroundColor3 = Theme.Success
		local alpha = math.clamp((strength - previous) / math.max(need - previous, 1), 0, 1)
		progressText.Text = Format.short(strength) .. " / " .. Format.short(need)
		bar:Set(alpha, "")
	end

	local function refreshAuto()
		local settings = DataController:Get("Settings") or {}
		local canAuto = DataController:HasPass("AutoThrow") or player:GetAttribute("IsAdmin") == true
		refreshLayout(canAuto)
		autoButton.Text = if settings.AutoThrow then T("HUD_AutoOn") else T("HUD_AutoOff")
		Components.SetButtonColor(autoButton, if settings.AutoThrow then Theme.Success else Theme.Disabled)
	end

	headerBtn.Activated:Connect(function()
		Theme.press(card)
		NotificationController:ShowKey("Train_Hint", nil, "info")
	end)

	local function refreshVisibility()
		card.Visible = FishingController:GetState() == "idle"
	end

	track(FishingController.StateChanged:Connect(refreshVisibility))
	track(DataController:OnChanged("Strength", renderStage))
	track(DataController:OnChanged("Settings.AutoThrow", refreshAuto))
	track(DataController.PassesChanged:Connect(refreshAuto))
	track(player:GetAttributeChangedSignal("IsAdmin"):Connect(refreshAuto))
	renderStage()
	refreshAuto()
	refreshVisibility()
end

local function buildDockHint(root: ScreenGui)
	local T = Localization.T
	local hint = Components.Label({
		Name = "DockHint",
		Text = T("HUD_GoToDock"),
		Font = Theme.TitleFont,
		Color = Theme.Text,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromScale(0.52, 0.044),
		Position = UDim2.fromScale(0.5, 0.845),
		MaxSize = 23,
		Stroke = true,
		Parent = root,
	})
	local function refresh()
		hint.Visible = not FishingController:IsAtDock()
			and FishingController:GetState() == "idle"
			and not player:GetAttribute("Training")
	end
	track(FishingController.DockChanged:Connect(refresh))
	track(FishingController.StateChanged:Connect(refresh))
	track(player:GetAttributeChangedSignal("Training"):Connect(refresh))
	refresh()
end

-- MENU DA DOCA em grade 3x3 pastel com ícones pixel art (Figma Frame 1/4)
local function buildMenu(root: ScreenGui)
	local T = Localization.T

	local wrapper = Instance.new("Frame")
	wrapper.Name = "MenuWrapper"
	wrapper.Position = UDim2.fromScale(0.012, 0.215)
	wrapper.Size = UDim2.fromScale(0.22, 0.48) -- 2 colunas x 4 linhas
	wrapper.SizeConstraint = Enum.SizeConstraint.RelativeYY
	wrapper.BackgroundTransparency = 1
	wrapper.Parent = root

	local eyebrow = Components.Label({
		Name = "MenuTitle",
		Text = T("HUD_MenuDock"),
		Font = Theme.TitleFont,
		Color = Theme.Text,
		Size = UDim2.fromScale(1, 0.06),
		Position = UDim2.fromScale(0.01, 0),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 14,
		Stroke = true,
		Parent = wrapper,
	})
	eyebrow.ZIndex = 3

	local container = Instance.new("Frame")
	container.Name = "Menu"
	container.Position = UDim2.fromScale(0, 0.07)
	container.Size = UDim2.fromScale(1, 0.93)
	container.BackgroundTransparency = 1
	container.Parent = wrapper

	-- Setinha na lateral: esconde o menu deslizando para a esquerda (fica só a seta na borda) e traz de volta
	local shownPosition = wrapper.Position
	local collapsed = false
	local toggle = Instance.new("TextButton")
	toggle.Name = "MenuToggle"
	toggle.Text = ""
	toggle.AutoButtonColor = false
	toggle.AnchorPoint = Vector2.new(0, 0.5)
	toggle.Position = UDim2.new(1, 6, 0.53, 0)
	toggle.Size = UDim2.fromScale(0.19, 0.14)
	toggle.BackgroundColor3 = Theme.Panel
	toggle.BorderSizePixel = 0
	toggle.ZIndex = 4
	toggle.Parent = wrapper
	Theme.corner(toggle, 0.3)
	Theme.stroke(toggle, 2.5)
	-- seta em pixel art (5 quadradinhos em forma de "<"), espelhada quando o menu está escondido
	local pixels: { Frame } = {}
	local CHEVRON = { { 2, 0 }, { 1, 1 }, { 0, 2 }, { 1, 3 }, { 2, 4 } }
	for _ in CHEVRON do
		local px = Instance.new("Frame")
		px.BorderSizePixel = 0
		px.BackgroundColor3 = Theme.Text
		px.Size = UDim2.fromScale(0.16, 0.13)
		px.ZIndex = 5
		px.Parent = toggle
		table.insert(pixels, px)
	end
	local function drawChevron(pointLeft: boolean)
		for i, cell in CHEVRON do
			local col = if pointLeft then cell[1] else 2 - cell[1]
			pixels[i].Position = UDim2.fromScale(0.26 + col * 0.16, 0.175 + cell[2] * 0.13)
		end
	end
	drawChevron(true)
	toggle.Activated:Connect(function()
		collapsed = not collapsed
		Theme.press(toggle)
		drawChevron(not collapsed)
		-- escondido: o menu sai inteiro pela esquerda e só a setinha fica visível na borda da tela
		local target = if collapsed
			then UDim2.new(0, -wrapper.AbsoluteSize.X - 8, shownPosition.Y.Scale, shownPosition.Y.Offset)
			else shownPosition
		TweenService:Create(
			wrapper,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = target }
		):Play()
	end)

	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = 2
	grid.CellSize = UDim2.fromScale(0.47, 0.235)
	grid.CellPadding = UDim2.fromScale(0.06, 0.02)
	grid.VerticalAlignment = Enum.VerticalAlignment.Top
	grid.Parent = container

	-- 2 colunas: Varas/Iscas, Upgrades/Índice, Inventário/Rebirth e embaixo Loja/Config
	-- (o Admin fica num botão pequeno no canto superior esquerdo, ao lado dos botões do Roblox)
	local entries = {
		{ id = "Rods", icon = "rod", key = "HUD_Rods", color = Color3.fromHex("#F5C77E") },
		{ id = "Shop", icon = "apple", key = "HUD_Baits", color = Color3.fromHex("#F28E82") },
		{ id = "Upgrades", icon = "up", key = "HUD_Upgrades", color = Color3.fromHex("#A6E896") },
		{ id = "Index", icon = "book", key = "HUD_Index", color = Color3.fromHex("#C4A5F2") },
		{ id = "Inventory", icon = "bag", key = "HUD_Inventory", color = Color3.fromHex("#8EE3DA") },
		{ id = "Rebirth", icon = "rebirth", key = "HUD_Rebirth", color = Color3.fromHex("#8EDDF7") },
		{ id = "Store", icon = "store", key = "HUD_Store", color = Color3.fromHex("#F9CF5D") },
		{ id = "Settings", icon = "gear", key = "HUD_Settings", color = Color3.fromHex("#B4C8D0") },
	}
	for order, entry in entries do
		local button = Components.IconButton(entry.icon, T(entry.key), entry.color, function()
			local window = windows[entry.id]
			if window then
				window:Toggle()
			end
		end)
		button.Name = entry.id
		button.LayoutOrder = order
		button.Parent = container
	end

	-- Admin: botão pequeno no canto superior esquerdo, na faixa dos botões do Roblox (só para admins)
	local admin = Components.IconButton("admin", "", Color3.fromHex("#D1B6F5"), function()
		local window = windows.Admin
		if window then
			window:Toggle()
		end
	end)
	admin.Name = "AdminCorner"
	-- camada própria que ignora a faixa do Roblox, para o botão ficar ao lado dos botões dele
	local corner = Instance.new("ScreenGui")
	corner.Name = "AdminCornerGui"
	corner.ResetOnSpawn = false
	corner.IgnoreGuiInset = true
	corner.DisplayOrder = 10
	corner.Parent = root.Parent
	track({
		Disconnect = function()
			corner:Destroy()
		end,
	})
	admin.Position = UDim2.fromOffset(216, 10)
	admin.Size = UDim2.fromOffset(44, 44)
	admin.Parent = corner
	local caption = admin:FindFirstChild("Caption")
	if caption then
		caption:Destroy()
	end
	for _, child in admin:GetChildren() do
		if child:IsA("Frame") and string.find(child.Name, "PixelIcon_") then
			child.Position = UDim2.fromScale(0.5, 0.18) -- sem legenda: ícone maior e centralizado
			child.Size = UDim2.fromScale(0.64, 0.64)
		end
	end
	local function refresh()
		admin.Visible = player:GetAttribute("IsAdmin") == true
	end
	track(player:GetAttributeChangedSignal("IsAdmin"):Connect(refresh))
	refresh()
end

-- Botão de arremesso mobile no estilo Figma dourado
local function buildThrowButton(root: ScreenGui)
	local T = Localization.T
	local throwButton = Instance.new("TextButton")
	throwButton.Name = "ThrowButton"
	throwButton.AnchorPoint = Vector2.new(1, 1)
	throwButton.Position = UDim2.fromScale(0.975, 0.82)
	throwButton.Size = UDim2.fromScale(0.175, 0.175)
	throwButton.SizeConstraint = Enum.SizeConstraint.RelativeYY
	throwButton.BackgroundColor3 = Theme.Coins
	throwButton.AutoButtonColor = false
	throwButton.BorderSizePixel = 0
	throwButton.Text = ""
	throwButton.Parent = root
	Theme.corner(throwButton, nil, 16)
	Theme.stroke(throwButton, 3, Theme.Stroke)
	Theme.gradient(throwButton, Theme.lighten(Theme.Coins, 0.1), Theme.darken(Theme.Coins, 0.1))
	Theme.pixelBevel(throwButton, Theme.Coins, 5)

	local rodIco = PixelIcons.Create("rod")
	if rodIco then
		rodIco.AnchorPoint = Vector2.new(0.5, 0)
		rodIco.Position = UDim2.fromScale(0.5, 0.1)
		rodIco.Size = UDim2.fromScale(0.52, 0.52)
		rodIco.ZIndex = 3
		rodIco.Parent = throwButton
	end
	local throwLbl = Components.Label({
		Text = T("HUD_Throw"),
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.9, 0.28),
		Position = UDim2.fromScale(0.05, 0.64),
		MaxSize = 22,
		Stroke = false,
		Parent = throwButton,
	})
	throwLbl.ZIndex = 3

	local cooldown = Instance.new("Frame")
	cooldown.Name = "Cooldown"
	cooldown.AnchorPoint = Vector2.new(0, 1)
	cooldown.Position = UDim2.fromScale(0, 1)
	cooldown.Size = UDim2.fromScale(1, 0)
	cooldown.BackgroundColor3 = Theme.Ink
	cooldown.BackgroundTransparency = 0.45
	cooldown.BorderSizePixel = 0
	cooldown.ZIndex = 4
	cooldown.Parent = throwButton
	track(FishingController.Thrown:Connect(function(seconds: number)
		cooldown.Size = UDim2.fromScale(1, 1)
		TweenService
			:Create(
				cooldown,
				TweenInfo.new(seconds, Enum.EasingStyle.Linear),
				{ Size = UDim2.fromScale(1, 0) }
			)
			:Play()
	end))
	FishingController:SetTouchButton(throwButton)

	local function updateVisibility()
		throwButton.Visible = UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse
	end
	track(UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateVisibility))
	updateVisibility()
end

-- Banner roxo do Evento Celestial no topo-centro com ovo + troféu pixel (Figma Frame 1/4)
local function buildEventBanner(root: ScreenGui)
	local T = Localization.T
	local banner = Instance.new("Frame")
	banner.Name = "EventBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.fromScale(0.5, 0.018)
	banner.Size = UDim2.fromScale(0.54, 0.072)
	banner.SizeConstraint = Enum.SizeConstraint.RelativeYY
	banner.BackgroundColor3 = Theme.EventPurple
	banner.BorderSizePixel = 0
	banner.Parent = root
	Theme.corner(banner, nil, 14)
	Theme.stroke(banner, 2.5, Theme.Stroke)
	Theme.gradient(banner, Theme.lighten(Theme.EventPurple, 0.14), Theme.darken(Theme.EventPurple, 0.14))
	Theme.pixelBevel(banner, Theme.EventPurple, 4)

	local eggIco = PixelIcons.Create("egg")
	if eggIco then
		eggIco.AnchorPoint = Vector2.new(0, 0.5)
		eggIco.Position = UDim2.fromScale(0.035, 0.48)
		eggIco.Size = UDim2.fromScale(0.68, 0.68)
		eggIco.ZIndex = 3
		eggIco.Parent = banner
	end

	local trophyIco = PixelIcons.Create("trophy")
	if trophyIco then
		trophyIco.AnchorPoint = Vector2.new(1, 0.5)
		trophyIco.Position = UDim2.fromScale(0.965, 0.48)
		trophyIco.Size = UDim2.fromScale(0.58, 0.58)
		trophyIco.ZIndex = 3
		trophyIco.Parent = banner
	end

	local eyebrow = Components.Label({
		Name = "Eyebrow",
		Text = T("HUD_EventEyebrow"),
		Font = Theme.TextFont,
		Color = Color3.fromHex("#DCCBFF"),
		Size = UDim2.fromScale(0.68, 0.3),
		Position = UDim2.fromScale(0.16, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 11,
		Stroke = false,
		Parent = banner,
	})
	eyebrow.ZIndex = 3

	local label = Components.Label({
		Name = "Timer",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Text,
		Size = UDim2.fromScale(0.68, 0.52),
		Position = UDim2.fromScale(0.16, 0.38),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 22,
		Stroke = true,
		Parent = banner,
	})
	label.ZIndex = 3

	local running = true
	track({
		Disconnect = function()
			running = false
		end,
	})
	task.spawn(function()
		while running and banner.Parent do
			local now = Workspace:GetServerTimeNow()
			local activeUntil = tonumber(Workspace:GetAttribute("EventEggActiveUntil")) or 0
			local nextAt = tonumber(Workspace:GetAttribute("EventEggAt")) or 0
			if activeUntil > now then
				label.Text = T("Event_Active", { Format.time(activeUntil - now) })
				banner.Visible = true
			elseif nextAt > now then
				label.Text = T("Event_Banner", { Format.time(nextAt - now) })
				banner.Visible = true
			else
				banner.Visible = false
			end
			task.wait(0.5)
		end
	end)
end

-- Hotbar Figma embaixo: [1] Vara (creme dourado + 3D ao vivo) e [2] Mapa (creme menta + pixel map)
local function buildHotbar(root: ScreenGui)
	local T = Localization.T

	local bar = Instance.new("Frame")
	bar.Name = "PixelHotbar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.fromScale(0.5, 0.98)
	bar.Size = UDim2.fromScale(0.255, 0.112)
	bar.SizeConstraint = Enum.SizeConstraint.RelativeYY
	bar.BackgroundTransparency = 1
	bar.ZIndex = 6
	bar.Parent = root

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.08, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar

	local function toggleTool(toolName: string)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid then
			return
		end
		local equipped = character:FindFirstChild(toolName)
		if equipped and equipped:IsA("Tool") then
			humanoid:UnequipTools()
			return
		end
		local backpack = player:FindFirstChildOfClass("Backpack")
		local tool = backpack and backpack:FindFirstChild(toolName)
		if tool and tool:IsA("Tool") then
			if toolName == MAP_TOOL then
				Components.CloseAll()
			end
			humanoid:EquipTool(tool)
		end
	end

	type SlotRef = { button: TextButton, stroke: UIStroke, holder: Frame, baseColor: Color3 }

	local function createSlot(
		order: number,
		keyText: string,
		captionText: string,
		baseColor: Color3,
		toolName: string
	): SlotRef
		local btn = Instance.new("TextButton")
		btn.Name = "Slot_" .. order
		btn.LayoutOrder = order
		btn.AutoButtonColor = false
		btn.Text = ""
		btn.BackgroundColor3 = baseColor
		btn.BorderSizePixel = 0
		btn.Size = UDim2.fromScale(0.45, 0.96)
		btn.ZIndex = 6
		btn.Parent = bar
		Theme.corner(btn, nil, 12)
		local stroke = Theme.stroke(btn, 2.8, Theme.Stroke)
		Theme.gradient(btn, Theme.lighten(baseColor, 0.1), Theme.darken(baseColor, 0.08))
		Theme.pixelBevel(btn, baseColor, 4)

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1.02
		aspect.Parent = btn

		-- Crachá escuro quadrado da tecla (1 / 2) no canto superior esquerdo (igual ao Figma)
		local keyBox = Instance.new("Frame")
		keyBox.Name = "KeyBox"
		keyBox.BackgroundColor3 = Theme.Ink
		keyBox.BorderSizePixel = 0
		keyBox.Position = UDim2.fromScale(0.08, 0.08)
		keyBox.Size = UDim2.fromScale(0.24, 0.24)
		keyBox.ZIndex = 9
		keyBox.Parent = btn
		Theme.corner(keyBox, nil, 5)

		local keyLbl = Components.Label({
			Name = "KeyNum",
			Text = keyText,
			Font = Theme.TitleFont,
			Color = Theme.Text,
			Size = UDim2.fromScale(0.88, 0.88),
			Position = UDim2.fromScale(0.06, 0.06),
			MaxSize = 14,
			Stroke = false,
			Parent = keyBox,
		})
		keyLbl.ZIndex = 10

		local holder = Instance.new("Frame")
		holder.Name = "IconHolder"
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0.5, 0)
		holder.Position = UDim2.fromScale(0.52, 0.08)
		holder.Size = UDim2.fromScale(0.64, 0.64)
		holder.ZIndex = 8
		holder.Parent = btn

		local caption = Components.Label({
			Name = "Caption",
			Text = captionText,
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(0.92, 0.24),
			Position = UDim2.fromScale(0.04, 0.71),
			MaxSize = 15,
			Stroke = false,
			Parent = btn,
		})
		caption.ZIndex = 9

		btn.Activated:Connect(function()
			Theme.press(btn)
			toggleTool(toolName)
		end)

		return { button = btn, stroke = stroke, holder = holder, baseColor = baseColor }
	end

	local rodSlot = createSlot(1, "1", T("Hotbar_Rod"), Color3.fromHex("#FCE08B"), ROD_TOOL)
	local mapSlot = createSlot(2, "2", T("Hotbar_Map"), Color3.fromHex("#B5EBE2"), MAP_TOOL)

	-- Ícone pixel art exclusivo do Mapa no slot [2]
	local mapIcon = PixelIcons.Create("map")
	if mapIcon then
		mapIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		mapIcon.Position = UDim2.fromScale(0.5, 0.5)
		mapIcon.Size = UDim2.fromScale(0.92, 0.92)
		mapIcon.ZIndex = 8
		mapIcon.Parent = mapSlot.holder
	end

	-- Retrato 3D voxel da vara equipada no slot [1]
	local function refreshRodIcon()
		rodSlot.holder:ClearAllChildren()
		local rodId = tostring(DataController:Get("EquippedRod") or Rods.DefaultId)
		local vp = Components.RodViewport(rodId, 1.02)
		if vp then
			vp.ZIndex = 8
			vp.Parent = rodSlot.holder
		else
			local fallback = PixelIcons.Create("rod")
			if fallback then
				fallback.AnchorPoint = Vector2.new(0.5, 0.5)
				fallback.Position = UDim2.fromScale(0.5, 0.5)
				fallback.Size = UDim2.fromScale(0.88, 0.88)
				fallback.ZIndex = 8
				fallback.Parent = rodSlot.holder
			end
		end
	end
	track(DataController:OnChanged("EquippedRod", refreshRodIcon))
	refreshRodIcon()

	local function refreshActive()
		local character = player.Character
		local hasRod = character ~= nil and character:FindFirstChild(ROD_TOOL) ~= nil
		local hasMap = character ~= nil and character:FindFirstChild(MAP_TOOL) ~= nil

		rodSlot.stroke.Color = if hasRod then Color3.new(1, 1, 1) else Theme.Stroke
		rodSlot.stroke.Thickness = if hasRod then 3.5 else 2.8
		rodSlot.button.BackgroundColor3 = if hasRod
			then Theme.lighten(rodSlot.baseColor, 0.14)
			else rodSlot.baseColor

		mapSlot.stroke.Color = if hasMap then Color3.new(1, 1, 1) else Theme.Stroke
		mapSlot.stroke.Thickness = if hasMap then 3.5 else 2.8
		mapSlot.button.BackgroundColor3 = if hasMap
			then Theme.lighten(mapSlot.baseColor, 0.14)
			else mapSlot.baseColor
	end

	local function watchCharacter(character: Model)
		track(character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				refreshActive()
			end
		end))
		track(character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then
				refreshActive()
			end
		end))
		refreshActive()
	end

	track(player.CharacterAdded:Connect(watchCharacter))
	if player.Character then
		watchCharacter(player.Character)
	end

	track(UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.One then
			Theme.press(rodSlot.button)
			toggleTool(ROD_TOOL)
		elseif input.KeyCode == Enum.KeyCode.Two then
			Theme.press(mapSlot.button)
			toggleTool(MAP_TOOL)
		end
	end))
end

local function build()
	cleanup()
	local playerGui = player:WaitForChild("PlayerGui")
	local root = Instance.new("ScreenGui")
	root.Name = "MainUI"
	root.ResetOnSpawn = false
	root.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	root.DisplayOrder = 10
	root.Parent = playerGui
	gui = root
	Components.SetRoot(root)

	buildCoins(root)
	buildNextZoneAndAuto(root)
	buildMenu(root)
	buildThrowButton(root)
	buildEventBanner(root)
	buildDockHint(root)
	buildHotbar(root)

	windows.Shop = ShopWindow.Create(track)
	windows.Rods = RodShopWindow.Create(track)
	windows.Upgrades = UpgradesWindow.Create(track)
	windows.Inventory = InventoryWindow.Create(track)
	windows.Index = IndexWindow.Create(track)
	windows.Rebirth = RebirthWindow.Create(track)
	windows.Settings = SettingsWindow.Create(track)
	windows.Store = StoreWindow.Create(track)
	windows.Admin = AdminWindow.Create(track)

	track(UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
			Components.CloseAll()
		end
	end))
end

function HUD:GetWindow(id: string): Components.Window?
	return windows[id]
end

function HUD:Start()
	-- Desliga a hotbar cinza padrão do Roblox (com retry curto para evitar race com CoreGui no mobile/PC)
	task.spawn(function()
		for _ = 1, 6 do
			local ok = pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			end)
			if ok then
				break
			end
			task.wait(0.25)
		end
	end)
	DataController:WaitForData()
	build()
	DataController.LanguageChanged:Connect(function()
		local reopen: string? = nil
		for id, window in windows do
			if window.IsOpen then
				reopen = id
			end
		end
		build()
		if reopen and windows[reopen] then
			windows[reopen]:Open()
		end
	end)
	WorldController.ShopRequested:Connect(function()
		local shop = windows.Shop
		if shop then
			shop:Open()
		end
	end)
	WorldController.RodsRequested:Connect(function()
		local rods = windows.Rods
		if rods then
			rods:Open()
		end
	end)
end

return HUD
