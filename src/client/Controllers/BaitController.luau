--!strict
-- Visual da pescaria para todos os jogadores: a fruta-isca voa em arco, boia na água presa a uma linha
-- (Beam) que sai da ponta da vara, afunda quando o ovo morde e volta para a vara quando a pesca acaba.
-- A câmera do próprio jogador acompanha a isca até onde ela cai.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Fruits = require(Shared.Fruits)
local Remotes = require(Shared.Remotes)
local Zones = require(Shared.Zones)

local SoundController = require(script.Parent.SoundController)

local BaitController = {}

type Line = {
	player: Player,
	bait: BasePart,
	baitAttachment: Attachment,
	beam: Beam,
	origin: Vector3,
	target: Vector3,
	rest: Vector3,
	onWater: boolean,
	started: number,
	duration: number,
	arc: number,
	state: string, -- "flying" | "floating" | "hooked" | "returning"
	stateStarted: number,
	returnFrom: Vector3,
	nextSplash: number,
}

local lines: { [Player]: Line } = {}
local localPlayer = Players.LocalPlayer
local startFollowSignal: () -> () = function() end -- definido mais abaixo (câmera da isca)

local function projectilesFolder(): Instance
	return Workspace:FindFirstChild("Projectiles") or Workspace
end

local function rodTip(player: Player): Attachment?
	local character = player.Character
	local rod = character and character:FindFirstChild("FishingRod")
	local pole = rod and rod:FindFirstChild("Pole")
	local tip = pole and pole:FindFirstChild("RodTip")
	if tip and tip:IsA("Attachment") then
		return tip
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local fallback = root:FindFirstChild("LineFallback") :: Attachment?
		if not fallback then
			local attachment = Instance.new("Attachment")
			attachment.Name = "LineFallback"
			attachment.Position = Vector3.new(1, 2, -1)
			attachment.Parent = root
			fallback = attachment
		end
		return fallback
	end
	return nil
end

local function tipPosition(line: Line): Vector3
	local tip = rodTip(line.player)
	return if tip then tip.WorldPosition else line.origin
end

local function splash(position: Vector3, color: Color3, amount: number)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.CFrame = CFrame.new(position)
	anchor.Parent = projectilesFolder()
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.6, 0)
	emitter.Transparency = NumberSequence.new(0.1, 1)
	emitter.Lifetime = NumberRange.new(0.35, 0.6)
	emitter.Speed = NumberRange.new(6, 12)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -45, 0)
	emitter.Parent = anchor
	emitter:Emit(amount)
	task.delay(1, function()
		anchor:Destroy()
	end)
end

local function findRest(target: Vector3): (Vector3, boolean)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { projectilesFolder() }
	for _, name in { "Followers", "Eggs" } do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(ignore, folder)
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local result: RaycastResult? = nil
	for _ = 1, 8 do
		result = Workspace:Raycast(target + Vector3.new(0, 15, 0), Vector3.new(0, -60, 0), params)
		if not result or result.Instance.Transparency < 1 or result.Instance:GetAttribute("IsWater") then
			break
		end
		table.insert(ignore, result.Instance)
		params.FilterDescendantsInstances = ignore
	end
	if result and result.Instance:GetAttribute("IsWater") then
		return Vector3.new(target.X, Zones.WaterLevel, target.Z), true
	end
	return if result then result.Position else target, false
end

local function destroyLine(line: Line)
	if lines[line.player] == line then
		lines[line.player] = nil
	end
	line.bait:Destroy()
end

local function startLine(
	player: Player,
	fruitId: string,
	origin: Vector3,
	target: Vector3,
	flightTime: number?
)
	local old = lines[player]
	if old then
		destroyLine(old)
	end
	local bait = Fruits.makePart(fruitId)
	bait.CanQuery = false
	for _, part in bait:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanQuery = false
		end
	end
	bait.CFrame = CFrame.new(origin)
	bait.Parent = projectilesFolder()

	local attachment = Instance.new("Attachment")
	attachment.Name = "LineEnd"
	attachment.Position = Vector3.new(0, bait.Size.Y / 2, 0)
	attachment.Parent = bait

	local beam = Instance.new("Beam")
	beam.Name = "FishingLine"
	beam.Attachment0 = rodTip(player)
	beam.Attachment1 = attachment
	beam.Width0 = 0.07
	beam.Width1 = 0.07
	beam.Color = ColorSequence.new(Color3.fromRGB(245, 245, 245))
	beam.LightEmission = 0.4
	beam.Transparency = NumberSequence.new(0.1)
	beam.FaceCamera = true
	beam.Segments = 12
	beam.Parent = bait

	local rest, onWater = findRest(target)
	local distance = (rest - origin).Magnitude
	lines[player] = {
		player = player,
		bait = bait,
		baitAttachment = attachment,
		beam = beam,
		origin = origin,
		target = target,
		rest = rest,
		onWater = onWater,
		started = os.clock(),
		duration = flightTime or Formulas.baitFlightTime(distance),
		arc = math.clamp(distance * 0.25, 4, 70),
		state = "flying",
		stateStarted = os.clock(),
		returnFrom = rest,
		nextSplash = 0,
	}
	if player == localPlayer then
		SoundController:Play("Throw")
		startFollowSignal()
	end
end

local function setState(player: Player, state: string)
	local line = lines[player]
	if not line then
		return
	end
	if state == "hooked" then
		line.state = "hooked"
		line.stateStarted = os.clock()
		splash(line.rest, Color3.new(1, 1, 1), 25)
		if player == localPlayer then
			SoundController:Play("Hit")
		end
	elseif state == "ended" then
		line.returnFrom = line.bait.Position
		line.state = "returning"
		line.stateStarted = os.clock()
	end
end

local function update()
	local now = os.clock()
	for player, line in lines do
		local bait = line.bait
		if not bait.Parent or not player.Parent then
			destroyLine(line)
			continue
		end
		if not line.beam.Attachment0 or not line.beam.Attachment0.Parent then
			line.beam.Attachment0 = rodTip(player)
		end
		local elapsed = now - line.stateStarted
		if line.state == "flying" then
			local t = math.clamp((now - line.started) / line.duration, 0, 1)
			local position = line.origin:Lerp(line.rest, t) + Vector3.new(0, 4 * line.arc * t * (1 - t), 0)
			bait.CFrame = CFrame.new(position + Vector3.new(0, bait.Size.Y * 0.3, 0))
				* CFrame.Angles(t * 8, t * 5, 0)
			line.beam.CurveSize0 = 0
			line.beam.CurveSize1 = 0
			if t >= 1 then
				line.state = "floating"
				line.stateStarted = now
				splash(line.rest, if line.onWater then Color3.fromRGB(200, 235, 255) else bait.Color, 14)
			end
		elseif line.state == "floating" then
			local bob = if line.onWater then math.sin(elapsed * 3) * 0.15 else 0
			bait.CFrame = CFrame.new(line.rest + Vector3.new(0, bait.Size.Y * 0.3 + bob, 0))
			line.beam.CurveSize0 = -2
			line.beam.CurveSize1 = -1
		elseif line.state == "hooked" then
			-- Ovo puxando: isca afunda e treme, linha esticada
			local shake = Vector3.new(math.noise(elapsed * 6, 1) * 0.8, 0, math.noise(elapsed * 6, 2) * 0.8)
			local dip = -bait.Size.Y * 0.5 + math.sin(elapsed * 14) * 0.2
			bait.CFrame = CFrame.new(line.rest + shake + Vector3.new(0, dip, 0))
			line.beam.CurveSize0 = 0
			line.beam.CurveSize1 = 0
			if now >= line.nextSplash then
				line.nextSplash = now + 0.45
				splash(line.rest + shake, Color3.new(1, 1, 1), 6)
			end
		elseif line.state == "returning" then
			local t = math.clamp(elapsed / 0.35, 0, 1)
			local position = line.returnFrom:Lerp(tipPosition(line), t)
				+ Vector3.new(0, math.sin(t * math.pi) * 3, 0)
			bait.CFrame = CFrame.new(position)
			if t >= 1 then
				destroyLine(line)
			end
		end
	end
end

---------------------------------------------------------------------
-- Câmera seguindo a própria isca: voa junto até onde ela cai, fica nela durante a mordida e o puxão,
-- e volta suavemente para trás do personagem quando a isca é recolhida.
---------------------------------------------------------------------

local CAMERA_STEP = "TFTHA_BaitCamera"
local follow: {
	returnCFrame: CFrame, -- câmera relativa ao personagem no momento do lançamento
	returning: boolean,
	returnStarted: number,
	returnFrom: CFrame,
}? =
	nil

local function localRoot(): BasePart?
	local character = localPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function stopFollow()
	if not follow then
		return
	end
	follow = nil
	RunService:UnbindFromRenderStep(CAMERA_STEP)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function stepCamera(dt: number)
	local current = follow
	local camera = Workspace.CurrentCamera
	if not current or not camera then
		return
	end
	local root = localRoot()
	if not root then
		stopFollow()
		return
	end
	local line = lines[localPlayer]
	if not current.returning and (not line or line.state == "returning") then
		current.returning = true
		current.returnStarted = os.clock()
		current.returnFrom = camera.CFrame
	end
	if current.returning then
		local t = math.clamp((os.clock() - current.returnStarted) / 0.6, 0, 1)
		local eased = 1 - (1 - t) ^ 3
		camera.CFrame = current.returnFrom:Lerp(root.CFrame * current.returnCFrame, eased)
		if t >= 1 then
			stopFollow()
		end
		return
	end
	if not line then
		return
	end
	local focus = line.bait.Position
	local flat = Vector3.new(line.rest.X - line.origin.X, 0, line.rest.Z - line.origin.Z)
	local direction = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	local distance = flat.Magnitude
	-- Mais longe = câmera um pouco mais afastada para ver o ovo grande surgir
	local back = 16 + distance * 0.06
	local up = 9 + distance * 0.04
	if line.state == "hooked" then
		back *= 0.85
	end
	local desiredPosition = focus - direction * back + Vector3.new(0, up, 0)
	local desired = CFrame.lookAt(desiredPosition, focus + direction * 4)
	local alpha = 1 - math.exp(-(if line.state == "flying" then 5 else 3) * dt)
	camera.CFrame = camera.CFrame:Lerp(desired, alpha)
end

local function startFollow()
	local camera = Workspace.CurrentCamera
	local root = localRoot()
	if not camera or not root then
		return
	end
	if not follow then
		follow = {
			returnCFrame = root.CFrame:ToObjectSpace(camera.CFrame),
			returning = false,
			returnStarted = 0,
			returnFrom = camera.CFrame,
		}
		camera.CameraType = Enum.CameraType.Scriptable
		RunService:BindToRenderStep(CAMERA_STEP, Enum.RenderPriority.Camera.Value + 2, stepCamera)
	else
		follow.returning = false
	end
end
startFollowSignal = startFollow

function BaitController:IsFishing(player: Player): boolean
	return lines[player] ~= nil
end

function BaitController:Init()
	RunService.RenderStepped:Connect(update)

	Remotes.Events.FishingState.OnClientEvent:Connect(function(player: Player, state: string, info: any)
		if typeof(player) ~= "Instance" or not player:IsA("Player") or type(state) ~= "string" then
			return
		end
		if state == "cast" then
			-- O próprio lançamento aparece na cinemática (CastCinematicController)
			if player == localPlayer then
				return
			end
			if type(info) ~= "table" or type(info.fruitId) ~= "string" then
				return
			end
			if typeof(info.origin) ~= "Vector3" or typeof(info.target) ~= "Vector3" then
				return
			end
			local flightTime = if type(info.flightTime) == "number" then info.flightTime else nil
			startLine(player, info.fruitId, info.origin, info.target, flightTime)
		else
			setState(player, state)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		local line = lines[player]
		if line then
			destroyLine(line)
		end
	end)
	localPlayer.CharacterAdded:Connect(stopFollow)
end

return BaitController
