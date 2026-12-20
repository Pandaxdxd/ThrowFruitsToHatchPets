--!strict
-- HUD principal no estilo Dark Pixel-Voxel:
-- moedas/renda/força com ícones pixel art, menu lateral compacto em grade de 2 colunas,
-- barra segmentada da próxima fase, botão Auto, botão de arremesso mobile, banner do evento
-- e Hotbar Pixel-Voxel personalizada ([1] Vara em 3D ao vivo + [2] ícone pixel art do Mapa!).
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

local function makeHudBox(parent: Instance, name: string, rimColor: Color3): (Frame, UIStroke)
	local box = Instance.new("Frame")
	box.Name = name
	box.BackgroundColor3 = Theme.Background
	box.BackgroundTransparency = 0.05
	box.BorderSizePixel = 0
	box.Parent = parent
	Theme.pixelCorner(box, 2)
	Theme.stroke(box, 3, Theme.Stroke)
	Theme.pixelBevel(box, Theme.Background, 3)

	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundTransparency = 1
	rim.Position = UDim2.fromOffset(2, 2)
	rim.Size = UDim2.new(1, -4, 1, -4)
	rim.ZIndex = 2
	rim.Parent = box
	local rimStroke = Theme.stroke(rim, 2, rimColor)
	return box, rimStroke
end

local function buildCoins(root: ScreenGui)
	local T = Localization.T

	-- Bloco de Moedas + selo +/s
	local panel = makeHudBox(root, "Coins", Color3.fromHex("#D4A017"))
	panel.Position = UDim2.fromScale(0.012, 0.02)
	panel.Size = UDim2.fromScale(0.39, 0.098)
	panel.SizeConstraint = Enum.SizeConstraint.RelativeYY

	local coinIcon = PixelIcons.Create("coin")
	if coinIcon then
		coinIcon.AnchorPoint = Vector2.new(0, 0.5)
		coinIcon.Position = UDim2.fromScale(0.045, 0.5)
		coinIcon.Size = UDim2.fromScale(0.72, 0.72)
		coinIcon.ZIndex = 3
		coinIcon.Parent = panel
	end

	local amount = Components.Label({
		Name = "Amount",
		Text = "0",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.68, 0.52),
		Position = UDim2.fromScale(0.28, 0.06),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 38,
		Parent = panel,
	})
	amount.ZIndex = 3

	local incomeBadge = Instance.new("Frame")
	incomeBadge.Name = "IncomeBadge"
	incomeBadge.BackgroundColor3 = Color3.fromHex("#166534")
	incomeBadge.BorderSizePixel = 0
	incomeBadge.Position = UDim2.fromScale(0.28, 0.58)
	incomeBadge.Size = UDim2.fromScale(0.54, 0.31)
	incomeBadge.ZIndex = 3
	incomeBadge.Parent = panel
	Theme.pixelCorner(incomeBadge, 2)
	Theme.stroke(incomeBadge, 1.5, Theme.Stroke)
	Theme.pixelBevel(incomeBadge, Color3.fromHex("#166534"), 2)

	local income = Components.Label({
		Name = "Income",
		Text = "",
		Font = Theme.TitleFont,
		Color = Color3.fromHex("#A7F3D0"),
		Size = UDim2.fromScale(0.92, 0.88),
		Position = UDim2.fromScale(0.04, 0.06),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 18,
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

	-- Bloco de Força logo abaixo das moedas
	local powerPanel = makeHudBox(root, "Power", Color3.fromHex("#38BDF8"))
	powerPanel.Position = UDim2.fromScale(0.012, 0.13)
	powerPanel.Size = UDim2.fromScale(0.28, 0.056)
	powerPanel.SizeConstraint = Enum.SizeConstraint.RelativeYY

	local boltIcon = PixelIcons.Create("strength")
	if boltIcon then
		boltIcon.AnchorPoint = Vector2.new(0, 0.5)
		boltIcon.Position = UDim2.fromScale(0.05, 0.5)
		boltIcon.Size = UDim2.fromScale(0.68, 0.68)
		boltIcon.ZIndex = 3
		boltIcon.Parent = powerPanel
	end

	local powerLabel = Components.Label({
		Name = "Amount",
		Text = "",
		Font = Theme.TitleFont,
		Color = Color3.fromHex("#7DD3FC"),
		Size = UDim2.fromScale(0.74, 0.78),
		Position = UDim2.fromScale(0.22, 0.11),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 22,
		Parent = powerPanel,
	})
	powerLabel.ZIndex = 3

	local function renderPower()
		powerLabel.Text = Format.short(tonumber(DataController:Get("Strength")) or 0)
	end
	track(DataController:OnChanged("Strength", renderPower))
	renderPower()
end

local function buildNextZone(root: ScreenGui)
	local T = Localization.T
	local panel = Instance.new("TextButton")
	panel.Name = "NextZone"
	panel.Text = ""
	panel.AutoButtonColor = false
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.fromScale(0.986, 0.31)
	panel.Size = UDim2.fromScale(0.35, 0.088)
	panel.SizeConstraint = Enum.SizeConstraint.RelativeYY
	panel.BackgroundColor3 = Theme.Background
	panel.BackgroundTransparency = 0.05
	panel.BorderSizePixel = 0
	panel.Parent = root
	Theme.pixelCorner(panel, 2)
	Theme.stroke(panel, 3, Theme.Stroke)
	Theme.pixelBevel(panel, Theme.Background, 3)

	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundTransparency = 1
	rim.Position = UDim2.fromOffset(2, 2)
	rim.Size = UDim2.new(1, -4, 1, -4)
	rim.ZIndex = 2
	rim.Parent = panel
	local rimStroke = Theme.stroke(rim, 2, Theme.Secondary)

	local title = Components.Label({
		Name = "Title",
		Text = "",
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.92, 0.38),
		Position = UDim2.fromScale(0.04, 0.08),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 16,
		Parent = panel,
	})
	title.ZIndex = 3

	local bar = Components.ProgressBar(Theme.Secondary, 10)
	bar.Frame.Position = UDim2.fromScale(0.04, 0.52)
	bar.Frame.Size = UDim2.fromScale(0.92, 0.36)
	bar.Frame.ZIndex = 3
	bar.Frame.Parent = panel

	local function render()
		local strength = tonumber(DataController:Get("Strength")) or 0
		local nextZone: Zones.Zone? = nil
		for _, zone in Zones.List do
			if Training.required(zone) >= strength and Training.required(zone) > 0 then
				nextZone = zone
				break
			end
		end
		if not nextZone then
			title.Text = T("HUD_AllZones")
			title.TextColor3 = Theme.Coins
			rimStroke.Color = Theme.Coins
			bar.Fill.BackgroundColor3 = Theme.Coins
			bar:Set(1, T("HUD_Power", { Format.short(strength) }))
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
		title.Text = T("HUD_NextZone", { T(nextZone.NameKey) })
		title.TextColor3 = nextZone.ThemeColor
		rimStroke.Color = nextZone.ThemeColor
		bar.Fill.BackgroundColor3 = nextZone.ThemeColor
		local alpha = math.clamp((strength - previous) / math.max(need - previous, 1), 0, 1)
		bar:Set(
			alpha,
			T("HUD_NextZonePower", {
				Format.short(strength),
				Format.short(need),
				Format.short(math.max(need - strength, 0)),
			})
		)
	end
	panel.Activated:Connect(function()
		Theme.press(panel)
		NotificationController:ShowKey("Train_Hint", nil, "info")
	end)
	track(DataController:OnChanged("Strength", render))
	render()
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
		Position = UDim2.fromScale(0.5, 0.84),
		MaxSize = 24,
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

-- Menu lateral compacto em grade de 2 colunas com ícones pixel art 10x10!
local function buildMenu(root: ScreenGui)
	local T = Localization.T
	local container = Instance.new("Frame")
	container.Name = "Menu"
	container.AnchorPoint = Vector2.new(0, 0.5)
	container.Position = UDim2.fromScale(0.012, 0.58)
	container.Size = UDim2.fromScale(0.215, 0.54)
	container.SizeConstraint = Enum.SizeConstraint.RelativeYY
	container.BackgroundTransparency = 1
	container.Parent = root

	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = 2
	grid.CellSize = UDim2.fromScale(0.47, 0.185)
	grid.CellPadding = UDim2.fromScale(0.055, 0.022)
	grid.VerticalAlignment = Enum.VerticalAlignment.Center
	grid.Parent = container

	local entries = {
		{ id = "Rods", icon = "rod", key = "HUD_Rods", color = Color3.fromHex("#2185E8") },
		{ id = "Shop", icon = "apple", key = "HUD_Baits", color = Color3.fromHex("#DF3838") },
		{ id = "Inventory", icon = "bag", key = "HUD_Inventory", color = Color3.fromHex("#8E44EC") },
		{ id = "Upgrades", icon = "up", key = "HUD_Upgrades", color = Color3.fromHex("#00A896") },
		{ id = "Index", icon = "book", key = "HUD_Index", color = Color3.fromHex("#E89B00") },
		{ id = "Rebirth", icon = "rebirth", key = "HUD_Rebirth", color = Color3.fromHex("#E63570") },
		{ id = "Store", icon = "store", key = "HUD_Store", color = Color3.fromHex("#2FA84F") },
		{ id = "Settings", icon = "gear", key = "HUD_Settings", color = Color3.fromHex("#566280") },
		{ id = "Admin", icon = "admin", key = "HUD_Admin", color = Color3.fromHex("#C62828") },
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
		if entry.id == "Admin" then
			local function refresh()
				button.Visible = player:GetAttribute("IsAdmin") == true
			end
			track(player:GetAttributeChangedSignal("IsAdmin"):Connect(refresh))
			refresh()
		end
	end
end

local function buildThrowButtons(root: ScreenGui)
	local T = Localization.T
	local throwButton = Instance.new("TextButton")
	throwButton.Name = "ThrowButton"
	throwButton.AnchorPoint = Vector2.new(1, 1)
	throwButton.Position = UDim2.fromScale(0.975, 0.8)
	throwButton.Size = UDim2.fromScale(0.18, 0.18)
	throwButton.SizeConstraint = Enum.SizeConstraint.RelativeYY
	throwButton.BackgroundColor3 = Theme.Accent
	throwButton.AutoButtonColor = false
	throwButton.BorderSizePixel = 0
	throwButton.Text = ""
	throwButton.Parent = root
	Theme.pixelCorner(throwButton, 4)
	Theme.stroke(throwButton, 3.5)
	Theme.gradient(throwButton, Theme.lighten(Theme.Accent, 0.15), Theme.darken(Theme.Accent, 0.15))
	Theme.pixelBevel(throwButton, Theme.Accent, 5)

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
		Size = UDim2.fromScale(0.9, 0.28),
		Position = UDim2.fromScale(0.05, 0.64),
		MaxSize = 22,
		Parent = throwButton,
	})
	throwLbl.ZIndex = 3

	local cooldown = Instance.new("Frame")
	cooldown.Name = "Cooldown"
	cooldown.AnchorPoint = Vector2.new(0, 1)
	cooldown.Position = UDim2.fromScale(0, 1)
	cooldown.Size = UDim2.fromScale(1, 0)
	cooldown.BackgroundColor3 = Color3.new(0, 0, 0)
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

	-- Botão Auto
	local autoButton = Components.Button("", Theme.PanelLight, function()
		local settings = DataController:Get("Settings") or {}
		Components.Invoke("SetSetting", "AutoThrow", not settings.AutoThrow)
	end)
	autoButton.Name = "AutoButton"
	autoButton.AnchorPoint = Vector2.new(1, 0)
	autoButton.Position = UDim2.fromScale(0.986, 0.375)
	autoButton.Size = UDim2.fromScale(0.22, 0.068)
	autoButton.SizeConstraint = Enum.SizeConstraint.RelativeYY
	autoButton.Parent = root
	local function refreshAuto()
		local settings = DataController:Get("Settings") or {}
		autoButton.Visible = DataController:HasPass("AutoThrow") or player:GetAttribute("IsAdmin") == true
		autoButton.Text = if settings.AutoThrow then T("HUD_AutoOn") else T("HUD_AutoOff")
		Components.SetButtonColor(autoButton, if settings.AutoThrow then Theme.Success else Theme.Disabled)
	end
	track(DataController:OnChanged("Settings.AutoThrow", refreshAuto))
	track(DataController.PassesChanged:Connect(refreshAuto))
	refreshAuto()
end

local function buildEventBanner(root: ScreenGui)
	local T = Localization.T
	local banner = makeHudBox(root, "EventBanner", Color3.fromHex("#F5B700"))
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.fromScale(0.5, 0.02)
	banner.Size = UDim2.fromScale(0.58, 0.06)
	banner.SizeConstraint = Enum.SizeConstraint.RelativeYY

	local eggIco = PixelIcons.Create("egg")
	if eggIco then
		eggIco.AnchorPoint = Vector2.new(0, 0.5)
		eggIco.Position = UDim2.fromScale(0.03, 0.5)
		eggIco.Size = UDim2.fromScale(0.68, 0.68)
		eggIco.ZIndex = 3
		eggIco.Parent = banner
	end

	local label = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.84, 0.78),
		Position = UDim2.fromScale(0.13, 0.11),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 24,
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

-- Hotbar Dark Pixel-Voxel embaixo: [1] Vara Equipada em 3D + [2] Ícone Pixel-Art do Mapa!
-- Equipa/desequipa as mesmas ferramentas do servidor (FishingRod e Mapa) via clique/toque ou teclas 1/2.
local function buildHotbar(root: ScreenGui)
	local T = Localization.T

	local bar = Instance.new("Frame")
	bar.Name = "PixelHotbar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.fromScale(0.5, 0.985)
	bar.Size = UDim2.fromScale(0.24, 0.105)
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

	type SlotRef = { button: TextButton, rim: UIStroke, holder: Frame }

	local function createSlot(
		order: number,
		keyText: string,
		captionText: string,
		accent: Color3,
		toolName: string
	): SlotRef
		local btn = Instance.new("TextButton")
		btn.Name = "Slot_" .. order
		btn.LayoutOrder = order
		btn.AutoButtonColor = false
		btn.Text = ""
		btn.BackgroundColor3 = Theme.Panel
		btn.BorderSizePixel = 0
		btn.Size = UDim2.fromScale(0.45, 0.96)
		btn.ZIndex = 6
		btn.Parent = bar
		Theme.pixelCorner(btn, 2)
		Theme.stroke(btn, 3, Theme.Stroke)
		Theme.pixelBevel(btn, Theme.Panel, 4)

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1.05
		aspect.Parent = btn

		local rimFrame = Instance.new("Frame")
		rimFrame.Name = "ActiveRim"
		rimFrame.BackgroundTransparency = 1
		rimFrame.Position = UDim2.fromOffset(2, 2)
		rimFrame.Size = UDim2.new(1, -4, 1, -4)
		rimFrame.ZIndex = 7
		rimFrame.Parent = btn
		local rim = Theme.stroke(rimFrame, 2.5, accent)
		rim.Enabled = false

		local keyBadge = Components.Label({
			Name = "KeyNum",
			Text = keyText,
			Font = Theme.TitleFont,
			Color = accent,
			Size = UDim2.fromScale(0.28, 0.26),
			Position = UDim2.fromScale(0.05, 0.04),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 15,
			Parent = btn,
		})
		keyBadge.ZIndex = 9

		local holder = Instance.new("Frame")
		holder.Name = "IconHolder"
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0.5, 0)
		holder.Position = UDim2.fromScale(0.5, 0.06)
		holder.Size = UDim2.fromScale(0.68, 0.68)
		holder.ZIndex = 8
		holder.Parent = btn

		local caption = Components.Label({
			Name = "Caption",
			Text = captionText,
			Font = Theme.TitleFont,
			Color = Theme.Text,
			Size = UDim2.fromScale(0.92, 0.24),
			Position = UDim2.fromScale(0.04, 0.72),
			MaxSize = 14,
			Parent = btn,
		})
		caption.ZIndex = 9

		btn.Activated:Connect(function()
			Theme.press(btn)
			toggleTool(toolName)
		end)

		return { button = btn, rim = rim, holder = holder }
	end

	local rodSlot = createSlot(1, "1", T("Hotbar_Rod"), Theme.Coins, ROD_TOOL)
	local mapSlot = createSlot(2, "2", T("Hotbar_Map"), Color3.fromHex("#38BDF8"), MAP_TOOL)

	-- Ícone pixel art exclusivo do Mapa no slot [2]
	local mapIcon = PixelIcons.Create("map")
	if mapIcon then
		mapIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		mapIcon.Position = UDim2.fromScale(0.5, 0.5)
		mapIcon.Size = UDim2.fromScale(0.92, 0.92)
		mapIcon.ZIndex = 8
		mapIcon.Parent = mapSlot.holder
	end

	-- Retrato 3D voxel da vara equipada no slot [1] (atualiza quando o jogador troca de vara!)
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
				fallback.Size = UDim2.fromScale(0.9, 0.9)
				fallback.ZIndex = 8
				fallback.Parent = rodSlot.holder
			end
		end
	end
	track(DataController:OnChanged("EquippedRod", refreshRodIcon))
	refreshRodIcon()

	-- Realce visual do slot ativo conforme a ferramenta equipada na mão do personagem
	local function refreshActive()
		local character = player.Character
		local hasRod = character ~= nil and character:FindFirstChild(ROD_TOOL) ~= nil
		local hasMap = character ~= nil and character:FindFirstChild(MAP_TOOL) ~= nil

		rodSlot.rim.Enabled = hasRod
		rodSlot.button.BackgroundColor3 = if hasRod then Theme.PanelLight else Theme.Panel
		Theme.pixelBevel(rodSlot.button, rodSlot.button.BackgroundColor3, 4)

		mapSlot.rim.Enabled = hasMap
		mapSlot.button.BackgroundColor3 = if hasMap then Theme.PanelLight else Theme.Panel
		Theme.pixelBevel(mapSlot.button, mapSlot.button.BackgroundColor3, 4)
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

	-- Atalhos de teclado 1 e 2 (mantém exatamente o mesmo comportamento da hotbar nativa!)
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
	buildNextZone(root)
	buildMenu(root)
	buildThrowButtons(root)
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
