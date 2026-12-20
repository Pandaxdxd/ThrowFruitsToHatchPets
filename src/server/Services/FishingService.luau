--!strict
-- Pescaria na doca. O jogador segura a vara (hotbar 1), prepara o lançamento e clica no medidor de força
-- (0..20). O servidor calcula o valor pelo relógio do servidor, a distância (força da vara * valor/20) e a
-- área do mar onde a isca cai, rola os Dados da Sorte da fruta e já resolve o resultado: o animal chocado
-- vai para o inventário na hora e volta na resposta para o cliente mostrar a cinemática (dados, câmera
-- seguindo a fruta e o ovo rachando). Se a isca cair perto do Ovo Celestial, conta como captura do evento.
-- A vara e o Mapa do Mar são ferramentas na mochila (hotbar 1 e 2); trocar de vara troca a ferramenta.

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
local HatchService = require(script.Parent.HatchService)
local MapService = require(script.Parent.MapService)
local RateLimiter = require(script.Parent.RateLimiter)
local ZoneService = require(script.Parent.ZoneService)

local FishingService = {}

local ROD_TOOL = "FishingRod"
local SCOPE_TOOL = "Mapa"

local lastCast: { [Player]: number } = {}
local rng = Random.new()

local function broadcast(player: Player, state: string, info: any?)
	Remotes.Events.FishingState:FireAllClients(player, state, info or {})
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

local function castBait(player: Player, clickTime: any, aim: any)
	if typeof(clickTime) ~= "number" or clickTime ~= clickTime then
		return { ok = false, err = "Err_Generic" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end

	local now = os.clock()
	if lastCast[player] and now - lastCast[player] < Config.ThrowCooldown * 0.9 then
		return { ok = false }
	end
	local root = getRoot(player)
	local character = player.Character
	if not root or not character then
		return { ok = false }
	end
	local rodTool = character:FindFirstChild(ROD_TOOL)
	if not rodTool or not rodTool:IsA("Tool") then
		return { ok = false, err = "Fish_EquipRod" }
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
	local dice, diceLuck = Formulas.rollDice(fruit.Id, rng)
	local power = Formulas.playerPower(data)
	local distance = Formulas.castDistance(power, meter)
	local direction = castDirection(root, aim)
	local tip = Vector3.new(spot.X, Zones.WaterLevel, Zones.DockTipZ)
	-- Área escolhida no Mapa do Mar: se o medidor alcança o começo dela, a isca cai DENTRO dela
	-- (nunca passa); se o medidor ficou curto, cai antes, onde a força levou.
	local targetZone = Formulas.targetZone(data, power)
	if targetZone and distance >= targetZone.MinDistance then
		local reachEnd = math.min(targetZone.MaxDistance, power, Zones.SeaEndDistance - 20)
		local margin = math.min(8, (reachEnd - targetZone.MinDistance) * 0.2)
		local seaDistance = rng:NextNumber(
			targetZone.MinDistance + margin,
			math.max(targetZone.MinDistance + margin, reachEnd - margin)
		)
		distance = seaDistance / math.max(0.2, -direction.Z) -- mirando de lado, a isca anda mais
	end
	local target = tip + direction * distance
	-- A isca sempre cai dentro do canal (mirar de lado só a leva para perto da margem)
	local lateralMax = Zones.CanalHalfWidth - 10
	target = Vector3.new(math.clamp(target.X, -lateralMax, lateralMax), Zones.WaterLevel, target.Z)
	local seaDistance = Zones.seaDistance(target)
	local zone = Zones.forDistance(seaDistance)
	-- Sorte bruta do lançamento: Dados da Sorte × força (upgrades, passes e evento entram na chocagem)
	local meterLuck = Formulas.throwLuck(meter)
	local luck = diceLuck * meterLuck

	lastCast[player] = now
	local origin = root.Position + Vector3.new(0, 3, 0)
	local flightTime = Formulas.baitFlightTime((target - origin).Magnitude)

	-- Ovo Celestial: isca perto dele conta 1 captura do evento (depois da cinemática)
	local eventEgg = EventEggService:GetActiveEgg()
	local hitEvent = false
	if eventEgg and eventEgg.Active then
		local reach = eventEgg.HorizontalRadius + Config.EventHookRadius
		hitEvent = horizontalDistance(target, eventEgg.Center) <= reach
	end

	local hatch = nil
	if hitEvent and eventEgg then
		local eggId = eventEgg.Id
		task.delay(flightTime + 2, function()
			local egg = EggService:GetEgg(eggId)
			if player.Parent and egg and egg.Active then
				EggService:Feed(eggId, player, 1, luck)
				DataService:Notify(player, "Fish_EventCatch", nil, "success")
			end
		end)
	else
		ZoneService:Discover(player, zone.Id)
		hatch = HatchService:Roll(player, zone.Id, luck, { defer = true })
	end

	-- Os outros jogadores veem a isca voando (o próprio jogador vê a cinemática)
	broadcast(
		player,
		"cast",
		{ fruitId = fruit.Id, origin = origin, target = target, flightTime = flightTime }
	)
	task.delay(flightTime + 1.2, function()
		broadcast(player, "ended")
	end)

	return {
		ok = true,
		meter = meter,
		distance = math.floor(seaDistance + 0.5),
		meterLuck = meterLuck,
		dice = dice,
		diceLuck = diceLuck,
		zoneId = zone.Id,
		origin = origin,
		target = target,
		flightTime = flightTime,
		hatch = hatch,
		event = hitEvent,
	}
end

---------------------------------------------------------------------
-- Ferramentas da hotbar: vara (1) e Mapa do Mar (2)
---------------------------------------------------------------------

local function toolPart(name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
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

local function weldAll(tool: Tool, handle: BasePart)
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") and part ~= handle then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
	end
end

local function newRodTool(rod: Rods.Rod): Tool
	local tool = Instance.new("Tool")
	tool.Name = ROD_TOOL
	tool.ToolTip = rod.Id
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("RodId", rod.Id)
	-- Segura pelo cabo com a vara apontando para frente e para cima
	tool.Grip = CFrame.new(0, -0.3, 0) * CFrame.Angles(math.rad(55), 0, 0)
	return tool
end

-- Vara voxel do frontend (Shared.Models.Rods.<id>): Handle = cabo (PrimaryPart), "Pole" com o
-- Attachment "RodTip", tudo já soldado ao Handle. nil se o módulo não existir ou vier incompleto.
local function buildVoxelRodTool(rod: Rods.Rod): Tool?
	local models = Shared:FindFirstChild("Models")
	local folder = models and models:FindFirstChild("Rods")
	local module = folder and folder:FindFirstChild(rod.Id)
	if not module or not module:IsA("ModuleScript") then
		return nil
	end
	-- Sem o trecho de linha pendurado na ponta: a linha do jogo é um Beam da RodTip até a isca
	local ok, model = pcall(function()
		return (require(module) :: any).build({ IncludeDropLine = false })
	end)
	if not ok or typeof(model) ~= "Instance" or not model:IsA("Model") then
		warn("[FishingService] modelo da vara falhou:", rod.Id, model)
		return nil
	end
	local handle = model:FindFirstChild("Handle")
	local pole = model:FindFirstChild("Pole", true)
	if not handle or not handle:IsA("BasePart") or not pole or not pole:FindFirstChild("RodTip") then
		warn("[FishingService] modelo da vara sem Handle/Pole/RodTip:", rod.Id)
		model:Destroy()
		return nil
	end
	local tool = newRodTool(rod)
	model:PivotTo(CFrame.new())
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.CastShadow = false
		end
	end
	for _, child in model:GetChildren() do
		child.Parent = tool
	end
	model:Destroy()
	return tool
end

-- Vara antiga em blocos (reserva se o modelo voxel não existir): cabo com faixas, molinete com manivela,
-- vara em 3 gomos que afinam, passadores e uma joia na ponta. O cabo é o Handle; a vara sobe no eixo Y.
local function buildLegacyRodTool(rod: Rods.Rod): Tool
	local tool = newRodTool(rod)

	local poleLength = 5 + math.min(rod.Order, 12) * 0.35
	local axis = CFrame.new()
	local darkAccent = rod.Accent:Lerp(Color3.new(0, 0, 0), 0.35)

	local grip = toolPart("Handle", Vector3.new(0.42, 1.4, 0.42), rod.Accent)
	grip.CFrame = axis
	grip.Parent = tool
	for i = -1, 1 do
		local wrap = toolPart("GripWrap", Vector3.new(0.48, 0.16, 0.48), darkAccent)
		wrap.CFrame = axis * CFrame.new(0, i * 0.42, 0)
		wrap.Parent = tool
	end
	local butt = toolPart("ButtCap", Vector3.new(0.52, 0.22, 0.52), darkAccent)
	butt.CFrame = axis * CFrame.new(0, -0.8, 0)
	butt.Parent = tool

	local reel =
		toolPart("Reel", Vector3.new(0.5, 0.55, 0.62), Color3.fromHex("#B0BEC5"), Enum.Material.Metal)
	reel.CFrame = axis * CFrame.new(0.42, 0.25, 0)
	reel.Parent = tool
	local crank =
		toolPart("Crank", Vector3.new(0.12, 0.12, 0.5), Color3.fromHex("#78909C"), Enum.Material.Metal)
	crank.CFrame = reel.CFrame * CFrame.new(0.3, 0, 0.2)
	crank.Parent = tool
	local knob = toolPart("Knob", Vector3.new(0.2, 0.2, 0.2), rod.Accent)
	knob.CFrame = crank.CFrame * CFrame.new(0.12, 0, 0.25)
	knob.Parent = tool

	-- Gomos da vara (o último se chama "Pole" e guarda o ponto de onde sai a linha)
	local widths = { 0.26, 0.2, 0.15 }
	local start = 0.7
	local segment = poleLength / #widths
	local pole: BasePart = grip
	for i, width in widths do
		local isLast = i == #widths
		local color = if i % 2 == 0 then rod.Color:Lerp(Color3.new(1, 1, 1), 0.18) else rod.Color
		local part = toolPart(
			if isLast then "Pole" else "PoleSegment",
			Vector3.new(width, segment + 0.05, width),
			color,
			if rod.Neon and i % 2 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		)
		part.CFrame = axis * CFrame.new(0, start + segment * (i - 0.5), 0)
		part.Parent = tool
		local joint = toolPart("Joint", Vector3.new(width + 0.1, 0.14, width + 0.1), darkAccent)
		joint.CFrame = axis * CFrame.new(0, start + segment * (i - 1), 0)
		joint.Parent = tool
		local guide =
			toolPart("Guide", Vector3.new(0.3, 0.06, 0.3), Color3.fromHex("#ECEFF1"), Enum.Material.Metal)
		guide.CFrame = axis * CFrame.new(width / 2 + 0.12, start + segment * (i - 0.3), 0)
		guide.Parent = tool
		pole = part
	end
	local tip = Instance.new("Attachment")
	tip.Name = "RodTip"
	tip.Position = Vector3.new(0, segment / 2, 0)
	tip.Parent = pole

	local gem = toolPart(
		"TipGem",
		Vector3.new(0.34, 0.34, 0.34),
		rod.Accent,
		if rod.Neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	)
	gem.CFrame = axis
		* CFrame.new(0, start + poleLength + 0.12, 0)
		* CFrame.Angles(0, math.rad(45), math.rad(45))
	gem.Parent = tool
	if rod.Neon then
		local light = Instance.new("PointLight")
		light.Color = rod.Accent
		light.Range = 8
		light.Brightness = 1.4
		light.Parent = gem
	end
	weldAll(tool, grip)
	return tool
end

local function buildRodTool(rod: Rods.Rod): Tool
	return buildVoxelRodTool(rod) or buildLegacyRodTool(rod)
end

-- Mapa do Mar enrolado em blocos: rolo de papel creme, pontas de madeira e uma fita vermelha.
local function buildScopeTool(): Tool
	local tool = Instance.new("Tool")
	tool.Name = SCOPE_TOOL
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
	local paper = Color3.fromHex("#F3E2B8")
	local wood = Color3.fromHex("#8D5A2B")
	local handle = toolPart("Handle", Vector3.new(0.6, 0.6, 2), paper)
	handle.CFrame = CFrame.new()
	handle.Parent = tool
	for _, z in { -1.08, 1.08 } do
		local cap = toolPart("Cap", Vector3.new(0.72, 0.72, 0.18), wood)
		cap.CFrame = CFrame.new(0, 0, z)
		cap.Parent = tool
	end
	local ribbon = toolPart("Ribbon", Vector3.new(0.66, 0.66, 0.16), Color3.fromHex("#E53935"))
	ribbon.CFrame = CFrame.new(0, 0, 0)
	ribbon.Parent = tool
	local edge = toolPart("Edge", Vector3.new(0.08, 0.5, 1.9), paper:Lerp(Color3.new(0, 0, 0), 0.12))
	edge.CFrame = CFrame.new(0.32, -0.1, 0)
	edge.Parent = tool
	weldAll(tool, handle)
	return tool
end

-- Dá (ou refaz) a vara e o Mapa do Mar na mochila, nessa ordem (hotbar 1 e 2). Se a vara estava na mão,
-- a nova vara já volta equipada.
local function giveTools(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack") or player:WaitForChild("Backpack", 5)
	local character = player.Character
	if not backpack or not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local held = character:FindFirstChildOfClass("Tool")
	local hadRodEquipped = held ~= nil and held.Name == ROD_TOOL
	local hadScopeEquipped = held ~= nil and held.Name == SCOPE_TOOL
	if humanoid and held then
		humanoid:UnequipTools()
	end
	for _, container in { backpack, character } do
		for _, child in container:GetChildren() do
			if child:IsA("Tool") and (child.Name == ROD_TOOL or child.Name == SCOPE_TOOL) then
				child:Destroy()
			end
		end
	end
	local data = DataService:Get(player)
	local rod = Rods.get(if data then data.EquippedRod else "") or Rods.get(Rods.DefaultId) :: Rods.Rod
	local rodTool = buildRodTool(rod)
	rodTool.Parent = backpack
	local scopeTool = buildScopeTool()
	scopeTool.Parent = backpack
	if humanoid and humanoid.Health > 0 then
		if hadRodEquipped then
			humanoid:EquipTool(rodTool)
		elseif hadScopeEquipped then
			humanoid:EquipTool(scopeTool)
		end
	end
end

-- Mapa do Mar: escolhe a área onde a isca deve cair ("" volta ao automático).
local function selectTargetZone(player: Player, zoneId: any)
	if typeof(zoneId) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	if zoneId ~= "" then
		local zone = Zones.get(zoneId)
		if not zone or Zones.List[zone.Order] ~= zone then -- só as áreas do mar (não o evento)
			return { ok = false, err = "Err_NotFound" }
		end
		if Formulas.playerPower(data) <= zone.MinDistance then
			return { ok = false, err = "SeaMap_Locked" }
		end
	end
	data.TargetZone = zoneId
	DataService:Replicate(player, "TargetZone")
	return { ok = true }
end

function FishingService:Init()
	RateLimiter:BindFunction("CastBait", castBait)
	RateLimiter:BindFunction("SelectTargetZone", selectTargetZone)

	local function setup(player: Player)
		player.CharacterAdded:Connect(function(character)
			-- A mochila é recriada a cada vida: espera ela existir e entrega as ferramentas
			character:WaitForChild("Humanoid", 10)
			task.wait()
			giveTools(player)
		end)
		if player.Character then
			task.spawn(giveTools, player)
		end
		-- Trocou de vara na loja: troca a ferramenta (mantém a hotbar 1 e 2)
		player:GetAttributeChangedSignal("RodId"):Connect(function()
			local character = player.Character
			local backpack = player:FindFirstChildOfClass("Backpack")
			local current = (character and character:FindFirstChild(ROD_TOOL))
				or (backpack and backpack:FindFirstChild(ROD_TOOL))
			if not current or current:GetAttribute("RodId") ~= player:GetAttribute("RodId") then
				giveTools(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		task.spawn(setup, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastCast[player] = nil
	end)
end

return FishingService
