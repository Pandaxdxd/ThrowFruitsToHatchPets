--!strict
-- Pescaria no cliente. Com a vara na mão (hotbar 1) na ponta de uma doca, o jogador clica para preparar:
-- entra a cinemática de entrada (joga a vara para cima, pega e se ajoelha) e aparece o medidor de força
-- (vermelho embaixo → verde em cima, 0 a 20). Clicar na hora certa lança: quanto mais alto, mais longe vai a
-- isca e maior a sorte. O servidor calcula tudo (força, Dados da Sorte, animal chocado) e a cinemática do
-- lançamento mostra o resultado (CastCinematicController).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)
local Remotes = require(Shared.Remotes)
local Signal = require(Shared.Util.Signal)

local CastCinematicController = require(script.Parent.CastCinematicController)
local DataController = require(script.Parent.DataController)
local NotificationController = require(script.Parent.NotificationController)

local FishingController = {
	Thrown = Signal.new(), -- (cooldown)
	StateChanged = Signal.new(), -- ("idle" | "entry" | "aiming" | "casting" | "cinematic")
	DockChanged = Signal.new(), -- (atDock: boolean)
}

local player = Players.LocalPlayer

local touchBinding: InputBinding? = nil
local lastCast = -math.huge
local lastDockHint = -math.huge

local state = "idle" -- "idle" | "entry" | "aiming" | "casting" | "cinematic"
local atDock = false
local rodEquipped = false
local castSpots: { BasePart } = {}
local frozenUntil = 0 -- ponteiro parado mostrando o valor escolhido
local frozenAlpha = 0
local autoTarget = 16
local ui: { [string]: GuiObject } = {}

local function setState(newState: string)
	state = newState
	FishingController.StateChanged:Fire(newState)
end

local function getRoot(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function FishingController:GetPower(): number
	return Formulas.playerPower(DataController:Get())
end

function FishingController:GetCooldown(): number
	return Config.ThrowCooldown
end

function FishingController:GetState(): string
	return state
end

function FishingController:IsAtDock(): boolean
	return atDock
end

function FishingController:IsAutoEnabled(): boolean
	local settings = DataController:Get("Settings")
	-- Passe "AutoThrow" ou admin (o painel de admin liga a pesca automática)
	local allowed = DataController:HasPass("AutoThrow") or player:GetAttribute("IsAdmin") == true
	return allowed and settings ~= nil and settings.AutoThrow == true
end

local function refreshCastSpots()
	local map = Workspace:FindFirstChild("Map")
	local docks = map and map:FindFirstChild("Docks")
	local list = {}
	if docks then
		for _, descendant in docks:GetDescendants() do
			if descendant:IsA("BasePart") and descendant:GetAttribute("CastSpot") then
				table.insert(list, descendant)
			end
		end
	end
	castSpots = list
end

local function nearDock(root: BasePart): boolean
	for _, spot in castSpots do
		local offset = spot.Position - root.Position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude <= Config.DockRadius and math.abs(offset.Y) < 8 then
			return true
		end
	end
	return false
end

-- Ângulo de mira a partir da câmera (0 = reto mar adentro), limitado aos lados.
local function aimAngle(): number
	local camera = Workspace.CurrentCamera
	local look = camera.CFrame.LookVector
	if look.Z > 0.2 then
		return 0
	end
	local limit = math.rad(Config.MaxCastAngle)
	return math.clamp(math.atan2(look.X, -look.Z), -limit, limit)
end

-- Mouse sobre algum botão/janela da UI?
local function pointerOverGui(): boolean
	local location = UserInputService:GetMouseLocation()
	local inset = GuiService:GetGuiInset()
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end
	-- Testa com e sem o inset do topo (telas com IgnoreGuiInset usam a posição crua do mouse)
	for _, position in { location - inset, location } do
		for _, object in playerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
			if object.Visible and (object:IsA("GuiButton") or object.Active) then
				return true
			end
		end
	end
	return false
end

---------------------------------------------------------------------
-- UI: medidor de força
---------------------------------------------------------------------

local function newFrame(name: string, props: { [string]: any }, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BorderSizePixel = 0
	for key, value in props do
		(frame :: any)[key] = value
	end
	frame.Parent = parent
	return frame
end

local function corner(parent: Instance, scale: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = parent
end

local function stroke(parent: Instance, thickness: number, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = color or Color3.fromHex("#120F1D")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function label(name: string, parent: Instance, size: UDim2, position: UDim2): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Size = size
	text.Position = position
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromHex("#120F1D")
	s.Parent = text
	text.Parent = parent
	return text
end

local function buildMeter(screen: ScreenGui)
	local panel = newFrame("Meter", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.8, 0.5),
		Size = UDim2.fromScale(0.17, 0.62),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.fromHex("#1E1B2E"),
		BackgroundTransparency = 0.15,
		Visible = false,
	}, screen)
	corner(panel, 0.14)
	stroke(panel, 4, Color3.fromHex("#FFD54F"))

	local title = label("Title", panel, UDim2.fromScale(0.9, 0.07), UDim2.fromScale(0.05, 0.015))
	title.TextColor3 = Color3.fromHex("#FFD54F")

	local bar = newFrame("Bar", {
		Position = UDim2.fromScale(0.36, 0.1),
		Size = UDim2.fromScale(0.3, 0.72),
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, panel)
	corner(bar, 0.3)
	stroke(bar, 3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90 -- 0 = topo
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#2EE66B")),
		ColorSequenceKeypoint.new(0.35, Color3.fromHex("#B6F23A")),
		ColorSequenceKeypoint.new(0.6, Color3.fromHex("#FFD23F")),
		ColorSequenceKeypoint.new(0.82, Color3.fromHex("#FF8A2B")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#FF2E2E")),
	})
	gradient.Parent = bar

	-- Números 0, 5, 10, 15, 20 ao lado da barra
	for value = 0, Config.MeterMax, 5 do
		local y = 0.1 + 0.72 * (1 - value / Config.MeterMax)
		local tick = label("Tick" .. value, panel, UDim2.fromScale(0.28, 0.05), UDim2.fromScale(0.04, y))
		tick.AnchorPoint = Vector2.new(0, 0.5)
		tick.TextXAlignment = Enum.TextXAlignment.Right
		tick.Text = tostring(value)
		newFrame("Line" .. value, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 1 - value / Config.MeterMax),
			Size = UDim2.new(0.25, 0, 0, 2),
			BackgroundColor3 = Color3.fromHex("#120F1D"),
			BackgroundTransparency = 0.3,
		}, bar)
	end

	-- Ponteiro: linha branca atravessando a barra + valor ao lado
	local needle = newFrame("Needle", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(-0.25, 1),
		Size = UDim2.new(1.5, 0, 0, 6),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
	}, bar)
	corner(needle, 0.5)
	stroke(needle, 2)
	local value = label("Value", needle, UDim2.fromScale(0.9, 8), UDim2.fromScale(1.05, 0.5))
	value.AnchorPoint = Vector2.new(0, 0.5)
	value.SizeConstraint = Enum.SizeConstraint.RelativeXX
	value.Size = UDim2.fromScale(0.6, 0.45)
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.ZIndex = 4

	-- Marca 🎯: valor mínimo do medidor para a isca chegar na área escolhida no Mapa do Mar
	local targetMark = newFrame("TargetMark", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(-0.35, 0.5),
		Size = UDim2.new(1.7, 0, 0, 4),
		BackgroundColor3 = Color3.fromHex("#4FC3F7"),
		ZIndex = 2,
		Visible = false,
	}, bar)
	local targetIcon = label("Icon", targetMark, UDim2.fromScale(0.5, 8), UDim2.fromScale(-0.55, 0.5))
	targetIcon.AnchorPoint = Vector2.new(0, 0.5)
	targetIcon.SizeConstraint = Enum.SizeConstraint.RelativeXX
	targetIcon.Size = UDim2.fromScale(0.4, 0.4)
	targetIcon.Text = "🎯"
	ui.TargetMark = targetMark

	local hint = label("Hint", panel, UDim2.fromScale(0.92, 0.06), UDim2.fromScale(0.04, 0.84))

	-- Dica parado na doca: "Clique para preparar a vara"
	local prepHint = label("PrepHint", screen, UDim2.fromScale(0.5, 0.06), UDim2.fromScale(0.25, 0.74))
	prepHint.TextColor3 = Color3.fromHex("#FFE066")
	prepHint.Visible = false
	ui.PrepHint = prepHint
	local reach = label("Reach", panel, UDim2.fromScale(0.92, 0.05), UDim2.fromScale(0.04, 0.915))
	reach.TextColor3 = Color3.fromHex("#C9C3E6")

	-- Resultado do lançamento (grande, no centro)
	local result = label("Result", screen, UDim2.fromScale(0.4, 0.08), UDim2.fromScale(0.3, 0.6))
	result.Visible = false
	local resultSub = label("ResultSub", result, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 1))
	resultSub.TextColor3 = Color3.fromHex("#FFFFFF")

	ui.Meter = panel
	ui.MeterTitle = title
	ui.MeterBar = bar
	ui.Needle = needle
	ui.NeedleValue = value
	ui.MeterHint = hint
	ui.MeterReach = reach
	ui.Result = result
	ui.ResultSub = resultSub
end

local function inputKind(): string
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "Touch"
	elseif input == Enum.PreferredInput.Gamepad then
		return "Pad"
	end
	return "Mouse"
end

local function meterColor(alpha: number): Color3
	if alpha >= 0.9 then
		return Color3.fromHex("#2EE66B")
	elseif alpha >= 0.65 then
		return Color3.fromHex("#B6F23A")
	elseif alpha >= 0.4 then
		return Color3.fromHex("#FFD23F")
	end
	return Color3.fromHex("#FF5A2E")
end

local function updateMeter()
	local panel = ui.Meter
	if not panel then
		return
	end
	-- Só aparece com o boneco ajoelhado (depois da entrada); some ao lançar
	local show = atDock and (state == "aiming" or (state == "casting" and os.clock() < frozenUntil))
	panel.Visible = show
	if not show then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local alpha = if os.clock() < frozenUntil then frozenAlpha else Formulas.meterAlpha(now)
	local value = math.floor(alpha * Config.MeterMax + 0.5)
	local needle = ui.Needle
	if needle then
		needle.Position = UDim2.fromScale(-0.25, 1 - alpha)
	end
	local valueLabel = ui.NeedleValue :: TextLabel?
	if valueLabel then
		valueLabel.Text = tostring(value)
		valueLabel.TextColor3 = meterColor(alpha)
	end
	local title = ui.MeterTitle :: TextLabel?
	if title then
		title.Text = Localization.T("Meter_Title")
	end
	local hint = ui.MeterHint :: TextLabel?
	if hint then
		hint.Text = if FishingController:IsAutoEnabled()
			then Localization.T("Fish_Auto")
			else Localization.T("Meter_Hint" .. inputKind())
	end
	local power = FishingController:GetPower()
	local targetZone = Formulas.targetZone(DataController:Get(), power)
	local mark = ui.TargetMark
	if mark then
		local needed = if targetZone then Formulas.meterToReach(targetZone, power) else 0
		mark.Visible = needed > 0
		mark.Position = UDim2.fromScale(-0.35, 1 - needed / Config.MeterMax)
	end
	local reach = ui.MeterReach :: TextLabel?
	if reach then
		reach.Text = if targetZone
			then Localization.T("Meter_Target", { Localization.T(targetZone.NameKey) })
			else Localization.T("Meter_Reach", { power })
	end
end

local function buildGui(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "FishingGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 5
	screen.Parent = player:WaitForChild("PlayerGui")
	buildMeter(screen)
	return screen
end

function FishingController:IsRodEquipped(): boolean
	return rodEquipped
end

---------------------------------------------------------------------
-- Preparar / lançar
---------------------------------------------------------------------

local function faceSea(angle: number)
	local root = getRoot()
	if root then
		local direction = Vector3.new(math.sin(angle), 0, -math.cos(angle))
		root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)
	end
end

local function cancel()
	if state == "entry" or state == "aiming" or state == "cinematic" or state == "casting" then
		CastCinematicController:Cancel()
		setState("idle")
	end
end

local function cast()
	local clickTime = Workspace:GetServerTimeNow()
	local aim = aimAngle()
	frozenAlpha = Formulas.meterAlpha(clickTime)
	frozenUntil = os.clock() + 1.2
	setState("casting")
	lastCast = os.clock()
	autoTarget = Random.new():NextInteger(13, Config.MeterMax)
	FishingController.Thrown:Fire(FishingController:GetCooldown())
	local auto = FishingController:IsAutoEnabled()
	task.spawn(function()
		local ok, result = pcall(function()
			return Remotes.Functions.CastBait:InvokeServer(clickTime, aim)
		end)
		if state ~= "casting" then
			return
		end
		if ok and type(result) == "table" and result.ok then
			setState("cinematic")
			CastCinematicController:Cast(result, auto, function()
				lastCast = os.clock()
				setState("idle")
			end)
		else
			if ok and type(result) == "table" and type(result.err) == "string" then
				NotificationController:ShowKey(result.err, nil, "error")
			end
			CastCinematicController:Cancel()
			setState("idle")
		end
	end)
end

-- Clique parado na doca: prepara (entrada) e mostra o medidor.
function FishingController:TryCast(fromMouse: boolean?)
	if not DataController.Ready or state ~= "idle" then
		return
	end
	if
		fromMouse
		and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and pointerOverGui()
	then
		return
	end
	if not rodEquipped then
		return
	end
	if not atDock then
		if not fromMouse and os.clock() - lastDockHint > 2 then
			lastDockHint = os.clock()
			NotificationController:ShowKey("Fish_GoToDock", nil, "info")
		end
		return
	end
	if os.clock() - lastCast < 0.4 then
		return
	end
	faceSea(aimAngle())
	setState("entry")
	CastCinematicController:Entry(function()
		if state == "entry" then
			setState("aiming")
		end
	end)
end

-- Clique com o medidor na tela: lança.
local function tryLaunch(fromMouse: boolean)
	if state ~= "aiming" or not atDock then
		return
	end
	if
		fromMouse
		and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and pointerOverGui()
	then
		return
	end
	cast()
end

-- O HUD chama isto com o botão de toque (recriado quando o idioma muda).
function FishingController:SetTouchButton(button: GuiButton?)
	if touchBinding then
		touchBinding.UIButton = button
	end
end

local function updateHints()
	local prepHint = ui.PrepHint :: TextLabel?
	if not prepHint then
		return
	end
	local kind = inputKind()
	if state == "idle" and atDock and not FishingController:IsAutoEnabled() then
		prepHint.Visible = true
		prepHint.Text = if rodEquipped
			then Localization.T("Prep_Hint" .. kind)
			else Localization.T("Fish_EquipRod" .. (if kind == "Mouse" then "Key" else ""))
	else
		prepHint.Visible = false
	end
end

local function watchTools(character: Model)
	local function refresh()
		local tool = character:FindFirstChild("FishingRod")
		local equipped = tool ~= nil and tool:IsA("Tool")
		if equipped ~= rodEquipped then
			rodEquipped = equipped
			if not equipped then
				cancel()
			end
		end
	end
	character.ChildAdded:Connect(refresh)
	character.ChildRemoved:Connect(refresh)
	refresh()
end

function FishingController:Init()
	buildGui()

	local context = Instance.new("InputContext")
	context.Name = "TFTHA_Gameplay"
	context.Priority = 1500
	context.Sink = false

	local fishAction = Instance.new("InputAction")
	fishAction.Name = "Fish"
	fishAction.Type = Enum.InputActionType.Bool
	fishAction.Parent = context

	local mouseBinding = Instance.new("InputBinding")
	mouseBinding.Name = "MouseBinding"
	mouseBinding.KeyCode = Enum.KeyCode.MouseLeftButton
	mouseBinding.Parent = fishAction

	local gamepadBinding = Instance.new("InputBinding")
	gamepadBinding.Name = "GamepadBinding"
	gamepadBinding.KeyCode = Enum.KeyCode.ButtonR2
	gamepadBinding.Parent = fishAction

	local touch = Instance.new("InputBinding")
	touch.Name = "TouchBinding"
	touch.Parent = fishAction
	touchBinding = touch

	context.Parent = player:WaitForChild("PlayerScripts")

	fishAction.Pressed:Connect(function()
		if player:GetAttribute("ScopeOpen") then
			return
		end
		local byMouse = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		if state == "idle" then
			FishingController:TryCast(byMouse)
		elseif state == "aiming" then
			tryLaunch(byMouse)
		end
	end)

	RunService.RenderStepped:Connect(function()
		updateMeter()
		updateHints()
	end)

	local lastScan = 0
	RunService.Heartbeat:Connect(function()
		if not DataController.Ready then
			return
		end
		if #castSpots == 0 and os.clock() - lastScan > 1 then
			lastScan = os.clock()
			refreshCastSpots()
		end
		local root = getRoot()
		local nowAtDock = root ~= nil and nearDock(root)
		if nowAtDock ~= atDock then
			atDock = nowAtDock
			FishingController.DockChanged:Fire(atDock)
			-- Saiu da doca no meio da preparação/mira: cancela
			if not atDock and (state == "entry" or state == "aiming") then
				cancel()
			end
		end
		-- Pesca automática (passe): com a vara na mão, lança direto quando o ponteiro passa do alvo
		if
			state == "idle"
			and atDock
			and rodEquipped
			and FishingController:IsAutoEnabled()
			and os.clock() - lastCast >= FishingController:GetCooldown() + 0.3
			and Formulas.meterValue(Workspace:GetServerTimeNow()) >= autoTarget
		then
			faceSea(aimAngle())
			cast()
		end
	end)

	player.CharacterAdded:Connect(function(character)
		rodEquipped = false
		setState("idle")
		watchTools(character)
	end)
	if player.Character then
		watchTools(player.Character)
	end
end

return FishingController
