--!strict
-- Visual do treino de Força (o servidor decide tudo em TrainingService): enquanto o jogador está na
-- plataforma do lago (atributo "Training"), uma linha sai da ponta da vara até um peixe que se debate na
-- água e nunca sai; a cada ganho de Força sobe um "+N" com o braço em pixel art em cima da cabeça.
-- O boneco fica travado em pé na plataforma, virado para o peixe e sempre com a vara na mão (como sentar
-- num banco, mas em pé). Pular solta: ele dá um pulinho para trás, sai da plataforma e volta a andar.
-- A animação de puxar (Shared.Animations.PuxarPeixe) toca em loop quando existir.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Util.Format)

local DataController = require(script.Parent.DataController)
local SoundController = require(script.Parent.SoundController)
local PixelIcons = require(script.Parent.Parent.UI.PixelIcons)

local TrainingController = {}

local player = Players.LocalPlayer

local lastStrength = 0

type Lock = {
	humanoid: Humanoid,
	root: BasePart,
	walkSpeed: number,
	autoRotate: boolean,
	track: AnimationTrack?,
	connections: { RBXScriptConnection },
}
local lock: Lock? = nil
local pullAnimationId: string? = nil

local function rodTip(): Attachment?
	local character = player.Character
	local rod = character and character:FindFirstChild("FishingRod")
	local tip = rod and rod:FindFirstChild("RodTip", true)
	return if tip and tip:IsA("Attachment") then tip else nil
end

local function fishPoint(): Vector3?
	local map = Workspace:FindFirstChild("Map")
	local ponds = map and map:FindFirstChild("Ponds")
	local pond = ponds and ponds:FindFirstChild("Pond_" .. tostring(player:GetAttribute("TrainingPond")))
	local point = pond and pond:FindFirstChild("FishPoint", true)
	if point and point:IsA("BasePart") then
		return point.Position
	elseif point and point:IsA("Attachment") then
		return point.WorldPosition
	end
	return nil
end

---------------------------------------------------------------------
-- Peixe do lago (modelo do frontend: Shared.Models.TrainingFish, um por nível)
-- Fica sempre no lago do jogador, nadando em círculos. No treino ele passa a brigar com a linha
-- (virado para longe da vara, com trancos nos puxões) e volta a nadar de onde estava ao sair.
-- Ao subir o nível do lago, o modelo troca na hora, sem resetar a posição.
---------------------------------------------------------------------

type FishPart = { part: BasePart, rel: CFrame, tail: boolean, spin: boolean }
type Fish = {
	model: Model,
	body: BasePart,
	parts: { FishPart },
	level: number,
	pond: Instance,
	center: Vector3,
	beam: Beam,
	splash: ParticleEmitter,
	tailPivotZ: number,
}

local fish: Fish? = nil
local fishTime = 0 -- relógio contínuo do peixe (não zera ao trocar de modelo nem ao parar o treino)
local hookAlpha = 0 -- 0 = nadando livre, 1 = brigando com a linha
local pullAt = -10
local nextSplash = 0
local nextScan = 0

local SWIM_X = 2.3 -- volta comprida ao longo do lago, para os peixes grandes não passarem da borda
local SWIM_Z = 0.8
local SWIM_SPEED = 0.55

-- Lago do jogador (o servidor marca o dono no atributo OwnerId).
local function myPond(): Instance?
	local map = Workspace:FindFirstChild("Map")
	local ponds = map and map:FindFirstChild("Ponds")
	if not ponds then
		return nil
	end
	for _, pond in ponds:GetChildren() do
		if pond:GetAttribute("OwnerId") == player.UserId then
			return pond
		end
	end
	return nil
end

local function pointOf(pond: Instance): Vector3?
	local point = pond:FindFirstChild("FishPoint", true)
	if point and point:IsA("BasePart") then
		return point.Position
	elseif point and point:IsA("Attachment") then
		return point.WorldPosition
	end
	return nil
end

local function destroyFish()
	if fish then
		fish.model:Destroy()
		fish = nil
	end
end

local function buildFishModel(level: number): Model
	local models = Shared:FindFirstChild("Models")
	local module = models and models:FindFirstChild("TrainingFish")
	if module and module:IsA("ModuleScript") then
		local ok, model = pcall(function()
			return (require :: any)(module).build({ Level = level })
		end)
		if ok and typeof(model) == "Instance" and model:IsA("Model") and model.PrimaryPart then
			return model
		end
		warn("[TrainingController] TrainingFish falhou:", model)
	end
	-- reserva: peixinho de um bloco
	local model = Instance.new("Model")
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(0.8, 0.6, 1.6)
	body.Color = Color3.fromHex("#FF9800")
	body.Parent = model
	model.PrimaryPart = body
	return model
end

local function createFish(pond: Instance, level: number)
	destroyFish()
	local center = pointOf(pond)
	if not center then
		return
	end
	local model = buildFishModel(level)
	model.Name = "TrainingFish"
	local body = model.PrimaryPart :: BasePart
	local inverse = body.CFrame:Inverse()
	local parts: { FishPart } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
			table.insert(parts, {
				part = item,
				rel = inverse * item.CFrame,
				tail = item:GetAttribute("TailGroup") == true,
				spin = item:GetAttribute("SpinRing") == true,
			})
		end
	end
	local mouth = body:FindFirstChild("MouthAttachment")
	if not (mouth and mouth:IsA("Attachment")) then
		local created = Instance.new("Attachment")
		created.Name = "MouthAttachment"
		created.Position = Vector3.new(0, 0, -body.Size.Z / 2)
		created.Parent = body
		mouth = created
	end
	local beam = Instance.new("Beam")
	beam.Attachment1 = mouth :: Attachment
	beam.Width0 = 0.06
	beam.Width1 = 0.06
	beam.Color = ColorSequence.new(Color3.new(1, 1, 1))
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Enabled = false
	beam.Parent = body

	local splashAttachment = Instance.new("Attachment")
	splashAttachment.Parent = body
	local splash = Instance.new("ParticleEmitter")
	splash.Color = ColorSequence.new(Color3.fromHex("#E1F5FE"))
	splash.Size = NumberSequence.new(0.5, 0)
	splash.Lifetime = NumberRange.new(0.4, 0.7)
	splash.Speed = NumberRange.new(4, 7)
	splash.SpreadAngle = Vector2.new(40, 40)
	splash.EmissionDirection = Enum.NormalId.Top
	splash.Acceleration = Vector3.new(0, -20, 0)
	splash.Rate = 0
	splash.Parent = splashAttachment

	model.Parent = Workspace
	fish = {
		model = model,
		body = body,
		parts = parts,
		level = level,
		pond = pond,
		center = center,
		beam = beam,
		splash = splash,
		tailPivotZ = tonumber(body:GetAttribute("TailPivotZ")) or body.Size.Z / 2,
	}
end

-- Confere o lago do jogador: cria o peixe, troca de modelo quando o nível muda e some sem lago.
local lastPondLevel: number? = nil

local function scanPond()
	local pond = myPond()
	if not pond then
		destroyFish()
		return
	end
	local level = tonumber(pond:GetAttribute("Level")) or 1
	if lastPondLevel and level > lastPondLevel then
		SoundController:Play("TrainUpgrade") -- o lago subiu de nível
	end
	lastPondLevel = level
	local current = fish
	if not current or current.pond ~= pond or current.level ~= level or not current.model.Parent then
		createFish(pond, level)
	end
end

-- Puxão da animação: tranco do peixe na direção da vara, respingo e som.
local function pullFish()
	local current = fish
	if current and player:GetAttribute("Training") then
		pullAt = fishTime
		current.splash:Emit(14)
		SoundController:Play("TrainPull")
	end
end

local function updateFish(dt: number)
	if os.clock() > nextScan then
		nextScan = os.clock() + 0.25
		scanPond()
	end
	local current = fish
	if not current then
		return
	end
	fishTime += dt
	local t = fishTime
	local training = player:GetAttribute("Training") == true
	hookAlpha = math.clamp(hookAlpha + (if training then dt else -dt) / 0.5, 0, 1)
	local center = current.center
	local tip = rodTip()

	-- nadando livre: círculo calmo pelo lago, virado para onde nada
	local angle = t * SWIM_SPEED
	local swimPos = center
		+ Vector3.new(math.cos(angle) * SWIM_X, math.sin(t * 2.1) * 0.08, math.sin(angle) * SWIM_Z)
	local heading = Vector3.new(-math.sin(angle) * SWIM_X, 0, math.cos(angle) * SWIM_Z)
	local swimCF = CFrame.lookAt(swimPos, swimPos + heading)

	-- fisgado: debate-se perto do centro, puxando para longe da vara, com tranco nos puxões
	local offset =
		Vector3.new(math.sin(t * 3.1) * 0.7, math.abs(math.sin(t * 7)) * 0.2, math.cos(t * 2.3) * 0.4)
	local yank = math.max(0, 1 - (t - pullAt) / 0.35)
	local toward = if tip then (tip.WorldPosition - center) * Vector3.new(1, 0, 1) else Vector3.zero
	if toward.Magnitude > 0.01 then
		offset += toward.Unit * yank * 0.9
	end
	offset += Vector3.new(0, yank * 0.6, 0)
	local hookPos = center + offset
	local away = if toward.Magnitude > 0.01 then -toward.Unit else Vector3.new(0, 0, -1)
	local hookCF = CFrame.lookAt(hookPos, hookPos + away)
		* CFrame.Angles(0, math.sin(t * 6) * 0.5, math.sin(t * 9) * 0.2)

	local cf = swimCF:Lerp(hookCF, hookAlpha)
	local tailSpeed = 8 + hookAlpha * 10
	local tailCF = CFrame.new(0, 0, current.tailPivotZ)
		* CFrame.Angles(0, math.sin(t * tailSpeed) * 0.6, 0)
		* CFrame.new(0, 0, -current.tailPivotZ)
	local list = table.create(#current.parts)
	local targets = table.create(#current.parts)
	for _, item in current.parts do
		local rel = item.rel
		if item.tail then
			rel = tailCF * rel
		elseif item.spin then
			rel = rel * CFrame.Angles(0, t * 2, 0)
		end
		table.insert(list, item.part)
		table.insert(targets, cf * rel)
	end
	Workspace:BulkMoveTo(list, targets, Enum.BulkMoveMode.FireCFrameChanged)

	-- linha só no treino (vara na mão); respingos de vez em quando enquanto briga
	current.beam.Attachment0 = if training then tip else nil
	current.beam.Enabled = training and tip ~= nil
	if hookAlpha > 0.8 and t > nextSplash then
		nextSplash = t + 0.7 + math.random() * 0.6
		current.splash:Emit(5)
	end
end

---------------------------------------------------------------------
-- Boneco travado na plataforma (em pé, com a vara na mão)
---------------------------------------------------------------------

local function currentPond(): Instance?
	local map = Workspace:FindFirstChild("Map")
	local ponds = map and map:FindFirstChild("Ponds")
	return ponds and ponds:FindFirstChild("Pond_" .. tostring(player:GetAttribute("TrainingPond")))
end

-- Animação de puxar o peixe: o asset publicado (Config) ou, no Studio, a KeyframeSequence do módulo.
local function pullAnimation(): string?
	if Config.TrainingAnimationId ~= "" then
		return Config.TrainingAnimationId
	end
	local animations = Shared:FindFirstChild("Animations")
	local module = animations and animations:FindFirstChild("PuxarPeixe")
	if not module or not RunService:IsStudio() then
		return nil
	end
	if not pullAnimationId then
		local ok, result = pcall(function()
			return KeyframeSequenceProvider:RegisterKeyframeSequence((require :: any)(module).build())
		end)
		pullAnimationId = if ok then result else nil
	end
	return pullAnimationId
end

local function equipRod(humanoid: Humanoid)
	local character = player.Character
	if not character or character:FindFirstChild("FishingRod") then
		return
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local rod = backpack and backpack:FindFirstChild("FishingRod")
	if rod and rod:IsA("Tool") then
		humanoid:EquipTool(rod)
	end
end

local function unlock(jump: boolean)
	local current = lock
	if not current then
		return
	end
	lock = nil
	for _, connection in current.connections do
		connection:Disconnect()
	end
	if jump then
		SoundController:Play("TrainExit")
	end
	if current.track then
		current.track:Stop(0.2)
	end
	current.root.Anchored = false
	current.humanoid.WalkSpeed = current.walkSpeed
	current.humanoid.AutoRotate = current.autoRotate
	if jump then
		-- sai pela traseira da plataforma (longe do lago) e pula: fora dela o servidor encerra o treino
		local back = -current.root.CFrame.LookVector
		local pond = currentPond()
		local pad = pond and pond:FindFirstChild("TrainPad", true)
		local center = current.root.Position
		local out = 3
		if pad and pad:IsA("BasePart") then
			local localBack = pad.CFrame:VectorToObjectSpace(back)
			out = math.abs(localBack.X) * pad.Size.X / 2 + math.abs(localBack.Z) * pad.Size.Z / 2 + 2.5
			center = pad.Position
		end
		local target = Vector3.new(center.X, current.root.Position.Y, center.Z) + back * out
		current.root.CFrame = CFrame.lookAt(target, target + back)
		current.humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

local function lockCharacter()
	unlock(false)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pond = currentPond()
	local pad = pond and pond:FindFirstChild("TrainPad", true)
	local target = fishPoint()
	if not humanoid or not root or not pad or not pad:IsA("BasePart") or not target then
		return
	end
	-- em pé no meio da plataforma, virado para o peixe
	local stand = Vector3.new(pad.Position.X, root.Position.Y, pad.Position.Z)
	local look = Vector3.new(target.X, stand.Y, target.Z)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(stand, look)
	root.Anchored = true

	local current: Lock = {
		humanoid = humanoid,
		root = root,
		walkSpeed = humanoid.WalkSpeed,
		autoRotate = humanoid.AutoRotate,
		track = nil,
		connections = {},
	}
	humanoid.WalkSpeed = 0
	humanoid.AutoRotate = false
	equipRod(humanoid)

	local animationId = pullAnimation()
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animationId and animator then
		local animation = Instance.new("Animation")
		animation.AnimationId = animationId
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Action
			track:Play(0.2)
			current.track = track
			-- respingo, som e tranco do peixe em cada puxão (marcadores da PuxarPeixe)
			local animations = Shared:FindFirstChild("Animations")
			local module = animations and animations:FindFirstChild("PuxarPeixe")
			local okMarkers, markers = pcall(function()
				return if module then (require :: any)(module).Markers else nil
			end)
			for name in if okMarkers and type(markers) == "table" then markers else {} do
				table.insert(current.connections, track:GetMarkerReachedSignal(name):Connect(pullFish))
			end
		end
	end

	-- vara sempre na mão: se trocar de ferramenta (1/2) ou guardar, a vara volta
	table.insert(
		current.connections,
		(character :: Model).ChildRemoved:Connect(function(child)
			if child:IsA("Tool") and child.Name == "FishingRod" and lock == current then
				task.defer(equipRod, humanoid)
			end
		end)
	)
	table.insert(
		current.connections,
		(character :: Model).ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child.Name ~= "FishingRod" and lock == current then
				task.defer(function()
					humanoid:UnequipTools()
					equipRod(humanoid)
				end)
			end
		end)
	)
	-- pular (espaço, botão de pulo do celular ou do controle) sai do treino
	table.insert(
		current.connections,
		UserInputService.JumpRequest:Connect(function()
			if lock == current then
				unlock(true)
			end
		end)
	)
	lock = current
	SoundController:Play("TrainStart")
end

-- "+N" (com o braço em pixel art) subindo em cima da cabeça
local function popGain(amount: number)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or amount <= 0 then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(4, 1.2)
	gui.StudsOffset = Vector3.new(math.random() * 2 - 1, 2.2, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = head
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.72, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Right
	label.TextColor3 = Color3.fromHex("#6FD3FF")
	label.Text = "+" .. Format.short(amount)
	local icon = PixelIcons.Create("strength") -- braço em pixel art ao lado do número
	if icon then
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0.75, 0.5)
		icon.Size = UDim2.fromScale(0.8, 0.8)
		icon.Parent = gui
	end
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = label
	label.Parent = gui
	gui.Parent = player:FindFirstChildOfClass("PlayerGui")
	SoundController:Play("TrainGain", 0.25)
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffset = gui.StudsOffset + Vector3.new(0, 2.5, 0) }):Play()
	TweenService:Create(label, info, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, info, { Transparency = 1 }):Play()
	task.delay(1, function()
		gui:Destroy()
	end)
end

function TrainingController:Init()
	player:GetAttributeChangedSignal("Training"):Connect(function()
		if player:GetAttribute("Training") then
			lockCharacter()
		else
			unlock(false)
		end
	end)
	player.CharacterRemoving:Connect(function()
		unlock(false)
	end)
	RunService.RenderStepped:Connect(updateFish)
	DataController:OnChanged("Strength", function(value: any)
		local strength = tonumber(value) or 0
		if player:GetAttribute("Training") and strength > lastStrength then
			popGain(strength - lastStrength)
		end
		lastStrength = strength
	end)
end

function TrainingController:Start()
	DataController:WaitForData()
	lastStrength = tonumber(DataController:Get("Strength")) or 0
end

return TrainingController
