--!strict
-- HUD principal: moedas/renda, coluna de botões, botão de arremesso, auto e banner do evento.
-- A isca é escolhida só no menu Iscas (não há mais barra de iscas embaixo).
-- Reconstrói toda a UI quando o idioma muda.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Localization = require(Shared.Localization)
local Training = require(Shared.Training)
local Zones = require(Shared.Zones)

local AdminWindow = require(script.Parent.AdminWindow)
local Components = require(script.Parent.Components)
local IndexWindow = require(script.Parent.IndexWindow)
local InventoryWindow = require(script.Parent.InventoryWindow)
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

local function buildCoins(root: ScreenGui)
	local T = Localization.T
	local panel = Instance.new("Frame")
	panel.Name = "Coins"
	panel.Position = UDim2.fromScale(0.012, 0.02)
	panel.Size = UDim2.fromScale(0.42, 0.1)
	panel.SizeConstraint = Enum.SizeConstraint.RelativeYY
	panel.BackgroundColor3 = Theme.Background
	panel.BackgroundTransparency = 0.15
	panel.Parent = root
	Theme.corner(panel, 0.3)
	Theme.stroke(panel, 3, Theme.Coins).Color = Theme.Coins

	Components.Label({
		Text = "💰",
		Size = UDim2.fromScale(0.8, 0.8),
		Position = UDim2.fromScale(0.04, 0.1),
		MaxSize = 60,
		Stroke = false,
		Parent = panel,
	}).SizeConstraint =
		Enum.SizeConstraint.RelativeYY
	local amount = Components.Label({
		Name = "Amount",
		Text = "0",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.7, 0.58),
		Position = UDim2.fromScale(0.27, 0.05),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 44,
		Parent = panel,
	})
	local income = Components.Label({
		Name = "Income",
		Text = "",
		Color = Theme.Success,
		Size = UDim2.fromScale(0.7, 0.32),
		Position = UDim2.fromScale(0.27, 0.62),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 22,
		Parent = panel,
	})

	-- Número animado ao mudar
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

	-- Força (vara) logo abaixo das moedas
	local powerPanel = Instance.new("Frame")
	powerPanel.Name = "Power"
	powerPanel.Position = UDim2.fromScale(0.012, 0.13)
	powerPanel.Size = UDim2.fromScale(0.24, 0.055)
	powerPanel.SizeConstraint = Enum.SizeConstraint.RelativeYY
	powerPanel.BackgroundColor3 = Theme.Background
	powerPanel.BackgroundTransparency = 0.15
	powerPanel.Parent = root
	Theme.corner(powerPanel, 0.4)
	Theme.stroke(powerPanel, 3, Theme.Secondary).Color = Theme.Secondary
	local powerLabel = Components.Label({
		Name = "Amount",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Secondary,
		Size = UDim2.fromScale(0.9, 0.8),
		Position = UDim2.fromScale(0.05, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 26,
		Parent = powerPanel,
	})
	local function renderPower()
		powerLabel.Text = T("HUD_Power", { Format.short(tonumber(DataController:Get("Strength")) or 0) })
	end
	track(DataController:OnChanged("Strength", renderPower))
	renderPower()
end

-- Próxima fase: força necessária para o lançamento máximo alcançar a próxima área do mar.
-- Clicar abre a loja de varas (é onde se ganha força).
local function buildNextZone(root: ScreenGui)
	local T = Localization.T
	local panel = Instance.new("TextButton")
	panel.Name = "NextZone"
	panel.Text = ""
	panel.AutoButtonColor = false
	-- pequeno, na direita, entre o topo e o botão Auto
	panel.AnchorPoint = Vector2.new(1, 0.5)
	panel.Position = UDim2.fromScale(0.985, 0.33)
	panel.Size = UDim2.fromScale(0.3, 0.065)
	panel.SizeConstraint = Enum.SizeConstraint.RelativeYY
	panel.BackgroundColor3 = Theme.Background
	panel.BackgroundTransparency = 0.15
	panel.Parent = root
	Theme.corner(panel, 0.25)
	local stroke = Theme.stroke(panel, 2, Theme.Secondary)

	local title = Components.Label({
		Name = "Title",
		Text = "",
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.92, 0.42),
		Position = UDim2.fromScale(0.04, 0.06),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 15,
		Parent = panel,
	})
	local barBack = Instance.new("Frame")
	barBack.Name = "Bar"
	barBack.Position = UDim2.fromScale(0.04, 0.56)
	barBack.Size = UDim2.fromScale(0.92, 0.34)
	barBack.BackgroundColor3 = Theme.Panel
	barBack.Parent = panel
	Theme.corner(barBack, 0.5)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Theme.Secondary
	fill.Parent = barBack
	Theme.corner(fill, 0.5)
	local amount = Components.Label({
		Name = "Amount",
		Text = "",
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.96, 0.9),
		Position = UDim2.fromScale(0.02, 0.05),
		MaxSize = 13,
		Parent = barBack,
	})
	amount.ZIndex = 3

	local function render()
		local strength = tonumber(DataController:Get("Strength")) or 0
		local next: Zones.Zone? = nil
		for _, zone in Zones.List do
			if Training.required(zone) >= strength and Training.required(zone) > 0 then
				next = zone
				break
			end
		end
		if not next then
			title.Text = T("HUD_AllZones")
			title.TextColor3 = Theme.Coins
			stroke.Color = Theme.Coins
			fill.BackgroundColor3 = Theme.Coins
			fill.Size = UDim2.fromScale(1, 1)
			amount.Text = T("HUD_Power", { Format.short(strength) })
			return
		end
		local need = Training.required(next)
		local previous = 0
		for _, zone in Zones.List do
			local required = Training.required(zone)
			if required < strength and required > previous then
				previous = required
			end
		end
		title.Text = T("HUD_NextZone", { T(next.NameKey) })
		title.TextColor3 = next.ThemeColor
		stroke.Color = next.ThemeColor
		fill.BackgroundColor3 = next.ThemeColor
		local alpha = math.clamp((strength - previous) / math.max(need - previous, 1), 0, 1)
		fill.Size = UDim2.fromScale(alpha, 1)
		amount.Text = T(
			"HUD_NextZonePower",
			{ Format.short(strength), Format.short(need), Format.short(math.max(need - strength, 0)) }
		)
	end
	-- Clicar lembra onde se ganha Força (o lago de treino na frente do cercado)
	panel.Activated:Connect(function()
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
		Size = UDim2.fromScale(0.5, 0.045),
		Position = UDim2.fromScale(0.5, 0.86),
		MaxSize = 26,
		Parent = root,
	})
	local player = game:GetService("Players").LocalPlayer
	local function refresh()
		hint.Visible = not FishingController:IsAtDock()
			and FishingController:GetState() == "idle"
			and not player:GetAttribute("Training") -- treinando no lago, a dica da doca some
	end
	track(FishingController.DockChanged:Connect(refresh))
	track(FishingController.StateChanged:Connect(refresh))
	track(player:GetAttributeChangedSignal("Training"):Connect(refresh))
	refresh()
end

local function buildMenu(root: ScreenGui)
	local T = Localization.T
	local column = Instance.new("Frame")
	column.Name = "Menu"
	column.AnchorPoint = Vector2.new(0, 0.5)
	column.Position = UDim2.fromScale(0.012, 0.585)
	column.Size = UDim2.fromScale(0.08, 0.64)
	column.SizeConstraint = Enum.SizeConstraint.RelativeYY
	column.BackgroundTransparency = 1
	column.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.015, 0)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = column

	local entries = {
		{ id = "Rods", emoji = "🎣", key = "HUD_Rods", color = Color3.fromHex("#1E88E5") },
		{ id = "Shop", emoji = "🍎", key = "HUD_Baits", color = Color3.fromHex("#E53935") },
		{ id = "Inventory", emoji = "🎒", key = "HUD_Inventory", color = Color3.fromHex("#A64DFF") },
		{ id = "Upgrades", emoji = "⬆️", key = "HUD_Upgrades", color = Color3.fromHex("#3FA9F5") },
		{ id = "Index", emoji = "📖", key = "HUD_Index", color = Color3.fromHex("#FFB300") },
		{ id = "Rebirth", emoji = "🔄", key = "HUD_Rebirth", color = Color3.fromHex("#FF3B6B") },
		{ id = "Store", emoji = "🛒", key = "HUD_Store", color = Color3.fromHex("#5CD65C") },
		{ id = "Settings", emoji = "⚙️", key = "HUD_Settings", color = Color3.fromHex("#6B6680") },
		{ id = "Admin", emoji = "🛠️", key = "HUD_Admin", color = Color3.fromHex("#E53935") },
	}
	for order, entry in entries do
		local button = Components.IconButton(entry.emoji, T(entry.key), entry.color, function()
			local window = windows[entry.id]
			if window then
				window:Toggle()
			end
		end)
		button.Name = entry.id
		button.LayoutOrder = order
		button.Size = UDim2.fromScale(1, 0.105)
		button.Parent = column
		if entry.id == "Admin" then
			-- Só aparece para quem tem permissão (o servidor confere de novo em cada ação)
			local function refresh()
				button.Visible = Players.LocalPlayer:GetAttribute("IsAdmin") == true
			end
			track(Players.LocalPlayer:GetAttributeChangedSignal("IsAdmin"):Connect(refresh))
			refresh()
		end
	end
end

local function buildThrowButtons(root: ScreenGui)
	local T = Localization.T
	local throwButton = Instance.new("TextButton")
	throwButton.Name = "ThrowButton"
	throwButton.AnchorPoint = Vector2.new(1, 1)
	throwButton.Position = UDim2.fromScale(0.97, 0.78)
	throwButton.Size = UDim2.fromScale(0.2, 0.2)
	throwButton.SizeConstraint = Enum.SizeConstraint.RelativeYY
	throwButton.BackgroundColor3 = Theme.Accent
	throwButton.AutoButtonColor = false
	throwButton.Text = ""
	throwButton.Parent = root
	Theme.corner(throwButton, 0.5)
	Theme.stroke(throwButton, 4)
	Theme.gradient(throwButton, Theme.lighten(Theme.Accent, 0.3), Theme.darken(Theme.Accent, 0.1))
	Components.Label({
		Text = "🎣",
		Size = UDim2.fromScale(0.6, 0.5),
		Position = UDim2.fromScale(0.2, 0.1),
		MaxSize = 60,
		Stroke = false,
		Parent = throwButton,
	})
	Components.Label({
		Text = T("HUD_Throw"),
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.9, 0.25),
		Position = UDim2.fromScale(0.05, 0.6),
		MaxSize = 22,
		Parent = throwButton,
	})
	local cooldown = Instance.new("Frame")
	cooldown.Name = "Cooldown"
	cooldown.AnchorPoint = Vector2.new(0, 1)
	cooldown.Position = UDim2.fromScale(0, 1)
	cooldown.Size = UDim2.fromScale(1, 0)
	cooldown.BackgroundColor3 = Color3.new(0, 0, 0)
	cooldown.BackgroundTransparency = 0.5
	cooldown.ZIndex = 3
	cooldown.Parent = throwButton
	Theme.corner(cooldown, 0.5)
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

	-- Botão Auto (só com o passe)
	local autoButton = Components.Button("", Theme.PanelLight, function()
		local settings = DataController:Get("Settings") or {}
		Components.Invoke("SetSetting", "AutoThrow", not settings.AutoThrow)
	end)
	autoButton.Name = "AutoButton"
	autoButton.AnchorPoint = Vector2.new(1, 1)
	autoButton.Position = UDim2.fromScale(0.97, 0.56)
	autoButton.Size = UDim2.fromScale(0.2, 0.075)
	autoButton.SizeConstraint = Enum.SizeConstraint.RelativeYY
	autoButton.Parent = root
	local function refreshAuto()
		local settings = DataController:Get("Settings") or {}
		autoButton.Visible = DataController:HasPass("AutoThrow")
			or Players.LocalPlayer:GetAttribute("IsAdmin") == true
		autoButton.Text = if settings.AutoThrow then T("HUD_AutoOn") else T("HUD_AutoOff")
		Components.SetButtonColor(autoButton, if settings.AutoThrow then Theme.Success else Theme.PanelLight)
	end
	track(DataController:OnChanged("Settings.AutoThrow", refreshAuto))
	track(DataController.PassesChanged:Connect(refreshAuto))
	refreshAuto()
end

local function buildEventBanner(root: ScreenGui)
	local T = Localization.T
	local banner = Instance.new("Frame")
	banner.Name = "EventBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.fromScale(0.5, 0.02)
	banner.Size = UDim2.fromScale(0.62, 0.06)
	banner.SizeConstraint = Enum.SizeConstraint.RelativeYY
	banner.BackgroundColor3 = Theme.Background
	banner.BackgroundTransparency = 0.2
	banner.Parent = root
	Theme.corner(banner, 0.5)
	Theme.stroke(banner, 3, Theme.Coins).Color = Theme.Coins
	local label = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.94, 0.8),
		Position = UDim2.fromScale(0.03, 0.1),
		MaxSize = 26,
		Parent = banner,
	})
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
	-- A mochila nativa fica ligada: hotbar 1 = vara, 2 = luneta
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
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
