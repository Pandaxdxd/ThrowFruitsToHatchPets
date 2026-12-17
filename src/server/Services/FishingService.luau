--!strict
-- Pescaria na doca: o jogador fica na ponta de uma doca e clica no medidor de força (0..20). O servidor
-- calcula o valor pelo relógio do servidor, a distância (força da vara * valor/20) e a área do mar onde a
-- isca cai. Um ovo daquela área surge da água atrás da isca e morde; depois vem o minigame de puxar.
-- Quanto mais alto o valor do medidor, maior o multiplicador de sorte.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Fruits = require(Shared.Fruits)
local Remotes = require(Shared.Remotes)
local Rods = require(Shared.Rods)
local Zones = require(Shared.Zones)

local DataService = require(script.Parent.DataService)
local EggService = require(script.Parent.EggService)
local EventEggService = require(script.Parent.EventEggService)
local MapService = require(script.Parent.MapService)
local RateLimiter = require(script.Parent.RateLimiter)
local ZoneService = require(script.Parent.ZoneService)

local FishingService = {}

type Session = {
	id: string,
	state: string, -- "cast" | "hooked"
	eggId: string?,
	zoneId: string?,
	fruitId: string,
	luck: number,
	origin: Vector3,
	target: Vector3,
	direction: Vector3,
	hookAt: number,
}

local sessions: { [Player]: Session } = {}
local lastCast: { [Player]: number } = {}
local sessionCounter = 0
local rng = Random.new()

local function broadcast(player: Player, state: string, info: any?)
	Remotes.Events.FishingState:FireAllClients(player, state, info or {})
end

local function endSession(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	if session.eggId then
		local egg = EggService:GetEgg(session.eggId)
		if egg and not egg.IsEvent then
			-- Ovo que só existia para esta isca: escapou, afunda
			EggService:Sink(egg)
		else
			EggService:Release(session.eggId, player)
		end
	end
	broadcast(player, "ended")
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function horizontalDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Ponta de doca mais próxima do jogador (ou nil se ele não estiver numa).
local function nearestSpot(position: Vector3): Vector3?
	local best: Vector3? = nil
	local bestDistance = Config.DockRadius + 2 -- tolerância de lag
	for _, spot in MapService:GetCastSpots() do
		local distance = horizontalDistance(spot, position)
		if distance <= bestDistance then
			best = spot
			bestDistance = distance
		end
	end
	return best
end

-- Direção do lançamento: mira enviada pelo cliente (ângulo da câmera) ou para onde o personagem olha,
-- sempre limitada a ±MaxCastAngle em volta de "mar adentro" (-Z).
local function castDirection(root: BasePart, aim: any): Vector3
	local angle: number
	if typeof(aim) == "number" and aim == aim then
		angle = aim
	else
		local look = root.CFrame.LookVector
		angle = if look.Z > 0.2 then 0 else math.atan2(look.X, -look.Z)
	end
	local limit = math.rad(Config.MaxCastAngle)
	angle = math.clamp(angle, -limit, limit)
	return Vector3.new(math.sin(angle), 0, -math.cos(angle))
end

-- O ovo morde a isca. Ovos normais surgem da água logo atrás da isca nesse momento.
local function bite(player: Player, sessionId: string)
	local session = sessions[player]
	if not session or session.id ~= sessionId or session.state ~= "cast" then
		return
	end
	if not session.eggId and session.zoneId then
		local egg = EggService:SpawnForBait(session.zoneId, session.target, session.direction, player)
		if not egg then
			endSession(player)
			return
		end
		session.eggId = egg.Id
	end
	if not session.eggId or not EggService:TryHook(session.eggId, player) then
		DataService:Notify(player, "Fish_Busy", nil, "error")
		endSession(player)
		return
	end
	session.state = "hooked"
	session.hookAt = os.clock()
	Remotes.Events.Hooked:FireClient(player, {
		sessionId = session.id,
		eggId = session.eggId,
		zoneId = session.zoneId,
		fruitId = session.fruitId,
	})
	broadcast(player, "hooked", { target = session.target })

	task.delay(Config.ReelTimeoutSeconds, function()
		local current = sessions[player]
		if current and current.id == sessionId and current.state == "hooked" then
			DataService:Notify(player, "Fish_Escaped", nil, "error")
			endSession(player)
		end
	end)
end

local function castBait(player: Player, clickTime: any, aim: any)
	if typeof(clickTime) ~= "number" or clickTime ~= clickTime then
		return { ok = false, err = "Err_Generic" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end

	local now = os.clock()
	if lastCast[player] and now - lastCast[player] < Config.ThrowCooldown * 0.8 then
		return { ok = false }
	end
	local existing = sessions[player]
	if existing and existing.state == "hooked" then
		return { ok = false }
	end
	if existing then
		endSession(player)
	end

	local root = getRoot(player)
	if not root then
		return { ok = false }
	end
	local spot = nearestSpot(root.Position)
	if not spot then
		return { ok = false, err = "Fish_GoToDock" }
	end

	-- Isca equipada (sempre infinita depois de comprada)
	local fruit = Fruits.get(data.SelectedFruit or "")
	if not fruit or not (fruit.Infinite or data.OwnedBaits[fruit.Id]) then
		fruit = Fruits.get(Fruits.DefaultId) :: Fruits.Fruit
		data.SelectedFruit = fruit.Id
		DataService:Replicate(player, "SelectedFruit")
	end

	-- Valor do medidor pelo relógio do servidor (o cliente só diz QUANDO clicou)
	local serverNow = Workspace:GetServerTimeNow()
	local t = clickTime
	if t > serverNow + 0.05 or serverNow - t > Config.MeterClickTolerance then
		t = serverNow
	end
	local meter = Formulas.meterValue(t)
	local power = Formulas.playerPower(data)
	local distance = Formulas.castDistance(power, meter)
	local direction = castDirection(root, aim)
	-- Em lançamentos muito longos, fecha o ângulo para a isca não cair fora do mar pelos lados
	local lateralMax = Zones.SeaHalfWidth - 150
	if math.abs(direction.X * distance) > lateralMax then
		local sideX = math.sign(direction.X) * lateralMax / distance
		direction = Vector3.new(sideX, 0, -math.sqrt(1 - sideX * sideX))
	end
	local tip = Vector3.new(spot.X, Zones.WaterLevel, Zones.DockTipZ)
	local target = tip + direction * distance
	target = Vector3.new(target.X, Zones.WaterLevel, target.Z)
	local seaDistance = Zones.seaDistance(target)
	local zone = Zones.forDistance(seaDistance)
	local luck = fruit.Luck * Formulas.throwLuck(meter)

	lastCast[player] = now

	-- Ovo Celestial morde se a isca cair perto dele; senão um ovo da área surge na isca (em bite)
	local eventEgg = EventEggService:GetActiveEgg()
	local hookEvent = false
	if eventEgg and eventEgg.Active then
		local reach = eventEgg.HorizontalRadius + Config.EventHookRadius
		hookEvent = horizontalDistance(target, eventEgg.Center) <= reach
	end

	sessionCounter += 1
	local origin = root.Position + Vector3.new(0, 3, 0)
	local session: Session = {
		id = tostring(sessionCounter),
		state = "cast",
		eggId = if hookEvent and eventEgg then eventEgg.Id else nil,
		zoneId = if hookEvent and eventEgg then eventEgg.ZoneId else zone.Id,
		fruitId = fruit.Id,
		luck = luck,
		origin = origin,
		target = target,
		direction = direction,
		hookAt = 0,
	}
	sessions[player] = session
	local flightTime = Formulas.baitFlightTime((target - origin).Magnitude)
	broadcast(
		player,
		"cast",
		{ fruitId = fruit.Id, origin = origin, target = target, flightTime = flightTime }
	)

	local sessionId = session.id
	local biteDelay = rng:NextNumber(Config.BiteDelayMin, Config.BiteDelayMax)
	task.delay(flightTime + biteDelay, function()
		bite(player, sessionId)
	end)
	return {
		ok = true,
		sessionId = session.id,
		hasEgg = true,
		meter = meter,
		distance = math.floor(seaDistance + 0.5),
		luck = Formulas.throwLuck(meter),
		zoneId = zone.Id,
	}
end

local function onReelResult(player: Player, sessionId: any, success: any)
	if typeof(sessionId) ~= "string" or typeof(success) ~= "boolean" then
		return
	end
	if not RateLimiter:Check(player, "ReelResult", 10) then
		return
	end
	local session = sessions[player]
	if not session or session.id ~= sessionId then
		return
	end
	if session.state ~= "hooked" or not session.eggId or not session.zoneId then
		-- Recolheu a isca antes da mordida
		endSession(player)
		return
	end

	local data = DataService:Get(player)
	local params = Formulas.reelParams(session.zoneId, session.fruitId, data and data.Upgrades)
	local elapsed = os.clock() - session.hookAt
	local legit = elapsed >= params.minTime * Config.ReelMinTimeFactor
		and elapsed <= Config.ReelTimeoutSeconds + 2
	local egg = EggService:GetEgg(session.eggId)

	if success and legit and egg and egg.Active then
		if egg.IsEvent then
			EggService:Feed(egg.Id, player, 1, session.luck)
			DataService:Notify(player, "Fish_EventCatch", nil, "success")
		else
			local root = getRoot(player)
			ZoneService:Discover(player, egg.ZoneId)
			EggService:Capture(egg.Id, player, session.luck, if root then root.Position else session.origin)
		end
		-- A captura já liberou a reserva; só encerra a sessão
		session.eggId = nil
	elseif success and not legit then
		warn(string.format("[FishingService] Captura rápida demais de %s (%.2fs)", player.Name, elapsed))
		DataService:Notify(player, "Fish_Escaped", nil, "error")
	else
		DataService:Notify(player, "Fish_Escaped", nil, "error")
	end
	endSession(player)
end

---------------------------------------------------------------------
-- Vara de pescar presa na mão do personagem (visível para todos)
---------------------------------------------------------------------

local function rodPart(name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function attachRod(player: Player, character: Model)
	local hand = character:WaitForChild("RightHand", 5) or character:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") or character.Parent == nil then
		return
	end
	local old = character:FindFirstChild("FishingRod")
	if old then
		old:Destroy()
	end
	local data = DataService:Get(player)
	local rod = Rods.get(if data then data.EquippedRod else "") or Rods.get(Rods.DefaultId) :: Rods.Rod
	local model = Instance.new("Model")
	model.Name = "FishingRod"
	model:SetAttribute("RodId", rod.Id)

	local base = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, -0.1)
	local direction = (hand.CFrame:VectorToWorldSpace(Vector3.new(0, 0.55, -1))).Unit
	-- Vara em blocos (estilo voxel): cabo com faixas, molinete com manivela, vara em 3 gomos que afinam,
	-- passadores quadrados e uma joia na ponta (brilha e ilumina nas varas neon). Varas melhores são maiores.
	local poleLength = 5 + math.min(rod.Order, 12) * 0.35
	local axis = CFrame.lookAt(base.Position, base.Position + direction) * CFrame.Angles(-math.pi / 2, 0, 0)
	local darkAccent = rod.Accent:Lerp(Color3.new(0, 0, 0), 0.35)

	local grip = rodPart("Grip", Vector3.new(0.42, 1.4, 0.42), rod.Accent)
	grip.CFrame = axis
	grip.Parent = model
	for i = -1, 1 do
		local wrap = rodPart("GripWrap", Vector3.new(0.48, 0.16, 0.48), darkAccent)
		wrap.CFrame = axis * CFrame.new(0, i * 0.42, 0)
		wrap.Parent = model
	end
	local butt = rodPart("ButtCap", Vector3.new(0.52, 0.22, 0.52), darkAccent)
	butt.CFrame = axis * CFrame.new(0, -0.8, 0)
	butt.Parent = model

	local reel = rodPart("Reel", Vector3.new(0.5, 0.55, 0.62), Color3.fromHex("#B0BEC5"), Enum.Material.Metal)
	reel.CFrame = axis * CFrame.new(0.42, 0.25, 0)
	reel.Parent = model
	local crank =
		rodPart("Crank", Vector3.new(0.12, 0.12, 0.5), Color3.fromHex("#78909C"), Enum.Material.Metal)
	crank.CFrame = reel.CFrame * CFrame.new(0.3, 0, 0.2)
	crank.Parent = model
	local knob = rodPart("Knob", Vector3.new(0.2, 0.2, 0.2), rod.Accent)
	knob.CFrame = crank.CFrame * CFrame.new(0.12, 0, 0.25)
	knob.Parent = model

	-- Gomos da vara (o último se chama "Pole" e guarda o ponto de onde sai a linha)
	local widths = { 0.26, 0.2, 0.15 }
	local start = 0.7
	local segment = poleLength / #widths
	local pole: BasePart = grip
	for i, width in widths do
		local isLast = i == #widths
		local color = if i % 2 == 0 then rod.Color:Lerp(Color3.new(1, 1, 1), 0.18) else rod.Color
		local part = rodPart(
			if isLast then "Pole" else "PoleSegment",
			Vector3.new(width, segment + 0.05, width),
			color,
			if rod.Neon and i % 2 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		)
		part.CFrame = axis * CFrame.new(0, start + segment * (i - 0.5), 0)
		part.Parent = model
		local joint = rodPart("Joint", Vector3.new(width + 0.1, 0.14, width + 0.1), darkAccent)
		joint.CFrame = axis * CFrame.new(0, start + segment * (i - 1), 0)
		joint.Parent = model
		local guide =
			rodPart("Guide", Vector3.new(0.3, 0.06, 0.3), Color3.fromHex("#ECEFF1"), Enum.Material.Metal)
		guide.CFrame = axis * CFrame.new(width / 2 + 0.12, start + segment * (i - 0.3), 0)
		guide.Parent = model
		pole = part
	end
	local tip = Instance.new("Attachment")
	tip.Name = "RodTip"
	tip.Position = Vector3.new(0, segment / 2, 0)
	tip.Parent = pole

	local gem = rodPart(
		"TipGem",
		Vector3.new(0.34, 0.34, 0.34),
		rod.Accent,
		if rod.Neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	)
	gem.CFrame = axis
		* CFrame.new(0, start + poleLength + 0.12, 0)
		* CFrame.Angles(0, math.rad(45), math.rad(45))
	gem.Parent = model
	if rod.Neon then
		local light = Instance.new("PointLight")
		light.Color = rod.Accent
		light.Range = 8
		light.Brightness = 1.4
		light.Parent = gem
	end

	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hand
			weld.Part1 = part
			weld.Parent = part
		end
	end
	model.PrimaryPart = pole
	model.Parent = character
end

local function onCharacter(player: Player, character: Model)
	endSession(player)
	task.spawn(attachRod, player, character)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.Died:Connect(function()
			endSession(player)
		end)
	end
end

function FishingService:Init()
	RateLimiter:BindFunction("CastBait", castBait)
	Remotes.Events.ReelResult.OnServerEvent:Connect(onReelResult)

	local function setup(player: Player)
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		if player.Character then
			onCharacter(player, player.Character)
		end
		-- Trocou de vara: troca o modelo na mão
		player:GetAttributeChangedSignal("RodId"):Connect(function()
			local character = player.Character
			local current = character and character:FindFirstChild("FishingRod")
			if
				character and (not current or current:GetAttribute("RodId") ~= player:GetAttribute("RodId"))
			then
				task.spawn(attachRod, player, character)
			end
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		task.spawn(setup, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		endSession(player)
		lastCast[player] = nil
	end)
end

return FishingService
