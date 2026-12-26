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

local GuiService = game:GetService("GuiService")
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
local EggFactory = require(Shared.Factories.EggFactory)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Remotes = require(Shared.Remotes)
local Zones = require(Shared.Zones)

local DataController = require(script.Parent.DataController)
local SoundController = require(script.Parent.SoundController)
local AnimeCastVFX = require(script.Parent.Parent.Visual.AnimeCastVFX)
local BaitFlightAndDiceVFX = require(script.Parent.Parent.Visual.BaitFlightAndDiceVFX)
local FoxCatch = require(script.Parent.Parent.Visual.FoxCatch)
local LeviathanCatch = require(script.Parent.Parent.Visual.LeviathanCatch)
local HatchRevealVFX = require(script.Parent.Parent.Visual.HatchRevealVFX)
local PetAuraVFX = require(script.Parent.Parent.Visual.PetAuraVFX)

local CastCinematicController = {}

local player = Players.LocalPlayer

-- Animação "ArremessoPesca": a entrada vai até a pose pronta (isca no anzol); o lançamento continua dela
-- até soltar a linha (marcador SoltarLinha).
-- Velocidade original da animação (1 = como o frontend fez); o modo rápido dobra no lançamento
local ENTRY_SPEED = 1
local CAST_SPEED = 1
local READY_TIME = ArremessoPesca.ReadyTime
local BAIT_TIME = ArremessoPesca.Markers.IscaNoAnzol
local PICK_BAIT_TIME = ArremessoPesca.Markers.PegarIsca
local RELEASE_TIME = ArremessoPesca.Markers.SoltarLinha
-- Na animação de pesca a mão gira diferente do andar: a vara precisa de outra pegada para apontar para cima
local FISH_GRIP = CFrame.new(0, -0.3, 0) * CFrame.Angles(math.rad(-40), 0, 0)
-- Ao pegar a vara a mão ainda está baixa (pegada normal); a troca para a pegada de pesca acontece
-- aos poucos enquanto ele coloca a isca, entre estes dois pontos da animação
local GRIP_BLEND_START = 1.12
local GRIP_BLEND_END = ArremessoPesca.Markers.IscaNoAnzol
-- Efeitos 3D (AnimeCastVFX) disparados nos marcadores da animação
local ENTRY_MARKERS = { "PegarVara", "PegarIsca", "IscaNoAnzol" }
local CAST_MARKERS = { "CargaEnergia", "SoltarLinha" }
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
local handBait: BasePart? = nil -- fruta na mão esquerda entre PegarIsca e IscaNoAnzol
local studioAnimationId: string? = nil
local savedGrip: CFrame? = nil
local busy = false
local runId = 0
local hiddenGuis: { ScreenGui } = {}
local worldStuff: { Instance } = {}
local vfx: AnimeCastVFX.Handle? = nil
local flightVfx: BaitFlightAndDiceVFX.Handle? = nil
local hatchVfx: HatchRevealVFX.Handle? = nil
local petAura: PetAuraVFX.AuraHandle? = nil

local function stopPetAura()
	if petAura then
		petAura.Destroy()
		petAura = nil
	end
end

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

-- Portais das áreas (arcos com placa no canal): somem só na tela do jogador enquanto a câmera segue a
-- isca pelo mar (atrapalhavam a vista) e voltam quando a câmera retorna para a doca.
local gateParts: { BasePart } = {}
local gateGuis: { SurfaceGui } = {}
local gateFade: NumberValue? = nil

local function collectGates()
	table.clear(gateParts)
	table.clear(gateGuis)
	local map = Workspace:FindFirstChild("Map")
	local sea = map and map:FindFirstChild("Sea")
	if not sea then
		return
	end
	for _, item in sea:GetChildren() do
		if item.Name == "ZoneGate" or string.sub(item.Name, 1, 5) == "Gate_" then
			for _, d in item:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(gateParts, d)
				elseif d:IsA("SurfaceGui") then
					table.insert(gateGuis, d)
				end
			end
		end
	end
end

local function setGatesHidden(hidden: boolean)
	if #gateParts == 0 then
		collectGates()
	end
	if not gateFade then
		local value = Instance.new("NumberValue")
		value.Changed:Connect(function(alpha: number)
			for _, part in gateParts do
				part.LocalTransparencyModifier = alpha
			end
			for _, gui in gateGuis do
				gui.Enabled = alpha < 0.5
			end
		end)
		gateFade = value
	end
	TweenService:Create(gateFade :: NumberValue, TweenInfo.new(0.25), { Value = if hidden then 1 else 0 })
		:Play()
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
local function tweenCamera(target: CFrame, seconds: number, style: Enum.EasingStyle?, fov: number?)
	local goal: { [string]: any } = { CFrame = target }
	if fov then
		goal.FieldOfView = fov
	end
	TweenService
		:Create(
			camera(),
			TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			goal
		)
		:Play()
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
local function stopVfx()
	if vfx then
		vfx:Destroy()
		vfx = nil
	end
end

local function stopFlightVfx()
	if flightVfx then
		flightVfx:Destroy()
		flightVfx = nil
	end
end

local function stopHatchVfx()
	stopPetAura()
	if hatchVfx then
		hatchVfx:Destroy()
		hatchVfx = nil
	end
end

local function startVfx(): AnimeCastVFX.Handle?
	stopVfx()
	local char = character()
	if not char then
		return nil
	end
	vfx = AnimeCastVFX.Create({ Character = char, RodTip = rodTipAttachment() })
	return vfx
end

-- Dispara no efeito os marcadores (da lista) por que a animação já passou; fired guarda os já disparados.
-- Som tocado quando a animação passa por cada marcador.
local MARKER_SOUNDS: { [string]: string } = {
	IscaNoAnzol = "BaitHook",
	CargaEnergia = "ChargeLoop",
}

local function triggerMarkers(timePosition: number, names: { string }, fired: { [string]: boolean })
	for _, name in names do
		local at = (ArremessoPesca.Markers :: { [string]: number })[name]
		if not fired[name] and at and timePosition >= at then
			fired[name] = true
			if vfx then
				vfx:Trigger(name)
			end
			local sound = MARKER_SOUNDS[name]
			if sound then
				SoundController:Play(sound)
			end
		end
	end
end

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

-- Isca pendurada: pêndulo da fruta na linha e trecho fixo de linha da vara escondido enquanto isso
local baitSwing: RBXScriptConnection? = nil
local hiddenLineDrops: { BasePart } = {}

local function clearBait()
	if baitSwing then
		baitSwing:Disconnect()
		baitSwing = nil
	end
	for _, part in hiddenLineDrops do
		part.LocalTransparencyModifier = 0
	end
	table.clear(hiddenLineDrops)
	if hookedBait then
		hookedBait:Destroy() -- o Beam e o Attachment da linha vão junto
		hookedBait = nil
	end
	if handBait then
		handBait:Destroy()
		handBait = nil
	end
end

-- Fruta na mão esquerda: aparece no marcador PegarIsca e vai para o anzol no IscaNoAnzol.
local function holdBaitInHand()
	local char = player.Character
	local hand = char and char:FindFirstChild("LeftHand")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local bait = Fruits.makePart(DataController:Get("SelectedFruit") or Fruits.DefaultId)
	bait.Name = "HandBait"
	bait.Anchored = false
	bait.Massless = true
	bait.CFrame = hand.CFrame * CFrame.new(0, -0.45, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = bait
	weld.Parent = bait
	bait.Parent = Workspace
	handBait = bait
end

-- Fruta pendurada na linha da vara (aparece no marcador IscaNoAnzol e some ao soltar a linha).
-- A fruta é um pêndulo amortecido preso na ponta da vara (gravidade para baixo no mundo): balança com o
-- movimento da vara e fica pendurada reta quando o boneco espera na pose pronta.
local LINE_LENGTH = 2.4
local SWING_GRAVITY = Vector3.new(0, -60, 0)
local SWING_DAMPING = 0.985

local function hangBait()
	clearBait()
	local tip = rodTipAttachment()
	if not tip then
		return
	end
	local bait = Fruits.makePart(DataController:Get("SelectedFruit") or Fruits.DefaultId)
	bait.Name = "HookedBait"
	bait.Anchored = true
	bait.CanCollide = false
	bait.CanQuery = false
	bait.CanTouch = false
	bait.CFrame = CFrame.new(tip.WorldPosition + Vector3.new(0, -LINE_LENGTH, 0))
	local top = Instance.new("Attachment")
	top.Name = "LineTop"
	top.Position = Vector3.new(0, bait.Size.Y * 0.5, 0)
	top.Parent = bait
	local line = Instance.new("Beam")
	line.Name = "BaitLine"
	line.Attachment0 = tip
	line.Attachment1 = top
	line.Width0 = 0.06
	line.Width1 = 0.06
	line.Color = ColorSequence.new(Color3.fromHex("#F5F5F5"))
	line.FaceCamera = true
	line.LightEmission = 0.4
	line.Segments = 8
	line.Parent = bait
	bait.Parent = Workspace
	hookedBait = bait

	-- o trecho fixo de linha do modelo da vara duplicaria a linha nova
	local tool = rodTool()
	if tool then
		for _, d in tool:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "LineDrop" then
				d.LocalTransparencyModifier = 1
				table.insert(hiddenLineDrops, d)
			end
		end
	end

	-- pêndulo (Verlet) com a linha de comprimento fixo
	local pos = bait.Position
	local prev = pos
	baitSwing = RunService.RenderStepped:Connect(function(dt: number)
		if not bait.Parent or not tip.Parent then
			return
		end
		local step = math.min(dt, 1 / 30)
		local anchor = tip.WorldPosition
		local nextPos = pos + (pos - prev) * SWING_DAMPING + SWING_GRAVITY * step * step
		local offset = nextPos - anchor
		if offset.Magnitude > 0.001 then
			nextPos = anchor + offset.Unit * LINE_LENGTH
		end
		prev, pos = pos, nextPos
		-- o topo da fruta aponta para a ponta da vara
		local up = (anchor - pos).Unit
		local forward = Vector3.new(0, 0, -1)
		if math.abs(up:Dot(forward)) > 0.95 then
			forward = Vector3.new(1, 0, 0)
		end
		local right = forward:Cross(up).Unit
		bait.CFrame = CFrame.fromMatrix(pos, right, up)
	end)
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
		stopVfx()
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
		startVfx()
		local fired: { [string]: boolean } = {}
		local baited = false
		local picked = false
		while fish.IsPlaying and fish.TimePosition < READY_TIME do
			if runId ~= myId then
				return
			end
			triggerMarkers(fish.TimePosition, ENTRY_MARKERS, fired)
			local blend = (fish.TimePosition - GRIP_BLEND_START) / (GRIP_BLEND_END - GRIP_BLEND_START)
			setFishingGrip(true, blend)
			if not picked and fish.TimePosition >= PICK_BAIT_TIME then
				picked = true
				holdBaitInHand()
			end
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
		triggerMarkers(READY_TIME, ENTRY_MARKERS, fired)
		if vfx then
			vfx:Trigger("ReadyTime")
		end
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

local function showBigLuck(value: number, fast: boolean, myId: number)
	bigLuck.Text = "x" .. formatLuck(value)
	bigLuck.TextColor3 = luckColor(value)
	bigLuck.Visible = true
	bigLuck.Position = UDim2.fromScale(0.5, 0.42)
	bigScale.Scale = 0.3
	TweenService
		:Create(bigScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	if not wait(if fast then 0.2 else 0.45, myId) then
		return
	end
	-- sobe para a placa enquanto o voo já começa (sem pausa entre os dados e o disparo)
	TweenService:Create(bigLuck, TweenInfo.new(0.25), { Position = UDim2.fromScale(0.5, 0.14) }):Play()
	TweenService:Create(bigScale, TweenInfo.new(0.25), { Scale = 0.3 }):Play()
	task.delay(0.25, function()
		if runId == myId then
			bigLuck.Visible = false
		end
	end)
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
	stopVfx()
	stopFlightVfx()
	stopHatchVfx()
	if fishTrack then
		fishTrack:Stop(0.15)
		fishTrack = nil
	end
	clearBait()
	setFishingGrip(false)
	restoreCamera()
	setGatesHidden(false) -- câmera de volta na doca: portais voltam
	letterbox(false, 0.01)
	hideHud(false)
	controls(true)
	TweenService:Create(fade, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	busy = false
	onDone()
end

-- Capturas com cinemática própria
local CAPTURES: { [string]: (LeviathanCatch.Params) -> boolean } = {
	divine_leviathan = LeviathanCatch.Play,
	divine_fox = FoxCatch.Play,
}
-- Estes pegam a isca no ar: a cinemática começa no alto do voo, antes de a fruta cair na água.
local CATCH_IN_AIR: { [string]: boolean } = {
	divine_fox = true,
}
local AIR_CATCH_AT = 0.55 -- fração do voo

-- Toca a captura de um Secreto/Divino em volta de target e espera terminar. O pet já foi entregue pelo
-- servidor. A câmera e as barras de cinema já devem estar ligadas.
local function playCapture(def: Characters.CharacterDef, target: Vector3, myId: number)
	local maxZone = Formulas.maxZoneOrder(DataController:Get("UnlockedZones"))
	SoundController:HoldMusic(true) -- só os sons da cena
	CAPTURES[def.Id]({
		-- longe das margens: o corpo dele ocupa quase o canal todo
		Target = Vector3.new(math.clamp(target.X, -14, 14), target.Y, target.Z),
		Toward = Vector3.new(0, 0, 1),
		Camera = camera(),
		Character = character(),
		RodPose = function(clone: Model)
			local id = fishingAnimationId()
			local humanoid = clone:FindFirstChildOfClass("Humanoid")
			local cloneAnimator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if not id or not cloneAnimator then
				return
			end
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			local pose = cloneAnimator:LoadAnimation(animation)
			pose.Priority = Enum.AnimationPriority.Action4
			pose:Play(0)
			pose.TimePosition = READY_TIME
			pose:AdjustSpeed(0)
		end,
		FruitId = DataController:Get("SelectedFruit") or Fruits.DefaultId,
		Details = Localization.T("Hatch_Income", { Format.short(Formulas.characterIncome(def.Id, maxZone)) }),
		Reduced = not animationsOn() or GuiService.ReducedMotionEnabled,
		Sound = function(name: string, volume: number?)
			SoundController:Play(name, volume)
		end,
		LoopSound = function(name: string, volume: number?)
			SoundController:StartLoop(name, volume)
		end,
		FadeSound = function(name: string, seconds: number)
			SoundController:FadeOut(name, seconds)
		end,
		IsCancelled = function()
			return runId ~= myId
		end,
	})
	SoundController:HoldMusic(false)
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
			-- desliza da vista do medidor para o lado do boneco (sem corte seco)
			tweenCamera(
				CFrame.lookAt((r.CFrame * CFrame.new(5, 2.5, 3)).Position, r.Position + Vector3.new(0, 1, -2)),
				if fast then 0.15 else 0.4
			)
		end
		if fast then
			stopVfx()
		elseif not vfx then
			startVfx()
		end
		local speed = if fast then CAST_SPEED * 2 else CAST_SPEED
		if fish then
			fish:AdjustSpeed(speed)
			local fired: { [string]: boolean } = {}
			while fish.IsPlaying and fish.TimePosition < RELEASE_TIME do
				if runId ~= myId then
					return
				end
				triggerMarkers(fish.TimePosition, CAST_MARKERS, fired)
				task.wait()
			end
			triggerMarkers(RELEASE_TIME, CAST_MARKERS, fired)
			fish:AdjustSpeed(0.4) -- termina o follow-through devagar enquanto a câmera vai para a fruta
		else
			if vfx then
				vfx:Trigger("CargaEnergia")
			end
			SoundController:Play("ChargeLoop")
			if not wait((RELEASE_TIME - READY_TIME) / speed, myId) then
				return
			end
			if vfx then
				vfx:Trigger("SoltarLinha")
			end
		end
		clearBait()
		-- 2) Clarão + câmera lenta na fruta + dados
		setGatesHidden(true) -- portais somem enquanto a câmera acompanha a isca pelo mar
		-- A fruta começa no ar, logo à frente da ponta da doca (longe dos postes e do chão da doca)
		local start = Vector3.new(origin.X, Zones.WaterLevel + 6, Zones.DockTipZ) + direction * 4
		local fruit = Fruits.makePart(fruitId)
		fruit.Anchored = true
		fruit.CanCollide = false
		fruit.CanQuery = false
		fruit.CFrame = CFrame.new(start)
		fruit.Parent = Workspace
		track(fruit)
		if not fast then
			flash(0.95, 0.45)
			showActionLines(0.5)
			shake(0.28, 0.3)
			SoundController:Play("Throw")
		end
		-- Dados 3D orbitando a fruta em câmera lenta (rastro, vórtice e câmera ficam no BaitFlightAndDiceVFX)
		stopFlightVfx()
		local flightFx = BaitFlightAndDiceVFX.Create({
			Fruit = fruit,
			Start = start,
			Direction = direction,
			Camera = cam,
		})
		flightVfx = flightFx
		local function cancelled(): boolean
			return runId ~= myId
		end
		banner.Visible = true
		diceRow.Visible = false
		setBanner(1, true)
		if not fast then
			SoundController:Play("DiceRoll")
		end
		local diceLuck = flightFx:PlayDiceSequence(result.dice or {}, fast, {
			OnDieLocked = function(_index: number, _roll: any, runningLuck: number)
				SoundController:Play("Hit")
				setBanner(runningLuck, true)
				shake(0.08, 0.14)
			end,
			OnConverge = function()
				SoundController:Play("DiceConverge")
			end,
			IsCancelled = cancelled,
		})
		if runId ~= myId then
			return
		end
		local meterLuck = tonumber(result.meterLuck) or 1
		local rodLuck = tonumber(result.rodLuck) or 1
		local totalLuck = diceLuck * meterLuck * rodLuck
		if meterLuck > 1.001 then
			popupText(
				banner,
				Localization.T("Dice_Power", { formatLuck(meterLuck) }),
				Color3.fromHex("#B6F23A"),
				0.8
			)
			setBanner(diceLuck * meterLuck, true)
		end
		if rodLuck > 1.001 then
			if meterLuck > 1.001 then
				task.wait(if fast then 0.15 else 0.45)
			end
			popupText(
				banner,
				Localization.T("Dice_Rod", { formatLuck(rodLuck) }),
				Color3.fromHex("#4FC3F7"),
				0.8
			)
			setBanner(totalLuck, true)
		end
		showBigLuck(totalLuck, fast, myId)
		if runId ~= myId then
			return
		end

		-- 3) Voo estilo cometa pelo mar até o splash (câmera seguindo a fruta)
		local flight = math.clamp((tonumber(result.flightTime) or 1.5) * (if fast then 0.5 else 1.3), 0.5, 4)
		local special = if type(result.hatch) == "table"
			then Characters.get(tostring(result.hatch.characterId))
			else nil
		local airCatch = special ~= nil and CATCH_IN_AIR[special.Id] == true
		local caught = false
		zoneBadge.Visible = true
		flightFx:PlayFlight(target, flight, fast, {
			OnLaunch = function()
				if not fast then
					flash(0.75, 0.35)
					showActionLines(0.45)
					shake(0.28, 0.3)
					SoundController:Play("Throw")
				end
			end,
			OnProgress = function(alpha: number, _position: Vector3, here: any)
				caught = airCatch and alpha >= AIR_CATCH_AT
				zoneBadge.Text = Localization.T(here.NameKey)
				zoneBadge.TextColor3 = here.ThemeColor
			end,
			OnSplash = function(position: Vector3)
				Fruits.setTransparency(fruit, 1)
				splash(position, Color3.fromRGB(220, 245, 255), 22)
				SoundController:Play("WaterSplash")
				zoneBadge.Visible = false
				banner.Visible = false
			end,
			IsCancelled = function()
				return caught or cancelled()
			end,
		})
		if runId ~= myId then
			return
		end
		stopFlightVfx()

		-- Sem ovo no resultado: só o splash
		if type(result.hatch) ~= "table" then
			tweenCamera(CFrame.lookAt(target - direction * 16 + Vector3.new(0, 6, 0), target), 0.5)
			finishCast(myId, onDone)
			return
		end

		-- 4) Ovo sai da água e cresce quicando enquanto a chance sobe
		local hatch = result.hatch
		local def = Characters.get(tostring(hatch.characterId))
		if def and CAPTURES[def.Id] then
			-- Divino: não tem ovo, ele mesmo vem buscar a fruta
			cleanupWorld()
			zoneBadge.Visible = false
			banner.Visible = false
			if caught then
				flash(0.9, 0.35) -- esconde o corte do dia para a noite
			end
			playCapture(def, target, myId)
			finishCast(myId, onDone)
			return
		end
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
		-- desliza do fim do voo até o ovo enquanto ele sobe da água
		local eggFocus = target + Vector3.new(0, eggHeight * 0.65, 0)
		tweenCamera(CFrame.lookAt(camPos, eggFocus), if fast then 0.15 else 0.45, Enum.EasingStyle.Sine, 70)
		stopHatchVfx()
		local hatchFx = HatchRevealVFX.Create({
			Target = target,
			Camera = cam,
			FacePosition = camPos,
		})
		hatchVfx = hatchFx
		oddsLabel.Text = ""
		oddsLabel.Visible = true

		local ladder = Formulas.baseOdds(zone.Id)
		local targetOrder = if rarity then rarity.Order else 1
		local steps = {}
		for _, step in ladder do
			if Rarities.order(step.rarityId) <= targetOrder then
				table.insert(steps, step)
			end
		end
		local zoneColors = { zone.EggColor, zone.EggAccent, zone.EggColor:Lerp(Color3.new(1, 1, 1), 0.3) }
		hatchFx:PlayEggHatch(egg, steps, tostring(hatch.rarity), zoneColors, fast, {
			OnStepStart = function(i: number, step: any, stepRarity: any)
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
			end,
			OnStepImpact = function()
				SoundController:Play("Hit")
				if not fast then
					shake(0.08, 0.14)
				end
			end,
			OnSuspenseStart = function()
				SoundController:Play("EggSuspense")
			end,
			OnCrack = function()
				flash(1, 0.5)
				SoundController:Play(if rarity and rarity.Order >= 5 then "Legendary" else "Hatch")
			end,
			IsCancelled = cancelled,
		})
		if runId ~= myId then
			return
		end

		-- 5) O animal aparece no palco luminoso (cascas, estrela e anéis já saíram no OnCrack)
		egg:Destroy()
		oddsLabel.Visible = false
		local pet =
			CharacterFactory.create(tostring(hatch.characterId), { showName = false, noEffects = false })
		for _, part in pet:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
			end
		end
		-- pivô no centro do pet: a revelação e a aura apoiam os pés no palco
		local petSize = CharacterFactory.centerPivot(pet)
		local scale = math.clamp(eggHeight * 1.1 / math.max(petSize.Y, 0.5), 1, 6)
		pet:ScaleTo(scale)
		local petHeight = pet:GetExtentsSize().Y
		local petBase = CFrame.lookAt(target, camPos * Vector3.new(1, 0, 1) + Vector3.new(0, target.Y, 0))
		pet:PivotTo(petBase * CFrame.new(0, petHeight * 0.5, 0))
		pet.Parent = Workspace
		track(pet)
		hatchFx:StartPetReveal(pet, tostring(hatch.rarity), fast)
		stopPetAura()
		petAura = PetAuraVFX.Create({
			Model = pet,
			CharacterId = tostring(hatch.characterId),
			Rarity = tostring(hatch.rarity),
			ZoneId = if def then def.Zone else nil,
		})
		-- centraliza a câmera no pet (pets pequenos não ficam baixos na tela)
		local petCenter = target + Vector3.new(0, petHeight * 0.55, 0)
		local petCam = target - toward * math.max(7, petHeight * 2.5) + Vector3.new(0, petHeight * 0.65, 0)
		tweenCamera(CFrame.lookAt(petCam, petCenter), 0.25)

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
		finishCast(myId, onDone)
	end)
end

-- Captura sem pescar (comandos /divino <mar> e /secret <mar>), no meio do mar do pet.
function CastCinematicController:PlaySpecial(payload: any)
	local c = character()
	local def = if type(payload) == "table" then Characters.get(tostring(payload.characterId)) else nil
	local zone = def and Zones.get(def.Zone)
	if busy or not root() or not c or not def or not zone or not CAPTURES[def.Id] then
		return
	end
	runId += 1
	local myId = runId
	busy = true
	controls(false)
	task.spawn(function()
		-- com a vara na mão, para a cópia do jogador na cena também ter
		local humanoid = c:FindFirstChildOfClass("Humanoid")
		local backpack = player:FindFirstChildOfClass("Backpack")
		local rod = backpack and backpack:FindFirstChild("FishingRod")
		if humanoid and rod and rod:IsA("Tool") then
			humanoid:EquipTool(rod)
			task.wait(0.1)
		end
		setFishingGrip(true)
		letterbox(true)
		hideHud(true)
		scriptable()
		setGatesHidden(true)
		playCapture(def, Zones.seaPoint(0, (zone.MinDistance + zone.MaxDistance) / 2), myId)
		finishCast(myId, function() end)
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
	stopVfx()
	stopFlightVfx()
	stopHatchVfx()
	reveal.Visible = false
	banner.Visible = false
	zoneBadge.Visible = false
	diceRow.Visible = false
	bigLuck.Visible = false
	oddsLabel.Visible = false
	continueLabel.Visible = false
	actionLines.Visible = false
	setGatesHidden(false)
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
	Remotes.Events.SpecialCatch.OnClientEvent:Connect(function(payload: any)
		CastCinematicController:PlaySpecial(payload)
	end)
end

return CastCinematicController
