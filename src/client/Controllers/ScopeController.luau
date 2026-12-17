--!strict
-- Luneta 🔭 (botão opcional na doca). Não decide o lançamento: só mostra até onde a isca alcança e quais
-- animais existem em cada setor do mar. W/S (ou roda do mouse / botões +/−) aproxima e afasta a mira,
-- A/D gira para os lados. O setor sob a mira mostra os animais da fase: silhueta preta se o jogador ainda
-- não registrou no Índice, normal se já tem. Dá para olhar além do alcance: lá aparece a força necessária.
-- Enquanto está aberta, uma linha de boias neon com a placa "ALCANCE MÁXIMO" marca a força atual no mar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Factories.CharacterFactory)
local Characters = require(Shared.Characters)
local Config = require(Shared.Config)
local Format = require(Shared.Util.Format)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Zones = require(Shared.Zones)

local DataController = require(script.Parent.DataController)
local FishingController = require(script.Parent.FishingController)
local Components = require(script.Parent.Parent.UI.Components)

local ScopeController = {}

local player = Players.LocalPlayer

local WOOD = Color3.fromHex("#8D5A2B")
local WOOD_DARK = Color3.fromHex("#5C3A1A")
local ROPE = Color3.fromHex("#E8C27A")
local MIN_VIEW = 15
local EYE_HEIGHT = 7

local screen: ScreenGui
local overlay: Frame
local sectorLabel: TextLabel
local distanceLabel: TextLabel
local reachLabel: TextLabel
local zoomFill: Frame
local zoomMax: Frame
local petsRow: Frame
local isOpen = false
local viewDistance = 60
local yaw = 0
local shownZone = ""
local savedCamera: { [string]: any }? = nil
local rangeMarker: Model? = nil
local zoomIn = false
local zoomOut = false
local hiddenGuis: { ScreenGui } = {}

-- Esconde o resto da interface enquanto a luneta está aberta (e devolve ao fechar).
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

local function maxView(): number
	return Zones.SeaEndDistance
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

local function eyePosition(): Vector3
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = if root then root.Position else Vector3.new(0, 3, Zones.DockTipZ)
	return Vector3.new(base.X, Zones.WaterLevel + EYE_HEIGHT, Zones.DockTipZ)
end

local function aimDirection(): Vector3
	return Vector3.new(math.sin(yaw), 0, -math.cos(yaw))
end

---------------------------------------------------------------------
-- Marcador de ALCANCE MÁXIMO no mar (só no cliente)
---------------------------------------------------------------------

local function buildRangeMarker(distance: number)
	if rangeMarker then
		rangeMarker:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "ScopeRangeMarker"
	local z = Zones.DockTipZ - distance
	local color = Color3.fromHex("#FF5A2E")
	for x = -Zones.EggHalfWidth, Zones.EggHalfWidth, 12 do
		local buoy = Instance.new("Part")
		buoy.Anchored = true
		buoy.CanCollide = false
		buoy.CanQuery = false
		buoy.CanTouch = false
		buoy.Material = Enum.Material.Neon
		buoy.Color = color
		buoy.Size = Vector3.new(2.2, 2.2, 2.2)
		buoy.CFrame = CFrame.new(x, Zones.WaterLevel + 0.8, z)
		buoy.Parent = model
	end
	local sign = Instance.new("Part")
	sign.Anchored = true
	sign.CanCollide = false
	sign.CanQuery = false
	sign.CanTouch = false
	sign.Color = WOOD
	sign.Size = Vector3.new(44, 9, 1)
	sign.CFrame = CFrame.new(0, Zones.WaterLevel + 12, z)
	sign.Parent = model
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.PixelsPerStud = 14
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.LightInfluence = 0
	gui.MaxDistance = 5000
	gui.Parent = sign
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.fromHex("#FFE066")
	text.Text = Localization.T("Scope_MaxRange")
	text.Parent = gui
	model.Parent = Workspace
	rangeMarker = model
end

---------------------------------------------------------------------
-- Animais do setor
---------------------------------------------------------------------

local function showPets(zoneId: string)
	if zoneId == shownZone then
		return
	end
	shownZone = zoneId
	for _, child in petsRow:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local index = DataController:Get("Index") or {}
	for order, def in Characters.ByZone[zoneId] or {} do
		local known = index[def.Id] == true
		local rarity = Rarities.get(def.Rarity)
		local card = Instance.new("Frame")
		card.Name = def.Id
		card.LayoutOrder = order
		card.Size = UDim2.fromScale(1, 1)
		card.SizeConstraint = Enum.SizeConstraint.RelativeYY
		card.BackgroundColor3 = if known then rarity.Color:Lerp(Color3.new(0, 0, 0), 0.55) else WOOD_DARK
		card.Parent = petsRow
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.15, 0)
		c.Parent = card
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = if known then rarity.Color else ROPE
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = card
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromScale(1, 0.75)
		holder.Parent = card
		local model =
			CharacterFactory.create(def.Id, { showName = false, silhouette = not known, noEffects = true })
		local viewport = Components.ModelViewport(model, 0.75)
		viewport.Parent = holder
		if not known then
			viewport.Ambient = Color3.new(0, 0, 0)
			viewport.LightColor = Color3.new(0, 0, 0)
		end
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromScale(0.04, 0.74)
		name.Size = UDim2.fromScale(0.92, 0.24)
		name.Font = Enum.Font.FredokaOne
		name.TextScaled = true
		name.TextColor3 = rarity.Color
		name.Text = if known then def.Name else Localization.T(rarity.NameKey)
		name.Parent = card
		local ns = Instance.new("UIStroke")
		ns.Thickness = 1.5
		ns.Color = Color3.new(0, 0, 0)
		ns.Parent = name
	end
end

---------------------------------------------------------------------
-- Câmera e HUD da luneta
---------------------------------------------------------------------

local function update(dt: number)
	if not isOpen then
		return
	end
	local speed = math.max(viewDistance, 40) * 1.2
	if
		zoomIn
		or UserInputService:IsKeyDown(Enum.KeyCode.W)
		or UserInputService:IsKeyDown(Enum.KeyCode.Up)
	then
		viewDistance += speed * dt
	end
	if
		zoomOut
		or UserInputService:IsKeyDown(Enum.KeyCode.S)
		or UserInputService:IsKeyDown(Enum.KeyCode.Down)
	then
		viewDistance -= speed * dt
	end
	local limit = math.rad(Config.MaxCastAngle)
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		yaw = math.clamp(yaw - dt * 0.6, -limit, limit)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		yaw = math.clamp(yaw + dt * 0.6, -limit, limit)
	end
	viewDistance = math.clamp(viewDistance, MIN_VIEW, maxView())

	-- A mira aponta para o ponto do mar a viewDistance; o zoom (FOV) cresce com a distância
	local eye = eyePosition()
	local target = Vector3.new(eye.X, Zones.WaterLevel, Zones.DockTipZ) + aimDirection() * viewDistance
	local camera = Workspace.CurrentCamera
	camera.CFrame = CFrame.lookAt(eye, target)
	camera.FieldOfView = math.clamp(math.deg(2 * math.atan(28 / viewDistance)), 1.5, 70)

	local power = FishingController:GetPower()
	local zone = Zones.forDistance(viewDistance)
	sectorLabel.Text = Localization.T(zone.NameKey)
	sectorLabel.TextColor3 = zone.ThemeColor
	distanceLabel.Text = Localization.T("Scope_Distance", { math.floor(viewDistance) })
	if zone.MinDistance > power then
		reachLabel.Text = Localization.T("Scope_NeedPower", { Format.short(zone.MinDistance) })
		reachLabel.TextColor3 = Color3.fromHex("#FF6B6B")
	elseif viewDistance > power then
		reachLabel.Text = Localization.T("Scope_BeyondReach", { Format.short(power) })
		reachLabel.TextColor3 = Color3.fromHex("#FFB74D")
	else
		reachLabel.Text = Localization.T("Scope_InReach")
		reachLabel.TextColor3 = Color3.fromHex("#7CFF6B")
	end
	zoomFill.Size = UDim2.fromScale(1, viewDistance / maxView())
	zoomMax.Position = UDim2.fromScale(-0.3, 1 - math.clamp(power / maxView(), 0, 1))
	showPets(zone.Id)
end

-- Guarda a luneta (fecha a visão): tira a ferramenta da mão.
local function unequip()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:UnequipTools()
	end
end

function ScopeController:IsOpen(): boolean
	return isOpen
end

function ScopeController:Close()
	if not isOpen then
		return
	end
	isOpen = false
	player:SetAttribute("ScopeOpen", false)
	overlay.Visible = false
	hideOtherGuis(false)
	zoomIn, zoomOut = false, false
	local camera = Workspace.CurrentCamera
	local saved = savedCamera
	if saved then
		camera.CameraType = saved.CameraType
		camera.FieldOfView = saved.FieldOfView
	end
	savedCamera = nil
	if rangeMarker then
		rangeMarker:Destroy()
		rangeMarker = nil
	end
	local c = controls()
	if c then
		c:Enable()
	end
end

function ScopeController:Open()
	if isOpen then
		return
	end
	isOpen = true
	player:SetAttribute("ScopeOpen", true)
	local camera = Workspace.CurrentCamera
	savedCamera = { CameraType = camera.CameraType, FieldOfView = camera.FieldOfView }
	camera.CameraType = Enum.CameraType.Scriptable
	local look = camera.CFrame.LookVector
	local limit = math.rad(Config.MaxCastAngle)
	yaw = if look.Z > 0.2 then 0 else math.clamp(math.atan2(look.X, -look.Z), -limit, limit)
	local power = FishingController:GetPower()
	viewDistance = math.clamp(power * 0.8, MIN_VIEW, maxView())
	shownZone = ""
	buildRangeMarker(math.min(power, Zones.SeaEndDistance))
	overlay.Visible = true
	hideOtherGuis(true)
	local c = controls()
	if c then
		c:Disable()
	end
	update(0)
end

---------------------------------------------------------------------
-- Construção da UI
---------------------------------------------------------------------

local function text(parent: Instance, size: UDim2, position: UDim2, color: Color3?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = 2.5
	s.Color = WOOD_DARK
	s.Parent = label
	label.Parent = parent
	return label
end

local function woodButton(parent: Instance, label: string, size: UDim2, position: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.AutoButtonColor = true
	button.BackgroundColor3 = WOOD
	button.Size = size
	button.Position = position
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = label
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.25, 0)
	c.Parent = button
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = ROPE
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.15, 0)
	pad.PaddingBottom = UDim.new(0.15, 0)
	pad.Parent = button
	button.Parent = parent
	return button
end

local function buildGui()
	screen = Instance.new("ScreenGui")
	screen.Name = "ScopeGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 8
	screen.Parent = player:WaitForChild("PlayerGui")

	overlay = Instance.new("Frame")
	overlay.Name = "Scope"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 1
	overlay.Visible = false
	overlay.Parent = screen

	-- Lente redonda: círculo com borda preta enorme cobrindo o resto da tela
	local lens = Instance.new("Frame")
	lens.Name = "Lens"
	lens.AnchorPoint = Vector2.new(0.5, 0.5)
	lens.Position = UDim2.fromScale(0.5, 0.47)
	lens.Size = UDim2.fromScale(0.84, 0.84)
	lens.SizeConstraint = Enum.SizeConstraint.RelativeYY
	lens.BackgroundTransparency = 1
	lens.Parent = overlay
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = lens
	local mask = Instance.new("UIStroke")
	mask.Thickness = 2000
	mask.Color = Color3.fromHex("#0E0A06")
	mask.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	mask.Parent = lens
	local rim = Instance.new("Frame")
	rim.AnchorPoint = Vector2.new(0.5, 0.5)
	rim.Position = UDim2.fromScale(0.5, 0.5)
	rim.Size = UDim2.fromScale(1, 1)
	rim.BackgroundTransparency = 1
	rim.Parent = lens
	local rimRound = Instance.new("UICorner")
	rimRound.CornerRadius = UDim.new(0.5, 0)
	rimRound.Parent = rim
	local rimStroke = Instance.new("UIStroke")
	rimStroke.Thickness = 8
	rimStroke.Color = Color3.fromHex("#B8862F")
	rimStroke.Parent = rim
	-- Retículo
	for _, vertical in { true, false } do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(0.5, 0.5)
		line.Size = if vertical then UDim2.new(0, 2, 1, 0) else UDim2.new(1, 0, 0, 2)
		line.BackgroundColor3 = Color3.fromHex("#1A1208")
		line.BackgroundTransparency = 0.25
		line.BorderSizePixel = 0
		line.Parent = lens
	end

	local title = text(overlay, UDim2.fromScale(0.4, 0.06), UDim2.fromScale(0.3, 0.035), ROPE)
	title.Text = Localization.T("Scope_Title")
	sectorLabel = text(overlay, UDim2.fromScale(0.4, 0.06), UDim2.fromScale(0.3, 0.1))
	distanceLabel = text(overlay, UDim2.fromScale(0.2, 0.04), UDim2.fromScale(0.4, 0.16), ROPE)
	reachLabel = text(overlay, UDim2.fromScale(0.4, 0.045), UDim2.fromScale(0.3, 0.2))

	-- Barra de zoom à esquerda (marca vermelha = alcance máximo)
	local bar = Instance.new("Frame")
	bar.Name = "ZoomBar"
	bar.Position = UDim2.fromScale(0.07, 0.22)
	bar.Size = UDim2.fromScale(0.022, 0.5)
	bar.BackgroundColor3 = WOOD_DARK
	bar.Parent = overlay
	local barRound = Instance.new("UICorner")
	barRound.CornerRadius = UDim.new(0.5, 0)
	barRound.Parent = bar
	local barStroke = Instance.new("UIStroke")
	barStroke.Thickness = 2
	barStroke.Color = ROPE
	barStroke.Parent = bar
	zoomFill = Instance.new("Frame")
	zoomFill.AnchorPoint = Vector2.new(0, 1)
	zoomFill.Position = UDim2.fromScale(0, 1)
	zoomFill.BackgroundColor3 = ROPE
	zoomFill.BorderSizePixel = 0
	zoomFill.Parent = bar
	local fillRound = Instance.new("UICorner")
	fillRound.CornerRadius = UDim.new(0.5, 0)
	fillRound.Parent = zoomFill
	zoomMax = Instance.new("Frame")
	zoomMax.AnchorPoint = Vector2.new(0, 0.5)
	zoomMax.Size = UDim2.new(1.6, 0, 0, 5)
	zoomMax.BackgroundColor3 = Color3.fromHex("#FF5A2E")
	zoomMax.BorderSizePixel = 0
	zoomMax.Parent = bar
	local zoomHint = text(overlay, UDim2.fromScale(0.13, 0.05), UDim2.fromScale(0.02, 0.15), ROPE)
	zoomHint.Text = Localization.T("Scope_ZoomHint")

	local plus = woodButton(overlay, "+", UDim2.fromScale(0.05, 0.07), UDim2.fromScale(0.105, 0.22))
	plus.SizeConstraint = Enum.SizeConstraint.RelativeYY
	plus.Size = UDim2.fromScale(0.08, 0.08)
	local minus = woodButton(overlay, "−", UDim2.fromScale(0.05, 0.07), UDim2.fromScale(0.105, 0.64))
	minus.SizeConstraint = Enum.SizeConstraint.RelativeYY
	minus.Size = UDim2.fromScale(0.08, 0.08)
	plus.MouseButton1Down:Connect(function()
		zoomIn = true
	end)
	plus.MouseButton1Up:Connect(function()
		zoomIn = false
	end)
	plus.MouseLeave:Connect(function()
		zoomIn = false
	end)
	minus.MouseButton1Down:Connect(function()
		zoomOut = true
	end)
	minus.MouseButton1Up:Connect(function()
		zoomOut = false
	end)
	minus.MouseLeave:Connect(function()
		zoomOut = false
	end)

	-- Animais do setor (embaixo)
	local petsTitle = text(overlay, UDim2.fromScale(0.4, 0.04), UDim2.fromScale(0.3, 0.745), ROPE)
	petsTitle.Text = Localization.T("Scope_Pets")
	petsRow = Instance.new("Frame")
	petsRow.Name = "Pets"
	petsRow.AnchorPoint = Vector2.new(0.5, 0)
	petsRow.Position = UDim2.fromScale(0.5, 0.79)
	petsRow.Size = UDim2.fromScale(0.9, 0.16)
	petsRow.BackgroundTransparency = 1
	petsRow.Parent = overlay
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0.01, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = petsRow

	local exit = woodButton(overlay, "", UDim2.fromScale(0.16, 0.07), UDim2.fromScale(0.82, 0.05))
	exit.Name = "ExitButton"
	exit.BackgroundColor3 = Color3.fromHex("#C62828")
	exit.Text = Localization.T("Scope_Exit")
	exit.Activated:Connect(unequip)
end

function ScopeController:Init()
	buildGui()

	UserInputService.InputChanged:Connect(function(input)
		if isOpen and input.UserInputType == Enum.UserInputType.MouseWheel then
			viewDistance = math.clamp(
				viewDistance * (if input.Position.Z > 0 then 1.15 else 1 / 1.15),
				MIN_VIEW,
				maxView()
			)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if
			isOpen
			and not processed
			and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Q)
		then
			unequip()
		end
	end)

	RunService.RenderStepped:Connect(update)

	-- A luneta é a ferramenta da hotbar 2: na mão = visão aberta; guardada = fechada
	local function watch(character: Model)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child.Name == "Luneta" then
				ScopeController:Open()
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") and child.Name == "Luneta" then
				ScopeController:Close()
			end
		end)
	end
	player.CharacterAdded:Connect(function(character)
		ScopeController:Close()
		watch(character)
	end)
	if player.Character then
		watch(player.Character)
	end
end

return ScopeController
