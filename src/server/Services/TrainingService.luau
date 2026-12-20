--!strict
-- Treino de Força (Shared.Training): o dono de um cercado que fica em cima da plataforma do lago dele
-- ganha Força a cada segundo, sem clicar (AFK), até sair da plataforma. O prompt da placa do lago sobe o
-- nível (moedas), o que aumenta o ganho e troca o visual do lago (MapService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Training = require(Shared.Training)
local Format = require(Shared.Util.Format)

local DataService = require(script.Parent.DataService)
local MapService = require(script.Parent.MapService)
local PenService = require(script.Parent.PenService)
local RateLimiter = require(script.Parent.RateLimiter)
local ShopService = require(script.Parent.ShopService)

local TrainingService = {}

local ROD_TOOL = "FishingRod"
local connected: { [Model]: boolean } = {}

local function levelOf(data: any): number
	return math.clamp(math.floor(tonumber(data.TrainingLevel) or 1), 1, Training.MaxLevel)
end

-- Lago do cercado do jogador (e o índice do cercado).
local function pondOf(player: Player): (Model?, number?)
	local pen = PenService:GetPen(player)
	local index = pen and pen:GetAttribute("PenIndex")
	if typeof(index) ~= "number" then
		return nil, nil
	end
	return MapService:GetPond(index), index
end

-- O personagem está em pé em cima da plataforma de treino?
local function onPad(player: Player, pond: Model): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local pad = pond:FindFirstChild("TrainPad", true)
	if not root or not humanoid or humanoid.Health <= 0 or not pad or not pad:IsA("BasePart") then
		return false
	end
	local rel = pad.CFrame:PointToObjectSpace(root.Position)
	return math.abs(rel.X) <= pad.Size.X / 2 + 0.5
		and math.abs(rel.Z) <= pad.Size.Z / 2 + 0.5
		and rel.Y > 0
		and rel.Y < pad.Size.Y / 2 + 7
end

-- Põe a vara na mão ao começar (a vara equipada não muda o ganho, é só o visual de puxar o peixe).
local function equipRod(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	local rod = backpack and backpack:FindFirstChild(ROD_TOOL)
	if humanoid and rod and rod:IsA("Tool") then
		humanoid:EquipTool(rod)
	end
end

local function upgrade(player: Player, index: number)
	if not RateLimiter:Check(player, "TrainUpgrade", 2) then
		return
	end
	local pond, myIndex = pondOf(player)
	if not pond or myIndex ~= index then
		DataService:Notify(player, "Err_NotYourPen", nil, "error")
		return
	end
	local data = DataService:Get(player)
	if not data then
		return
	end
	local level = levelOf(data)
	local cost = Training.upgradeCost(level)
	if not cost then
		DataService:Notify(player, "Err_MaxLevel", nil, "error")
		return
	end
	if not DataService:SpendCoins(player, cost) then
		DataService:Notify(player, "Err_NotEnoughCoins", nil, "error")
		return
	end
	data.TrainingLevel = level + 1
	DataService:Replicate(player, "TrainingLevel")
	MapService:SetPondLevel(index, level + 1)
	DataService:Notify(
		player,
		"Ok_TrainUpgrade",
		{ level + 1, Format.short(Training.playerGain(data)) },
		"success"
	)
end

-- Liga o prompt da placa de um lago (o lago é refeito a cada nível, então liga de novo quando muda).
local function hookPrompt(pond: Model, index: number)
	if connected[pond] then
		return
	end
	connected[pond] = true
	local prompt = pond:FindFirstChild("TrainPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Triggered:Connect(function(player)
			upgrade(player, index)
		end)
	end
	pond.Destroying:Connect(function()
		connected[pond] = nil
	end)
end

-- Atributos que o cliente usa para os textos da placa e do prompt (só o dono vê o prompt).
local function syncPond(index: number, owner: Player?)
	local pond = MapService:GetPond(index)
	if not pond then
		return
	end
	local data = owner and DataService:Get(owner)
	local level = if data then levelOf(data) else 1
	MapService:SetPondLevel(index, level)
	pond = MapService:GetPond(index) :: Model
	hookPrompt(pond, index)
	pond:SetAttribute("OwnerId", if owner then owner.UserId else 0)
	pond:SetAttribute("Gain", if data then Training.playerGain(data) else Training.gain(1))
	pond:SetAttribute("UpgradeCost", Training.upgradeCost(level) or -1)
end

local function tick()
	local seen: { [number]: Player } = {}
	for _, player in Players:GetPlayers() do
		local data = DataService:Get(player)
		local pond, index = pondOf(player)
		if not data or not pond or not index then
			player:SetAttribute("Training", nil)
			continue
		end
		seen[index] = player
		if onPad(player, pond) then
			if not player:GetAttribute("Training") then
				player:SetAttribute("Training", true)
				player:SetAttribute("TrainingPond", index)
				equipRod(player)
			end
			data.Strength = (tonumber(data.Strength) or 0) + Training.playerGain(data)
			DataService:Replicate(player, "Strength")
			ShopService:PublishPower(player)
		elseif player:GetAttribute("Training") then
			player:SetAttribute("Training", nil)
		end
	end
	for _, pen in MapService:GetPens() do
		local index = pen:GetAttribute("PenIndex")
		if typeof(index) == "number" then
			syncPond(index, seen[index])
		end
	end
end

function TrainingService:Init()
	task.spawn(function()
		while true do
			task.wait(Training.TickSeconds)
			local ok, err = pcall(tick)
			if not ok then
				warn("[TrainingService]", err)
			end
		end
	end)
end

return TrainingService
