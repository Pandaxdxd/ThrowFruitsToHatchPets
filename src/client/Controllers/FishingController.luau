--!strict
-- Pescaria no cliente. Na ponta de uma doca aparece o medidor de força (vermelho embaixo → verde em cima,
-- 0 a 20). O jogador clica (mouse / R2 / botão de toque) na hora certa: quanto mais alto, mais longe vai a
-- isca e maior a sorte. O servidor calcula o valor pelo relógio do servidor; o cliente só diz quando clicou.
-- Depois que o ovo morde vem o minigame de puxar (segurar = zona sobe, soltar = zona desce).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)
local Remotes = require(Shared.Remotes)
local Signal = require(Shared.Util.Signal)
local Zones = require(Shared.Zones)

local DataController = require(script.Parent.DataController)
local HatchAnimationController = require(script.Parent.HatchAnimationController)
local NotificationController = require(script.Parent.NotificationController)
local SoundController = require(script.Parent.SoundController)

local FishingController = {
	Thrown = Signal.new(), -- (cooldown)
	StateChanged = Signal.new(), -- ("idle" | "casting" | "waiting" | "reeling" | "hatching")
	DockChanged = Signal.new(), -- (atDock: boolean)
}

local player = Players.LocalPlayer

local touchBinding: InputBinding? = nil
local holding = false
local lastCast = -math.huge
local lastDockHint = -math.huge

-- Estado da pescaria
local state = "idle" -- "idle" | "casting" | "waiting" | "reeling" | "hatching"
local sessionId: string? = nil
local waitingSince = 0
local atDock = false
local castSpots: { BasePart } = {}
local frozenUntil = 0 -- ponteiro parado mostrando o valor escolhido
local frozenAlpha = 0
local autoTarget = 16
local hatchingSince = 0

-- Minigame
type Reel = {
	sessionId: string,
	params: Formulas.ReelParams,
	zonePos: number,
	zoneVel: number,
	markerPos: number,
	markerTarget: number,
	markerPause: number,
	progress: number,
	started: number,
	auto: boolean,
	rng: Random,
	isEvent: boolean,
}
local reel: Reel? = nil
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
	for _, object in playerGui:GetGuiObjectsAtPosition(location.X - inset.X, location.Y - inset.Y) do
		if object.Visible and (object:IsA("GuiButton") or object.Active) then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------
-- UI: medidor de força e minigame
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

	local hint = label("Hint", panel, UDim2.fromScale(0.92, 0.06), UDim2.fromScale(0.04, 0.84))
	local reach = label("Reach", panel, UDim2.fromScale(0.92, 0.05), UDim2.fromScale(0.04, 0.915))
	reach.TextColor3 = Color3.fromHex("#C9C3E6")

	-- Resultado do lançamento (grande, no centro)
	local result = label("Result", screen, UDim2.fromScale(0.4, 0.08), UDim2.fromScale(0.3, 0.3))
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

local function buildReel(screen: ScreenGui)
	local panel = newFrame("Panel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.68, 0.5),
		Size = UDim2.fromScale(0.16, 0.56),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Color3.fromHex("#2A2640"),
		BackgroundTransparency = 0.1,
		Visible = false,
	}, screen)
	corner(panel, 0.12)
	stroke(panel, 4)

	local bar = newFrame("Bar", {
		Position = UDim2.fromScale(0.12, 0.04),
		Size = UDim2.fromScale(0.46, 0.84),
		BackgroundColor3 = Color3.fromHex("#16314A"),
		ClipsDescendants = true,
	}, panel)
	corner(bar, 0.18)
	stroke(bar, 3)
	local water = Instance.new("UIGradient")
	water.Color = ColorSequence.new(Color3.fromHex("#4FC3F7"), Color3.fromHex("#0D47A1"))
	water.Rotation = 90
	water.Parent = bar

	local zone = newFrame("Zone", {
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromScale(1, 0.25),
		Position = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.fromHex("#5CD65C"),
		BackgroundTransparency = 0.25,
	}, bar)
	corner(zone, 0.2)
	local zoneStroke = Instance.new("UIStroke")
	zoneStroke.Thickness = 2
	zoneStroke.Color = Color3.fromHex("#C8FFC8")
	zoneStroke.Parent = zone

	local marker = label("Marker", bar, UDim2.fromScale(1.1, 0.12), UDim2.fromScale(-0.05, 0.5))
	marker.AnchorPoint = Vector2.new(0, 0.5)
	marker.Text = "🥚"
	marker.ZIndex = 3

	local progressBack = newFrame("ProgressBack", {
		Position = UDim2.fromScale(0.68, 0.04),
		Size = UDim2.fromScale(0.18, 0.84),
		BackgroundColor3 = Color3.fromHex("#120F1D"),
	}, panel)
	corner(progressBack, 0.4)
	local progressFill = newFrame("ProgressFill", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.3),
		BackgroundColor3 = Color3.fromHex("#FFD54F"),
	}, progressBack)
	corner(progressFill, 0.4)

	local hint = label("Hint", panel, UDim2.fromScale(0.96, 0.08), UDim2.fromScale(0.02, 0.9))

	local title = label("Title", screen, UDim2.fromScale(0.5, 0.09), UDim2.fromScale(0.25, 0.2))
	title.TextColor3 = Color3.fromHex("#FFD54F")
	title.Visible = false

	ui.Panel = panel
	ui.Bar = bar
	ui.Zone = zone
	ui.Marker = marker
	ui.ProgressFill = progressFill
	ui.Hint = hint
	ui.Title = title
end

local function buildGui(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "FishingGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 5
	screen.Parent = player:WaitForChild("PlayerGui")
	buildMeter(screen)
	buildReel(screen)
	return screen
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

local function showTitle(text: string, color: Color3)
	local title = ui.Title :: TextLabel?
	if not title then
		return
	end
	title.Text = text
	title.TextColor3 = color
	title.Visible = true
	title.Size = UDim2.fromScale(0.3, 0.05)
	TweenService:Create(
		title,
		TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(0.5, 0.09) }
	):Play()
	task.delay(1.3, function()
		if title.Text == text then
			title.Visible = false
		end
	end)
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

local function showResult(meter: number, distance: number, luck: number, zoneId: string?)
	local result = ui.Result :: TextLabel?
	local sub = ui.ResultSub :: TextLabel?
	if not result or not sub then
		return
	end
	local alpha = meter / Config.MeterMax
	local key = if meter >= Config.MeterMax
		then "Meter_Perfect"
		elseif alpha >= 0.75 then "Meter_Great"
		elseif alpha >= 0.4 then "Meter_Good"
		else "Meter_Weak"
	local zone = if zoneId then Zones.get(zoneId) else nil
	result.Text = Localization.T(key) .. "  " .. meter .. "/" .. Config.MeterMax
	result.TextColor3 = meterColor(alpha)
	sub.Text = Localization.T("Meter_Result", { distance, string.format("%.1f", luck) })
		.. (if zone then "  •  " .. Localization.T(zone.NameKey) else "")
	result.Visible = true
	result.Size = UDim2.fromScale(0.25, 0.05)
	TweenService:Create(
		result,
		TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(0.4, 0.08) }
	):Play()
	local shownText = result.Text
	task.delay(2.2, function()
		if result.Text == shownText then
			result.Visible = false
		end
	end)
end

local function updateMeter()
	local panel = ui.Meter
	if not panel then
		return
	end
	-- Some ao lançar e só volta quando o personagem chocado já entrou no inventário
	local show = atDock and state == "idle"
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
		hint.TextTransparency = if state == "idle" then 0 else 0.6
	end
	local reach = ui.MeterReach :: TextLabel?
	if reach then
		reach.Text = Localization.T("Meter_Reach", { FishingController:GetPower() })
	end
	panel.BackgroundTransparency = if state == "idle" then 0.15 else 0.45
end

---------------------------------------------------------------------
-- Minigame de puxar
---------------------------------------------------------------------

local function finishReel(success: boolean)
	local current = reel
	if not current then
		return
	end
	reel = nil
	Remotes.Events.ReelResult:FireServer(current.sessionId, success)
	sessionId = nil
	if ui.Panel then
		ui.Panel.Visible = false
	end
	if success then
		SoundController:Play("Hatch")
		showTitle(Localization.T("Fish_Caught"), Color3.fromHex("#5CD65C"))
	else
		showTitle(Localization.T("Fish_Lost"), Color3.fromHex("#FF4D4D"))
	end
	if success and not current.isEvent then
		-- Espera a animação de chocar terminar (personagem no inventário) para liberar o medidor
		hatchingSince = os.clock()
		setState("hatching")
	else
		setState("idle")
	end
	lastCast = os.clock()
end

local function startReel(info: any)
	if type(info) ~= "table" or type(info.sessionId) ~= "string" or info.sessionId ~= sessionId then
		return
	end
	local zoneId = if type(info.zoneId) == "string" then info.zoneId else "sakura"
	local fruitId = if type(info.fruitId) == "string" then info.fruitId else Fruits.DefaultId
	local data = DataController:Get()
	local params = Formulas.reelParams(zoneId, fruitId, data and data.Upgrades)
	local rng = Random.new()
	reel = {
		sessionId = info.sessionId,
		params = params,
		zonePos = math.max(0, 0.5 - params.catchZone / 2),
		zoneVel = 0,
		markerPos = 0.5,
		markerTarget = rng:NextNumber(0.1, 0.9),
		markerPause = 0,
		progress = params.start,
		started = os.clock(),
		auto = FishingController:IsAutoEnabled(),
		rng = rng,
		isEvent = zoneId == Zones.Event.Id,
	}
	setState("reeling")
	local zone = ui.Zone
	if zone then
		zone.Size = UDim2.fromScale(1, params.catchZone)
	end
	local hint = ui.Hint :: TextLabel?
	if hint then
		local kind = inputKind()
		hint.Text = if reel.auto
			then Localization.T("Fish_Auto")
			elseif kind == "Touch" then Localization.T("Fish_HoldTouch")
			elseif kind == "Pad" then Localization.T("Fish_HoldPad")
			else Localization.T("Fish_HoldMouse")
	end
	if ui.Panel then
		ui.Panel.Visible = true
	end
	showTitle(Localization.T("Fish_Bite"), Color3.fromHex("#FFD54F"))
end

local ZONE_ACCEL = 2.6
local ZONE_MAX_SPEED = 1.1

local function stepReel(dt: number)
	local current = reel
	if not current then
		return
	end
	local params = current.params
	local rng = current.rng
	local zoneSize = params.catchZone

	if current.markerPause > 0 then
		current.markerPause -= dt
	else
		local delta = current.markerTarget - current.markerPos
		local step = params.markerSpeed * dt * (0.7 + math.abs(math.sin(os.clock() * 2.3)) * 0.8)
		if math.abs(delta) <= step then
			current.markerPos = current.markerTarget
			current.markerTarget = math.clamp(current.markerPos + rng:NextNumber(-0.6, 0.6), 0.04, 0.96)
			if rng:NextNumber() < 0.35 then
				current.markerPause = rng:NextNumber(0.15, 0.6)
			end
		else
			current.markerPos += math.sign(delta) * step
		end
	end

	local up: boolean
	if current.auto then
		local zoneCenter = current.zonePos + zoneSize / 2
		up = current.markerPos > zoneCenter + current.zoneVel * 0.25
	else
		up = holding
	end
	current.zoneVel = math.clamp(
		current.zoneVel + (if up then ZONE_ACCEL else -ZONE_ACCEL) * dt,
		-ZONE_MAX_SPEED,
		ZONE_MAX_SPEED
	)
	current.zonePos += current.zoneVel * dt
	if current.zonePos < 0 then
		current.zonePos = 0
		current.zoneVel = math.max(0, -current.zoneVel * 0.3)
	elseif current.zonePos > 1 - zoneSize then
		current.zonePos = 1 - zoneSize
		current.zoneVel = math.min(0, -current.zoneVel * 0.3)
	end

	local inside = current.markerPos >= current.zonePos and current.markerPos <= current.zonePos + zoneSize
	if inside then
		current.progress += params.fill * dt
	else
		current.progress -= params.drain * dt
	end

	local zone = ui.Zone
	if zone then
		zone.Position = UDim2.fromScale(0, 1 - current.zonePos)
		zone.BackgroundColor3 = if inside then Color3.fromHex("#5CD65C") else Color3.fromHex("#FFA726")
	end
	local marker = ui.Marker
	if marker then
		marker.Position = UDim2.fromScale(-0.05, 1 - current.markerPos)
		marker.Rotation = math.sin(os.clock() * 12) * (if inside then 8 else 22)
	end
	local fill = ui.ProgressFill
	if fill then
		fill.Size = UDim2.fromScale(1, math.clamp(current.progress, 0, 1))
	end

	if current.progress >= 1 then
		finishReel(true)
	elseif current.progress <= 0 or os.clock() - current.started > 28 then
		finishReel(false)
	end
end

---------------------------------------------------------------------
-- Lançar / recolher
---------------------------------------------------------------------

local function faceSea(angle: number)
	local root = getRoot()
	if root then
		local direction = Vector3.new(math.sin(angle), 0, -math.cos(angle))
		root.CFrame = CFrame.lookAt(root.Position, root.Position + direction)
	end
end

local function cast()
	local clickTime = Workspace:GetServerTimeNow()
	local aim = aimAngle()
	frozenAlpha = Formulas.meterAlpha(clickTime)
	frozenUntil = os.clock() + 1.2
	faceSea(aim)
	setState("casting")
	lastCast = os.clock()
	autoTarget = Random.new():NextInteger(13, Config.MeterMax)
	FishingController.Thrown:Fire(FishingController:GetCooldown())
	task.spawn(function()
		local ok, result = pcall(function()
			return Remotes.Functions.CastBait:InvokeServer(clickTime, aim)
		end)
		if state ~= "casting" then
			return
		end
		if ok and type(result) == "table" and result.ok and type(result.sessionId) == "string" then
			sessionId = result.sessionId
			waitingSince = os.clock()
			setState("waiting")
			if type(result.meter) == "number" then
				frozenAlpha = result.meter / Config.MeterMax
				showResult(
					result.meter,
					tonumber(result.distance) or 0,
					tonumber(result.luck) or 1,
					result.zoneId
				)
			end
			if not result.hasEgg then
				NotificationController:ShowKey("Fish_NoEgg", nil, "info")
			end
		else
			if ok and type(result) == "table" and type(result.err) == "string" then
				NotificationController:ShowKey(result.err, nil, "error")
			end
			setState("idle")
		end
	end)
end

local function reelIn()
	if sessionId then
		Remotes.Events.ReelResult:FireServer(sessionId, false)
	end
	sessionId = nil
	setState("idle")
	lastCast = os.clock()
end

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
	if not atDock then
		if not fromMouse and os.clock() - lastDockHint > 2 then
			lastDockHint = os.clock()
			NotificationController:ShowKey("Fish_GoToDock", nil, "info")
		end
		return
	end
	if os.clock() - lastCast < FishingController:GetCooldown() then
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
		holding = true
		local byMouse = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		if state == "idle" then
			FishingController:TryCast(byMouse)
		elseif state == "waiting" and os.clock() - waitingSince > 0.6 then
			-- Clicar enquanto espera a mordida recolhe a isca
			reelIn()
		end
	end)
	fishAction.Released:Connect(function()
		holding = false
	end)

	Remotes.Events.Hooked.OnClientEvent:Connect(startReel)

	-- O servidor encerrou a pesca (ovo escapou, morreu, isca sem ovo recolhida, etc.)
	Remotes.Events.FishingState.OnClientEvent:Connect(function(who: Player, newState: string)
		if who ~= player or newState ~= "ended" then
			return
		end
		if reel then
			reel = nil
			if ui.Panel then
				ui.Panel.Visible = false
			end
		end
		if state == "waiting" or state == "reeling" then
			sessionId = nil
			setState("idle")
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		stepReel(dt)
		updateMeter()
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
		end
		-- Chocando: libera o medidor quando a animação acaba (ou se o resultado nunca chegar)
		if state == "hatching" then
			local elapsed = os.clock() - hatchingSince
			if (elapsed > 1.5 and not HatchAnimationController:IsBusy()) or elapsed > 20 then
				lastCast = os.clock() - FishingController:GetCooldown() + 0.4
				setState("idle")
			end
		end
		-- Isca sem ovo: recolhe sozinha depois de um tempo
		if state == "waiting" and sessionId and os.clock() - waitingSince > 14 then
			reelIn()
		end
		-- Pesca automática (passe): clica quando o ponteiro passa do alvo sorteado
		if
			state == "idle"
			and atDock
			and FishingController:IsAutoEnabled()
			and os.clock() - lastCast >= FishingController:GetCooldown() + 0.3
			and Formulas.meterValue(Workspace:GetServerTimeNow()) >= autoTarget
		then
			cast()
		end
	end)

	player.CharacterAdded:Connect(function()
		reel = nil
		sessionId = nil
		if ui.Panel then
			ui.Panel.Visible = false
		end
		setState("idle")
	end)
end

return FishingController
