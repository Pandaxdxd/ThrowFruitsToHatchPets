--!strict
-- Visual do treino de Força (o servidor decide tudo em TrainingService): enquanto o jogador está na
-- plataforma do lago (atributo "Training"), uma linha sai da ponta da vara até um peixe que se debate na
-- água e nunca sai; a cada ganho de Força sobe um "+N 💪" em cima da cabeça.
-- O boneco fica travado em pé na plataforma, virado para o peixe e sempre com a vara na mão (como sentar
-- num banco, mas em pé). Pular solta: ele dá um pulinho para trás, sai da plataforma e volta a andar.
-- A animação de puxar (Shared.Animations.PuxarPeixe) toca em loop quando existir.
-- O peixe e a linha são provisórios até o frontend entregar o efeito do peixe.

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

local TrainingController = {}

local player = Players.LocalPlayer

type Session = {
	fish: Part,
	beam: Beam,
	fishAttachment: Attachment,
	connection: RBXScriptConnection,
}

local session: Session? = nil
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

local function stop()
	local current = session
	if current then
		current.connection:Disconnect()
		current.fish:Destroy()
		session = nil
	end
end

local function start()
	stop()
	local center = fishPoint()
	if not center then
		return
	end
	local fish = Instance.new("Part")
	fish.Name = "TrainingFish"
	fish.Size = Vector3.new(0.8, 0.6, 1.6)
	fish.Color = Color3.fromHex("#FF9800")
	fish.Material = Enum.Material.SmoothPlastic
	fish.Anchored = true
	fish.CanCollide = false
	fish.CanQuery = false
	fish.CanTouch = false
	fish.CFrame = CFrame.new(center)
	fish.Parent = Workspace
	local tail = fish:Clone()
	tail.Name = "Tail"
	tail.Size = Vector3.new(0.2, 0.7, 0.6)
	tail.Parent = fish
	local fishAttachment = Instance.new("Attachment")
	fishAttachment.Parent = fish

	local beam = Instance.new("Beam")
	beam.Attachment1 = fishAttachment
	beam.Width0 = 0.06
	beam.Width1 = 0.06
	beam.Color = ColorSequence.new(Color3.new(1, 1, 1))
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Parent = fish

	local splash = Instance.new("ParticleEmitter")
	splash.Color = ColorSequence.new(Color3.fromHex("#E1F5FE"))
	splash.Size = NumberSequence.new(0.5, 0)
	splash.Lifetime = NumberRange.new(0.4, 0.7)
	splash.Speed = NumberRange.new(4, 7)
	splash.SpreadAngle = Vector2.new(40, 40)
	splash.EmissionDirection = Enum.NormalId.Top
	splash.Acceleration = Vector3.new(0, -20, 0)
	splash.Rate = 0
	splash.Parent = fishAttachment

	local startTime = os.clock()
	local nextSplash = 0
	local connection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - startTime
		-- o peixe puxa para os lados e para baixo, sem nunca sair da água
		local offset =
			Vector3.new(math.sin(t * 3.1) * 0.9, math.abs(math.sin(t * 7)) * 0.25, math.cos(t * 2.3) * 0.5)
		local cf = CFrame.new(center + offset)
			* CFrame.Angles(0, math.sin(t * 6) * 0.6, math.sin(t * 9) * 0.25)
		fish.CFrame = cf
		tail.CFrame = cf * CFrame.new(0, 0, 0.9) * CFrame.Angles(0, math.sin(t * 18) * 0.7, 0)
		beam.Attachment0 = rodTip()
		if t > nextSplash then
			nextSplash = t + 0.6 + math.random() * 0.6
			splash:Emit(6)
		end
	end)
	session = { fish = fish, beam = beam, fishAttachment = fishAttachment, connection = connection }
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
end

-- "+N 💪" subindo em cima da cabeça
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
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromHex("#6FD3FF")
	label.Text = "+" .. Format.short(amount) .. " 💪"
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = label
	label.Parent = gui
	gui.Parent = player:FindFirstChildOfClass("PlayerGui")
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
			start()
			lockCharacter()
		else
			stop()
			unlock(false)
		end
	end)
	player.CharacterRemoving:Connect(function()
		stop()
		unlock(false)
	end)
	DataController:OnChanged("Strength", function(value: any)
		local strength = tonumber(value) or 0
		if session and strength > lastStrength then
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
