--!strict
-- Cinemática do lançamento (só no cliente; o servidor já decidiu tudo).
--
-- Entrada (ao preparar a vara): barras de cinema, o boneco joga a vara girando para o céu (a câmera olha
-- para cima), pega e se ajoelha na beira da doca. Então aparece o medidor de força.
--
-- Lançamento: o boneco arremessa; clarão branco, câmera lenta na fruta com redemoinho de vento, placa
-- "🍀 Sorte x1 🍀" e os Dados da Sorte rolando um a um (cada um multiplica a placa). O total aparece grande
-- no meio e sobe para a placa. Depois a câmera segue a fruta voando pelo mar (o nome da fase troca no topo),
-- splash, o ovo sai da água e cresce quicando enquanto a chance sobe ("[1 em 3]" → "[1 em 12]"...), racha em
-- cascas voxel e o animal aparece com nome, raridade e renda. Clique para continuar.
--
-- Com "Animações" desligado nas configurações tudo fica curto (sem entrada, dados e voo rápidos).

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Factories.CharacterFactory)
local ArremessoPesca = require(Shared.Animations.ArremessoPesca)
local Characters = require(Shared.Characters)
local Config = require(Shared.Config)
local Dice = require(Shared.Dice)
local EggFactory = require(Shared.Factories.EggFactory)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Zones = require(Shared.Zones)

local DataController = require(script.Parent.DataController)
local SoundController = require(script.Parent.SoundController)
local DiceIcons = require(script.Parent.Parent.UI.DiceIcons)

local CastCinematicController = {}

local player = Players.LocalPlayer

-- Animação "ArremessoPesca": a entrada vai até a pose pronta (isca no anzol); o lançamento continua dela
-- até soltar a linha (marcador SoltarLinha).
local ENTRY_SPEED = 1.3
local CAST_SPEED = 1.5
local READY_TIME = ArremessoPesca.ReadyTime
local BAIT_TIME = ArremessoPesca.Markers.IscaNoAnzol
local RELEASE_TIME = ArremessoPesca.Markers.SoltarLinha
-- Na animação de pesca a mão gira diferente do andar: a vara precisa de outra pegada para apontar para cima
local FISH_GRIP = CFrame.new(0, -0.3, 0) * CFrame.Angles(math.rad(-40), 0, 0)
-- Ao pegar a vara a mão ainda está baixa (pegada normal); a troca para a pegada de pesca acontece
-- aos poucos enquanto ele coloca a isca, entre estes dois pontos da animação
local GRIP_BLEND_START = 1.12
local GRIP_BLEND_END = ArremessoPesca.Markers.IscaNoAnzol
local screen: ScreenGui
local topBar: Frame
local bottomBar: Frame
local flashFrame: Frame
local actionLines: Frame
local banner: TextLabel
local bannerScale: UIScale
local zoneBadge: TextLabel
local diceRow: Frame
local bigLuck: TextLabel
local bigScale: UIScale
local oddsLabel: TextLabel
local oddsScale: UIScale
local reveal: Frame
local revealName: TextLabel
local revealRarity: TextLabel
local revealIncome: TextLabel
local revealExtra: TextLabel
local continueLabel: TextLabel
local fade: Frame

local fishTrack: AnimationTrack? = nil
local hookedBait: BasePart? = nil
local studioAnimationId: string? = nil
local savedGrip: CFrame? = nil
local busy = false
local runId = 0
local hiddenGuis: { ScreenGui } = {}
local worldStuff: { Instance } = {}

---------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------

local function animationsOn(): boolean
	local settings = DataController:Get("Settings")
	return not (settings and settings.Animations == false)
end

local function character(): Model?
	return player.Character
end

local function root(): BasePart?
	local c = character()
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function animator(): Animator?
	local c = character()
	local humanoid = c and c:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid:FindFirstChildOfClass("Animator")
end

local function rodTool(): Tool?
	local c = character()
	local tool = c and c:FindFirstChild("FishingRod")
	return if tool and tool:IsA("Tool") then tool else nil
end

local function loadTrack(id: string, priority: Enum.AnimationPriority): AnimationTrack?
	local a = animator()
	if not a then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local ok, track = pcall(function()
		return a:LoadAnimation(animation)
	end)
	if not ok or not track then
		return nil
	end
	track.Priority = priority
	track.Looped = false
	return track
end

local function controls(enabled: boolean)
	local scripts = player:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if not module then
		return
	end
	local ok, playerModule = pcall(require, module)
	if ok and playerModule then
		local c = (playerModule :: any):GetControls()
		if enabled then
			c:Enable()
		else
			c:Disable()
		end
	end
end

local function hideHud(hide: boolean)
	if hide then
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		for _, gui in if playerGui then playerGui:GetChildren() else {} do
			if gui:IsA("ScreenGui") and gui ~= screen and gui.Enabled and gui.Name ~= "ScopeGui" then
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

local function letterbox(show: boolean, seconds: number?)
	local info = TweenInfo.new(seconds or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(topBar, info, { Size = UDim2.fromScale(1, if show then 0.11 else 0) }):Play()
	TweenService:Create(bottomBar, info, { Size = UDim2.fromScale(1, if show then 0.11 else 0) }):Play()
end

local function flash(strength: number, seconds: number?)
	flashFrame.BackgroundTransparency = 1 - strength
	TweenService:Create(flashFrame, TweenInfo.new(seconds or 0.35), { BackgroundTransparency = 1 }):Play()
end

local function showActionLines(seconds: number)
	actionLines.Visible = true
	actionLines.Rotation = Random.new():NextNumber(0, 360)
	task.delay(seconds, function()
		actionLines.Visible = false
	end)
end

local function track(instance: Instance)
	table.insert(worldStuff, instance)
end

local function cleanupWorld()
	for _, instance in worldStuff do
		instance:Destroy()
	end
	table.clear(worldStuff)
end

local function camera(): Camera
	return Workspace.CurrentCamera
end

local function scriptable()
	camera().CameraType = Enum.CameraType.Scriptable
end

local function restoreCamera()
	local cam = camera()
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	local c = character()
	local humanoid = c and c:FindFirstChildOfClass("Humanoid")
	if humanoid then
		cam.CameraSubject = humanoid
	end
end

-- Move a câmera suavemente até um CFrame.
local function tweenCamera(target: CFrame, seconds: number, style: Enum.EasingStyle?)
	TweenService:Create(
		camera(),
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = target }
	):Play()
end

local function formatLuck(value: number): string
	if value < 10 then
		local rounded = math.floor(value * 10 + 0.5) / 10
		return if rounded == math.floor(rounded)
			then tostring(math.floor(rounded))
			else string.format("%.1f", rounded)
	end
	return Format.short(math.floor(value + 0.5))
end

local function luckColor(value: number): Color3
	if value >= 1000 then
		return Color3.fromHex("#FF6FD8")
	elseif value >= 100 then
		return Color3.fromHex("#FFD23F")
	elseif value >= 10 then
		return Color3.fromHex("#7FE3FF")
	end
	return Color3.new(1, 1, 1)
end

local function setBanner(value: number, bump: boolean)
	banner.Text = Localization.T("Dice_Luck", { formatLuck(value) })
	banner.TextColor3 = luckColor(value)
	if bump then
		bannerScale.Scale = 1.3
		TweenService:Create(
			bannerScale,
			TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
	end
end

local function popupText(parent: GuiObject, text: string, color: Color3, rise: number?)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.fromScale(0.5, 0)
	label.Size = UDim2.fromScale(1.5, 0.7)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.ZIndex = 8
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.fromHex("#1A1230")
	s.Parent = label
	label.Parent = parent
	TweenService:Create(
		label,
		TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.5, -(rise or 0.6)), TextTransparency = 1 }
	):Play()
	TweenService:Create(s, TweenInfo.new(0.8), { Transparency = 1 }):Play()
	task.delay(0.85, function()
		label:Destroy()
	end)
end

local function shake(power: number, seconds: number)
	local cam = camera()
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > seconds or cam.CameraType ~= Enum.CameraType.Scriptable then
			connection:Disconnect()
			return
		end
		local k = power * (1 - t / seconds)
		cam.CFrame *= CFrame.new(math.noise(t * 30, 1) * k, math.noise(t * 30, 2) * k, 0)
	end)
end

-- Espera, mas para cedo se a cinemática foi cancelada.
local function wait(seconds: number, myId: number): boolean
	local finish = os.clock() + seconds
	while os.clock() < finish do
		if runId ~= myId then
			return false
		end
		task.wait()
	end
	return runId == myId
end

---------------------------------------------------------------------
-- Entrada: pega a vara, coloca a isca no anzol e fica pronto (animação ArremessoPesca)
---------------------------------------------------------------------

-- Id da animação: o asset publicado (Config) ou, no Studio, um id temporário da KeyframeSequence.
local function fishingAnimationId(): string?
	if Config.FishingAnimationId ~= "" then
		return Config.FishingAnimationId
	end
	if not RunService:IsStudio() then
		return nil
	end
	if not studioAnimationId then
		local ok, id = pcall(function()
			return KeyframeSequenceProvider:RegisterKeyframeSequence(ArremessoPesca.build())
		end)
		studioAnimationId = if ok then id else nil
	end
	return studioAnimationId
end

local function rodTipAttachment(): Attachment?
	local tool = rodTool()
	local pole = tool and tool:FindFirstChild("Pole")
	return pole and pole:FindFirstChild("RodTip") :: Attachment?
end

-- Pegada da vara durante a cinemática (só no cliente). blend: 0 = pegada normal, 1 = pegada de pesca.
-- Desligar volta à pegada normal.
local function setFishingGrip(on: boolean, blend: number?)
	local tool = rodTool()
	if on then
		if tool and not savedGrip then
			savedGrip = tool.Grip
		end
		if tool and savedGrip then
			tool.Grip = savedGrip:Lerp(FISH_GRIP, math.clamp(blend or 1, 0, 1))
		end
	else
		if tool and savedGrip then
			tool.Grip = savedGrip
		end
		savedGrip = nil
	end
end

local function clearBait()
	if hookedBait then
		hookedBait:Destroy()
		hookedBait = nil
	end
end

-- Fruta pendurada no anzol (aparece no marcador IscaNoAnzol e some ao soltar a linha).
local function hangBait()
	clearBait()
	local tip = rodTipAttachment()
	if not tip then
		return
	end
	local bait = Fruits.makePart(DataController:Get("SelectedFruit") or Fruits.DefaultId)
	bait.Name = "HookedBait"
	bait.Anchored = false
	bait.CanCollide = false
	bait.CanQuery = false
	bait.Massless = true
	local full = bait.Size
	bait.Size = full * 0.1
	bait.CFrame = tip.WorldCFrame * CFrame.new(0, -0.8, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = tip.Parent :: BasePart
	weld.Part1 = bait
	weld.Parent = bait
	bait.Parent = Workspace
	TweenService
		:Create(bait, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = full })
		:Play()
	hookedBait = bait
end

function CastCinematicController:IsBusy(): boolean
	return busy
end

-- Prepara o lançamento. onDone é chamado com o boneco pronto (vara com isca) para o medidor de força.
function CastCinematicController:Entry(onDone: () -> ())
	runId += 1
	local myId = runId
	busy = true
	controls(false)
	if fishTrack then
		fishTrack:Stop(0)
	end
	local id = fishingAnimationId()
	fishTrack = if id then loadTrack(id, Enum.AnimationPriority.Action4) else nil
	local fish = fishTrack
	if fish then
		setFishingGrip(true, 0)
	end
	local r = root()
	if not fish or not r then
		hangBait()
		busy = false
		onDone()
		return
	end

	if not animationsOn() then
		fish:Play(0)
		fish.TimePosition = READY_TIME
		fish:AdjustSpeed(0)
		setFishingGrip(true, 1)
		hangBait()
		busy = false
		onDone()
		return
	end

	task.spawn(function()
		letterbox(true)
		hideHud(true)
		scriptable()
		local cam = camera()
		local base = r.CFrame
		-- Câmera atrás e à direita (os postes ficam na ponta da doca): dá para ver a vara e a isca
		cam.CFrame =
			CFrame.lookAt((base * CFrame.new(5, 2.6, 4.5)).Position, base.Position + Vector3.new(0, 1.2, 0))
		tweenCamera(
			CFrame.lookAt((base * CFrame.new(4.5, 2.3, 3.5)).Position, base.Position + Vector3.new(0, 1.4, 0)),
			1.6
		)
		fish:Play(0.1)
		fish:AdjustSpeed(ENTRY_SPEED)
		SoundController:Play("Throw")
		local baited = false
		while fish.IsPlaying and fish.TimePosition < READY_TIME do
			if runId ~= myId then
				return
			end
			local blend = (fish.TimePosition - GRIP_BLEND_START) / (GRIP_BLEND_END - GRIP_BLEND_START)
			setFishingGrip(true, blend)
			if not baited and fish.TimePosition >= BAIT_TIME then
				baited = true
				hangBait()
				flash(0.25, 0.15)
			end
			task.wait()
		end
		if not baited then
			hangBait()
		end
		fish:AdjustSpeed(0)
		fish.TimePosition = READY_TIME
		setFishingGrip(true, 1)
		letterbox(false)
		hideHud(false)
		-- Câmera atrás do boneco olhando o mar (senão o poste da doca tampa o medidor)
		local behind = r.CFrame * CFrame.new(1.5, 3.5, 10)
		cam.CFrame = CFrame.lookAt(behind.Position, (r.CFrame * CFrame.new(0, 1, -30)).Position)
		restoreCamera()
		busy = false
		onDone()
	end)
end
---------------------------------------------------------------------
-- Lançamento
---------------------------------------------------------------------

local function newDie(tierId: string, order: number): (Frame, UIScale)
	local holder = Instance.new("Frame")
	holder.Name = "Die" .. order
	holder.LayoutOrder = order
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.SizeConstraint = Enum.SizeConstraint.RelativeYY
	holder.Parent = diceRow
	local icon = DiceIcons.Create(tierId, nil)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.9, 0.9)
	icon.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = icon
	return icon, scale
end

local function dieFlash(icon: Frame)
	local white = Instance.new("Frame")
	white.Size = UDim2.fromScale(1, 1)
	white.BackgroundColor3 = Color3.new(1, 1, 1)
	white.BackgroundTransparency = 0.05
	white.BorderSizePixel = 0
	white.ZIndex = 6
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.2, 0)
	c.Parent = white
	white.Parent = icon
	TweenService:Create(white, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	task.delay(0.32, function()
		white:Destroy()
	end)
end

-- Rola os dados na tela, um a um (faces já decididas pelo servidor). Retorna o produto.
local function rollDiceUi(dice: { any }, fast: boolean, myId: number): number
	for _, child in diceRow:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	banner.Visible = true
	diceRow.Visible = true
	setBanner(1, true)
	local icons: { { icon: Frame, scale: UIScale } } = {}
	for i, roll in dice do
		local icon, scale = newDie(tostring(roll.tier), i)
		table.insert(icons, { icon = icon, scale = scale })
		TweenService
			:Create(
				scale,
				TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
			:Play()
	end
	if not fast and not wait(0.25, myId) then
		return 1
	end
	local luck = 1
	for i, roll in dice do
		local entry = icons[i]
		local tier = Dice.get(tostring(roll.tier)) or Dice.List[1]
		local face = tonumber(roll.face) or 1
		if not fast then
			-- pula girando e trocando de face
			local rng = Random.new()
			local holder = entry.icon
			for step = 1, 7 do
				if runId ~= myId then
					return luck
				end
				DiceIcons.SetFace(holder, tier.Faces[rng:NextInteger(1, #tier.Faces)])
				holder.Rotation = (if step % 2 == 0 then -1 else 1) * (30 - step * 3)
				holder.Position = UDim2.fromScale(0.5, 0.5 - math.sin(step / 7 * math.pi) * 0.6)
				task.wait(0.035)
			end
			holder.Position = UDim2.fromScale(0.5, 0.5)
			holder.Rotation = 0
			SoundController:Play("Hit")
		end
		DiceIcons.SetFace(entry.icon, face)
		dieFlash(entry.icon)
		entry.scale.Scale = 1.35
		TweenService:Create(
			entry.scale,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
		popupText(entry.icon, "x" .. face, luckColor(face * 10))
		luck *= face
		setBanner(luck, true)
		if not fast then
			shake(0.08, 0.15)
			if not wait(0.18, myId) then
				return luck
			end
		end
	end
	return luck
end

local function showBigLuck(value: number, fast: boolean, myId: number)
	bigLuck.Text = "x" .. formatLuck(value)
	bigLuck.TextColor3 = luckColor(value)
	bigLuck.Visible = true
	bigLuck.Position = UDim2.fromScale(0.5, 0.42)
	bigScale.Scale = 0.3
	TweenService
		:Create(bigScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	if not wait(if fast then 0.25 else 0.6, myId) then
		return
	end
	-- sobe para a placa
	TweenService:Create(bigLuck, TweenInfo.new(0.25), { Position = UDim2.fromScale(0.5, 0.14) }):Play()
	TweenService:Create(bigScale, TweenInfo.new(0.25), { Scale = 0.3 }):Play()
	wait(0.25, myId)
	bigLuck.Visible = false
	diceRow.Visible = false
end

local function splash(position: Vector3, color: Color3, amount: number)
	local rng = Random.new()
	for _ = 1, amount do
		local drop = Instance.new("Part")
		drop.Anchored = true
		drop.CanCollide = false
		drop.CanQuery = false
		drop.CanTouch = false
		drop.Material = Enum.Material.SmoothPlastic
		drop.Color = color
		drop.Size = Vector3.one * rng:NextNumber(0.5, 1.2)
		drop.CFrame = CFrame.new(position)
		drop.Parent = Workspace
		local velocity = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(1.2, 2.2), rng:NextNumber(-1, 1))
			* 9
		local start = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			local t = os.clock() - start
			if t > 0.9 or not drop.Parent then
				connection:Disconnect()
				drop:Destroy()
				return
			end
			drop.CFrame = CFrame.new(position + velocity * t + Vector3.new(0, -24 * t * t, 0))
			drop.Transparency = t / 0.9
		end)
	end
end

-- Raios de luz girando atrás do ovo/animal (BillboardGui com faixas).
local function raysBillboard(adornee: BasePart, color: Color3): (BillboardGui, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(16, 16)
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Adornee = adornee
	gui.Parent = adornee
	local spinner = Instance.new("Frame")
	spinner.AnchorPoint = Vector2.new(0.5, 0.5)
	spinner.Position = UDim2.fromScale(0.5, 0.5)
	spinner.Size = UDim2.fromScale(1, 1)
	spinner.BackgroundTransparency = 1
	spinner.Parent = gui
	for i = 1, 10 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.07, 1)
		ray.Rotation = i * 18
		ray.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35)
		ray.BackgroundTransparency = 0.2
		ray.BorderSizePixel = 0
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		grad.Parent = ray
		ray.Parent = spinner
	end
	return gui, spinner
end

local function shellBurst(center: Vector3, colors: { Color3 }, size: number)
	local rng = Random.new()
	for i = 1, 16 do
		local shard = Instance.new("Part")
		shard.Anchored = true
		shard.CanCollide = false
		shard.CanQuery = false
		shard.CanTouch = false
		shard.Material = Enum.Material.SmoothPlastic
		shard.Color = colors[(i % #colors) + 1]
		shard.Size = Vector3.one * size * rng:NextNumber(0.18, 0.32)
		shard.CFrame = CFrame.new(center)
		shard.Parent = Workspace
		local direction =
			Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.2, 1.3), rng:NextNumber(-1, 1)).Unit
		local speed = rng:NextNumber(10, 20)
		local spin = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
		local start = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			local t = os.clock() - start
			if t > 1.1 or not shard.Parent then
				connection:Disconnect()
				shard:Destroy()
				return
			end
			local position = center + direction * speed * t + Vector3.new(0, -30 * t * t, 0)
			shard.CFrame = CFrame.new(position) * CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t)
			shard.Transparency = math.max(0, (t - 0.6) / 0.5)
		end)
	end
end

local function waitContinue(myId: number, timeout: number): boolean
	continueLabel.Visible = true
	local clicked = false
	local connection = UserInputService.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
			or input.KeyCode == Enum.KeyCode.Space
		then
			clicked = true
		end
	end)
	local finish = os.clock() + timeout
	while not clicked and os.clock() < finish and runId == myId do
		task.wait()
	end
	connection:Disconnect()
	continueLabel.Visible = false
	return runId == myId
end

local function finishCast(myId: number, onDone: () -> ())
	if runId ~= myId then
		return
	end
	TweenService:Create(fade, TweenInfo.new(0.2), { BackgroundTransparency = 0 }):Play()
	wait(0.22, myId)
	reveal.Visible = false
	banner.Visible = false
	zoneBadge.Visible = false
	diceRow.Visible = false
	bigLuck.Visible = false
	oddsLabel.Visible = false
	cleanupWorld()
	if fishTrack then
		fishTrack:Stop(0.15)
		fishTrack = nil
	end
	clearBait()
	setFishingGrip(false)
	restoreCamera()
	letterbox(false, 0.01)
	hideHud(false)
	controls(true)
	TweenService:Create(fade, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	busy = false
	onDone()
end

-- Toca a cinemática do lançamento com o resultado do servidor. auto = Pesca Automática (versão curta).
function CastCinematicController:Cast(result: any, auto: boolean, onDone: () -> ())
	runId += 1
	local myId = runId
	busy = true
	controls(false)
	local fast = auto or not animationsOn()
	local r = root()
	local zone = Zones.get(tostring(result.zoneId)) or Zones.List[1]
	local fruitId = DataController:Get("SelectedFruit") or Fruits.DefaultId
	local origin = if typeof(result.origin) == "Vector3"
		then result.origin
		else (if r then r.Position else Vector3.zero)
	local target = if typeof(result.target) == "Vector3"
		then result.target
		else origin + Vector3.new(0, 0, -50)
	local flat = Vector3.new(target.X - origin.X, 0, target.Z - origin.Z)
	local direction = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)

	task.spawn(function()
		letterbox(true)
		hideHud(true)
		scriptable()
		local cam = camera()

		-- 1) Arremesso: da pose pronta, impulso para trás e chicote para frente até soltar a linha
		local fish = fishTrack
		if not fish then
			local id = fishingAnimationId()
			fish = if id then loadTrack(id, Enum.AnimationPriority.Action4) else nil
			fishTrack = fish
			if fish then
				setFishingGrip(true)
				fish:Play(0)
				fish.TimePosition = READY_TIME
			end
		end
		if r then
			cam.CFrame =
				CFrame.lookAt((r.CFrame * CFrame.new(5, 2.5, 3)).Position, r.Position + Vector3.new(0, 1, -2))
		end
		local speed = if fast then CAST_SPEED * 2 else CAST_SPEED
		if fish then
			fish:AdjustSpeed(speed)
			while fish.IsPlaying and fish.TimePosition < RELEASE_TIME do
				if runId ~= myId then
					return
				end
				task.wait()
			end
			fish:AdjustSpeed(0.4) -- termina o follow-through devagar enquanto a câmera vai para a fruta
		elseif not wait((RELEASE_TIME - READY_TIME) / speed, myId) then
			return
		end
		clearBait()
		-- 2) Clarão + câmera lenta na fruta + dados
		-- A fruta começa no ar, logo à frente da ponta da doca (longe dos postes e do chão da doca)
		local start = Vector3.new(origin.X, Zones.WaterLevel + 6, Zones.DockTipZ) + direction * 4
		local fruit = Fruits.makePart(fruitId)
		fruit.Anchored = true
		fruit.CanCollide = false
		fruit.CanQuery = false
		fruit.CFrame = CFrame.new(start)
		fruit.Parent = Workspace
		track(fruit)
		local trailA = Instance.new("Attachment")
		trailA.Position = Vector3.new(0, 0.4, 0)
		trailA.Parent = fruit
		local trailB = Instance.new("Attachment")
		trailB.Position = Vector3.new(0, -0.4, 0)
		trailB.Parent = fruit
		local trail = Instance.new("Trail")
		trail.Attachment0 = trailA
		trail.Attachment1 = trailB
		trail.Lifetime = 0.45
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.Parent = fruit

		local side = direction:Cross(Vector3.yAxis).Unit
		local slowConnection: RBXScriptConnection? = nil
		if not fast then
			flash(0.95, 0.45)
			showActionLines(0.5)
			SoundController:Play("Throw")
			local slowStart = os.clock()
			slowConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock() - slowStart
				local position = start + direction * (t * 0.8) + Vector3.new(0, math.sin(t * 2) * 0.1, 0)
				fruit.CFrame = CFrame.new(position) * CFrame.Angles(t * 2, t * 3, 0)
				-- de lado, por cima da água, um pouco à frente da fruta
				cam.CFrame =
					CFrame.lookAt(position + side * 4.5 + direction * 1.2 + Vector3.new(0, 0.8, 0), position)
				cam.FieldOfView = 60
			end)
		end
		local diceLuck = rollDiceUi(result.dice or {}, fast, myId)
		if runId ~= myId then
			return
		end
		local meterLuck = tonumber(result.meterLuck) or 1
		local totalLuck = diceLuck * meterLuck
		if meterLuck > 1.001 then
			popupText(
				banner,
				Localization.T("Dice_Power", { formatLuck(meterLuck) }),
				Color3.fromHex("#B6F23A"),
				0.8
			)
			setBanner(totalLuck, true)
		end
		showBigLuck(totalLuck, fast, myId)
		if slowConnection then
			slowConnection:Disconnect()
		end
		if runId ~= myId then
			return
		end

		-- 3) Câmera seguindo a fruta pelo mar
		local flight = math.clamp((tonumber(result.flightTime) or 1.5) * (if fast then 0.5 else 1.3), 0.5, 4)
		local from = fruit.Position
		local arc = math.clamp((target - from).Magnitude * 0.12, 6, 60)
		zoneBadge.Visible = true
		cam.FieldOfView = 80
		local flyStart = os.clock()
		while os.clock() - flyStart < flight do
			if runId ~= myId then
				return
			end
			local t = (os.clock() - flyStart) / flight
			local position = from:Lerp(target, t) + Vector3.new(0, 4 * arc * t * (1 - t), 0)
			fruit.CFrame = CFrame.new(position) * CFrame.Angles(t * 12, t * 8, 0)
			cam.CFrame =
				CFrame.lookAt(position - direction * 11 + Vector3.new(0, 3.5, 0), position + direction * 18)
			local here = Zones.forDistance(Zones.seaDistance(position))
			zoneBadge.Text = Localization.T(here.NameKey)
			zoneBadge.TextColor3 = here.ThemeColor
			task.wait()
		end
		fruit.Transparency = 1
		splash(target, Color3.fromRGB(220, 245, 255), 22)
		SoundController:Play("Hit")
		zoneBadge.Visible = false
		banner.Visible = false

		-- Ovo Celestial: só o splash e o aviso
		if result.event or type(result.hatch) ~= "table" then
			cam.CFrame = CFrame.lookAt(target - direction * 16 + Vector3.new(0, 6, 0), target)
			if result.event then
				bigLuck.Text = Localization.T("Fish_EventHit")
				bigLuck.TextColor3 = Color3.fromHex("#FFD54F")
				bigLuck.Position = UDim2.fromScale(0.5, 0.42)
				bigScale.Scale = 0.6
				bigLuck.Visible = true
				wait(1.2, myId)
			end
			finishCast(myId, onDone)
			return
		end

		-- 4) Ovo sai da água e cresce quicando enquanto a chance sobe
		local hatch = result.hatch
		local def = Characters.get(tostring(hatch.characterId))
		local rarity = Rarities.get(tostring(hatch.rarity))
		local egg = EggFactory.create(zone.Id, zone.EggScale, false)
		for _, part in egg:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
			end
		end
		local eggSize = egg:GetExtentsSize()
		local eggHeight = eggSize.Y
		-- Câmera entre a doca e o ovo; se o ovo caiu colado na doca, a câmera vai para o lado do mar
		-- (senão o próprio boneco tampa a vista)
		local camDistance = math.max(8, eggHeight * 2.3)
		local toward = if Zones.seaDistance(target) < camDistance + 6 then -direction else direction
		local camPos = target - toward * camDistance + Vector3.new(0, eggHeight * 0.7, 0)
		local base = CFrame.lookAt(target, Vector3.new(camPos.X, target.Y, camPos.Z)) -- ovo virado para a câmera
		egg:PivotTo(base * CFrame.new(0, -eggHeight, 0))
		egg.Parent = Workspace
		track(egg)
		local anchor = Instance.new("Part")
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one
		anchor.CFrame = CFrame.new(target + Vector3.new(0, eggHeight * 0.55, 0))
		anchor.Parent = Workspace
		track(anchor)
		cam.FieldOfView = 70
		cam.CFrame = CFrame.lookAt(camPos, anchor.Position + Vector3.new(0, eggHeight * 0.1, 0))
		-- sobe da água
		local riseStart = os.clock()
		local riseTime = if fast then 0.15 else 0.35
		while os.clock() - riseStart < riseTime do
			local t = (os.clock() - riseStart) / riseTime
			egg:PivotTo(base * CFrame.new(0, -eggHeight * (1 - t), 0))
			task.wait()
		end
		egg:PivotTo(base)

		local raysGui, spinner = raysBillboard(anchor, if rarity then rarity.Color else Color3.new(1, 1, 1))
		raysGui.Size = UDim2.fromScale(eggHeight * 2.5, eggHeight * 2.5)
		local spinConnection = RunService.RenderStepped:Connect(function(dt)
			spinner.Rotation += dt * 40
		end)
		oddsLabel.Visible = true

		local ladder = Formulas.baseOdds(zone.Id)
		local targetOrder = if rarity then rarity.Order else 1
		local steps = {}
		for _, step in ladder do
			if Rarities.order(step.rarityId) <= targetOrder then
				table.insert(steps, step)
			end
		end
		local bounceScale = 1
		for i, step in steps do
			if runId ~= myId then
				spinConnection:Disconnect()
				return
			end
			local stepRarity = Rarities.get(step.rarityId)
			oddsLabel.Text = Localization.T("Hatch_Odds", { Format.short(step.odds) })
			oddsLabel.TextColor3 = stepRarity.Color
			oddsScale.Scale = 1.4
			TweenService:Create(
				oddsScale,
				TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			):Play()
			if i > 1 then
				popupText(oddsLabel, Localization.T(stepRarity.NameKey) .. "!", stepRarity.Color, 0.9)
			end
			-- infla e quica (esmaga e estica)
			bounceScale = 1 + i * 0.12
			local hop = if fast then 0.12 else 0.6
			local hopStart = os.clock()
			while os.clock() - hopStart < hop do
				local t = (os.clock() - hopStart) / hop
				local squash = 1 + math.sin(t * math.pi * 2) * 0.12
				egg:ScaleTo(bounceScale * squash)
				local lift = math.sin(t * math.pi) * eggHeight * 0.35
				egg:PivotTo(
					base * CFrame.new(0, lift, 0) * CFrame.Angles(0, 0, math.sin(t * math.pi * 4) * 0.12)
				)
				task.wait()
			end
			egg:ScaleTo(bounceScale)
			egg:PivotTo(base)
			raysGui.Size = UDim2.fromScale(eggHeight * (2.5 + i * 0.4), eggHeight * (2.5 + i * 0.4))
			SoundController:Play("Hit")
		end
		-- Suspense: o ovo treme cada vez mais forte antes de rachar
		if not fast then
			for wobble = 1, 2 do
				local wobbleStart = os.clock()
				while os.clock() - wobbleStart < 0.4 do
					if runId ~= myId then
						spinConnection:Disconnect()
						return
					end
					local t = (os.clock() - wobbleStart) / 0.4
					local angle = math.sin(t * math.pi * 6) * 0.1 * wobble
					egg:ScaleTo(bounceScale * (1 + math.sin(t * math.pi) * 0.08 * wobble))
					egg:PivotTo(base * CFrame.Angles(0, 0, angle))
					task.wait()
				end
			end
			egg:ScaleTo(bounceScale)
			egg:PivotTo(base)
		end
		if not wait(if fast then 0.1 else 0.15, myId) then
			spinConnection:Disconnect()
			return
		end

		-- 5) Racha: flash, cascas voando e o animal aparece
		flash(1, 0.5)
		SoundController:Play(if rarity and rarity.Order >= 5 then "Legendary" else "Hatch")
		local center = anchor.Position
		local zoneColors = { zone.EggColor, zone.EggAccent, zone.EggColor:Lerp(Color3.new(1, 1, 1), 0.3) }
		egg:Destroy()
		oddsLabel.Visible = false
		shellBurst(center, zoneColors, eggHeight * bounceScale)
		local pet =
			CharacterFactory.create(tostring(hatch.characterId), { showName = false, noEffects = false })
		for _, part in pet:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
			end
		end
		local petSize = pet:GetExtentsSize()
		local scale = math.clamp(eggHeight * 1.1 / math.max(petSize.Y, 0.5), 1, 6)
		pet:ScaleTo(scale)
		local petHeight = pet:GetExtentsSize().Y
		local petBase = CFrame.lookAt(target, camPos * Vector3.new(1, 0, 1) + Vector3.new(0, target.Y, 0))
		pet:PivotTo(petBase * CFrame.new(0, petHeight * 0.5, 0))
		pet.Parent = Workspace
		track(pet)
		-- pulinho comemorativo
		task.spawn(function()
			for _ = 1, 2 do
				local hopStart = os.clock()
				while os.clock() - hopStart < 0.35 and pet.Parent do
					local t = (os.clock() - hopStart) / 0.35
					pet:PivotTo(
						petBase * CFrame.new(0, petHeight * 0.5 + math.sin(t * math.pi) * petHeight * 0.4, 0)
					)
					task.wait()
				end
			end
		end)

		-- Painel da revelação
		revealName.Text = if def then def.Name else tostring(hatch.characterId)
		revealName.TextColor3 = if rarity then rarity.Color else Color3.new(1, 1, 1)
		revealRarity.Text = if rarity then Localization.T(rarity.NameKey) else ""
		revealRarity.TextColor3 = if rarity then rarity.Color else Color3.new(1, 1, 1)
		local maxZone = Formulas.maxZoneOrder(DataController:Get("UnlockedZones"))
		local income = Formulas.characterIncome(tostring(hatch.characterId), maxZone)
		revealIncome.Text = Localization.T("Hatch_Income", { Format.short(income) })
		local extras = {}
		if hatch.isNew then
			table.insert(extras, Localization.T("Hatch_New"))
		end
		if hatch.autoSold then
			table.insert(
				extras,
				Localization.T("Hatch_AutoSold", { Format.short(tonumber(hatch.soldFor) or 0) })
			)
		end
		revealExtra.Text = table.concat(extras, "   ")
		revealExtra.Visible = #extras > 0
		reveal.Visible = true
		reveal.Position = UDim2.fromScale(0.5, 0.05)
		TweenService:Create(reveal, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0.5, 0.13),
		}):Play()
		if rarity and rarity.Order >= 5 then
			shake(0.35, 0.6)
		end

		waitContinue(myId, if auto then 1.6 else 12)
		spinConnection:Disconnect()
		finishCast(myId, onDone)
	end)
end

-- Cancela tudo (morreu, saiu da doca, guardou a vara) e devolve câmera, controles e HUD.
function CastCinematicController:Cancel()
	runId += 1
	busy = false
	if fishTrack then
		fishTrack:Stop(0.1)
		fishTrack = nil
	end
	clearBait()
	setFishingGrip(false)
	cleanupWorld()
	reveal.Visible = false
	banner.Visible = false
	zoneBadge.Visible = false
	diceRow.Visible = false
	bigLuck.Visible = false
	oddsLabel.Visible = false
	continueLabel.Visible = false
	actionLines.Visible = false
	letterbox(false, 0.01)
	hideHud(false)
	restoreCamera()
	controls(true)
end

---------------------------------------------------------------------
-- UI
---------------------------------------------------------------------

local function label(parent: Instance, size: UDim2, position: UDim2, strokeColor: Color3?): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Size = size
	text.Position = position
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.Color = strokeColor or Color3.fromHex("#1A1230")
	s.Parent = text
	text.Parent = parent
	return text
end

function CastCinematicController:Init()
	screen = Instance.new("ScreenGui")
	screen.Name = "CastCinematicGui"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 20
	screen.Parent = player:WaitForChild("PlayerGui")

	topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.BackgroundColor3 = Color3.new(0, 0, 0)
	topBar.BorderSizePixel = 0
	topBar.Size = UDim2.fromScale(1, 0)
	topBar.ZIndex = 10
	topBar.Parent = screen
	bottomBar = topBar:Clone()
	bottomBar.Name = "BottomBar"
	bottomBar.AnchorPoint = Vector2.new(0, 1)
	bottomBar.Position = UDim2.fromScale(0, 1)
	bottomBar.Parent = screen

	-- Linhas de ação saindo do centro (estilo quadrinho)
	actionLines = Instance.new("Frame")
	actionLines.AnchorPoint = Vector2.new(0.5, 0.5)
	actionLines.Position = UDim2.fromScale(0.5, 0.5)
	actionLines.Size = UDim2.fromScale(1.6, 1.6)
	actionLines.SizeConstraint = Enum.SizeConstraint.RelativeXX
	actionLines.BackgroundTransparency = 1
	actionLines.Visible = false
	actionLines.ZIndex = 4
	actionLines.Parent = screen
	local rng = Random.new(5)
	for i = 1, 24 do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.fromScale(0.5, 0.5)
		line.Size = UDim2.new(1, 0, 0, rng:NextInteger(3, 9))
		line.Rotation = i * 15 + rng:NextNumber(-4, 4)
		line.BackgroundColor3 = Color3.new(1, 1, 1)
		line.BorderSizePixel = 0
		line.ZIndex = 4
		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.35, 1),
			NumberSequenceKeypoint.new(0.65, 1),
			NumberSequenceKeypoint.new(1, 0),
		})
		grad.Parent = line
		line.Parent = actionLines
	end

	banner = label(screen, UDim2.fromScale(0.5, 0.075), UDim2.fromScale(0.5, 0.13))
	banner.Visible = false
	banner.ZIndex = 6
	bannerScale = Instance.new("UIScale")
	bannerScale.Parent = banner

	zoneBadge = label(screen, UDim2.fromScale(0.4, 0.045), UDim2.fromScale(0.5, 0.21))
	zoneBadge.Visible = false
	zoneBadge.ZIndex = 6

	diceRow = Instance.new("Frame")
	diceRow.Name = "Dice"
	diceRow.AnchorPoint = Vector2.new(0.5, 0)
	diceRow.Position = UDim2.fromScale(0.5, 0.6)
	diceRow.Size = UDim2.fromScale(0.9, 0.11)
	diceRow.BackgroundTransparency = 1
	diceRow.Visible = false
	diceRow.ZIndex = 6
	diceRow.Parent = screen
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.01, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = diceRow

	bigLuck = label(screen, UDim2.fromScale(0.5, 0.16), UDim2.fromScale(0.5, 0.42))
	bigLuck.AnchorPoint = Vector2.new(0.5, 0.5)
	bigLuck.Visible = false
	bigLuck.ZIndex = 7
	bigScale = Instance.new("UIScale")
	bigScale.Parent = bigLuck

	-- Chance do ovo ("[1 em 12]") no topo, acima do ovo
	oddsLabel =
		label(screen, UDim2.fromScale(0.42, 0.1), UDim2.fromScale(0.5, 0.15), Color3.fromHex("#1A2B6B"))
	oddsLabel.Visible = false
	oddsLabel.ZIndex = 7
	oddsScale = Instance.new("UIScale")
	oddsScale.Parent = oddsLabel

	reveal = Instance.new("Frame")
	reveal.Name = "Reveal"
	reveal.AnchorPoint = Vector2.new(0.5, 0)
	reveal.Position = UDim2.fromScale(0.5, 0.13)
	reveal.Size = UDim2.fromScale(1, 0.3)
	reveal.BackgroundTransparency = 1
	reveal.Visible = false
	reveal.ZIndex = 6
	reveal.Parent = screen
	revealName = label(reveal, UDim2.fromScale(0.6, 0.32), UDim2.fromScale(0.5, 0))
	revealRarity = label(reveal, UDim2.fromScale(0.4, 0.18), UDim2.fromScale(0.5, 0.31))
	revealExtra = label(reveal, UDim2.fromScale(0.6, 0.16), UDim2.fromScale(0.5, 0.5))
	revealExtra.TextColor3 = Color3.fromHex("#FFE066")
	revealIncome = label(screen, UDim2.fromScale(0.4, 0.09), UDim2.fromScale(0.5, 0.7))
	revealIncome.TextColor3 = Color3.fromHex("#7CFF6B")
	revealIncome.Parent = reveal
	revealIncome.Position = UDim2.fromScale(0.5, 1.75)
	revealIncome.Size = UDim2.fromScale(0.4, 0.3)

	continueLabel = label(screen, UDim2.fromScale(0.4, 0.035), UDim2.fromScale(0.5, 0.92))
	continueLabel.Text = Localization.T("Hatch_Continue")
	continueLabel.Visible = false
	continueLabel.ZIndex = 12

	flashFrame = Instance.new("Frame")
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = Color3.new(1, 1, 1)
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.ZIndex = 9
	flashFrame.Parent = screen

	fade = Instance.new("Frame")
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.ZIndex = 15
	fade.Parent = screen

	DataController.LanguageChanged:Connect(function()
		continueLabel.Text = Localization.T("Hatch_Continue")
	end)
	player.CharacterAdded:Connect(function()
		CastCinematicController:Cancel()
	end)
end

return CastCinematicController
