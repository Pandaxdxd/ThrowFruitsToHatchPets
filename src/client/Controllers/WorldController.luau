--!strict
-- Textos do mundo no idioma do jogador (lojas, placas das áreas do mar, nomes dos ovos, placar, cercados)
-- e os prompts das lojas (iscas e varas) que abrem as janelas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Localization = require(Shared.Localization)
local Signal = require(Shared.Util.Signal)
local Training = require(Shared.Training)
local Zones = require(Shared.Zones)

local DataController = require(script.Parent.DataController)

local WorldController = {
	ShopRequested = Signal.new(),
	RodsRequested = Signal.new(),
}

local T = Localization.T
local player = Players.LocalPlayer

local function setSignText(sign: Instance, text: string)
	for _, gui in sign:GetChildren() do
		if gui:IsA("SurfaceGui") then
			local label = gui:FindFirstChild("Text") :: TextLabel?
			if label then
				label.Text = text
			end
		end
	end
end

local function strength(): number
	return tonumber(player:GetAttribute("Strength")) or 0
end

local function localizeEgg(egg: Instance)
	if not egg:IsA("Model") then
		return
	end
	local key = egg:GetAttribute("EggNameKey")
	local shell = egg.PrimaryPart or egg:FindFirstChild("Shell")
	local info = shell and shell:FindFirstChild("Info")
	local label = info and info:FindFirstChild("EggName") :: TextLabel?
	if label and typeof(key) == "string" then
		local zone = Zones.get(tostring(egg:GetAttribute("ZoneId")))
		local need = if zone then Training.required(zone) else 0
		local tooFar = need > strength()
		label.Text = (if tooFar then T("Egg_NeedPower", { Format.short(need) }) .. " " else "") .. T(key)
	end
end

local function refreshEggs()
	local eggs = Workspace:FindFirstChild("Eggs")
	if eggs then
		for _, egg in eggs:GetChildren() do
			localizeEgg(egg)
		end
	end
end

local function standPrompt(
	stand: Instance?,
	promptName: string,
	actionKey: string,
	objectKey: string,
	signKey: string
)
	if not stand then
		return
	end
	local counter = stand:FindFirstChild("Counter")
	local prompt = counter and counter:FindFirstChild(promptName) :: ProximityPrompt?
	if prompt then
		prompt.ActionText = T(actionKey)
		prompt.ObjectText = T(objectKey)
	end
	local sign = stand:FindFirstChild("StandSign")
	if sign then
		setSignText(sign, T(signKey))
	end
end

local function refreshTexts()
	local map = Workspace:FindFirstChild("Map")
	if not map then
		return
	end
	local plaza = map:FindFirstChild("Plaza")
	if plaza then
		standPrompt(
			plaza:FindFirstChild("FruitStand"),
			"FruitStandPrompt",
			"Stand_Prompt",
			"Stand_Object",
			"Stand_Sign"
		)
		standPrompt(
			plaza:FindFirstChild("RodStand"),
			"RodStandPrompt",
			"RodStand_Prompt",
			"RodStand_Object",
			"RodStand_Sign"
		)
		local board = plaza:FindFirstChild("LeaderboardBoard", true)
		local gui = board and board:FindFirstChild("LeaderboardGui")
		if gui then
			local title = gui:FindFirstChild("Title") :: TextLabel?
			local loading = gui:FindFirstChild("Loading") :: TextLabel?
			if title then
				title.Text = T("Leaderboard_Title")
			end
			if loading then
				loading.Text = T("Leaderboard_Loading")
			end
		end
	end
	-- Placas das áreas no mar: nome + força necessária (vermelho se ainda não alcança)
	local sea = map:FindFirstChild("Sea")
	if sea then
		for _, descendant in sea:GetDescendants() do
			if descendant:IsA("SurfaceGui") then
				local key = descendant:GetAttribute("ZoneNameKey")
				local need = descendant:GetAttribute("RequiredStrength")
				local label = descendant:FindFirstChild("Text") :: TextLabel?
				if typeof(key) == "string" and typeof(need) == "number" and label then
					label.Text = T("Sea_Sign", { T(key), Format.short(need) })
					label.TextColor3 = if need >= strength()
						then Color3.fromHex("#FF6B6B")
						else Color3.fromHex("#B9FFB0")
				end
			end
		end
	end
	-- Lagos de treino: placa com o nível e o ganho; prompt de melhorar só para o dono
	local ponds = map:FindFirstChild("Ponds")
	if ponds then
		for _, pond in ponds:GetChildren() do
			local level = tonumber(pond:GetAttribute("Level")) or 1
			local gain = tonumber(pond:GetAttribute("Gain")) or 1
			local cost = tonumber(pond:GetAttribute("UpgradeCost")) or -1
			local sign = pond:FindFirstChild("PondSign", true)
			if sign then
				setSignText(sign, T("Train_Sign", { level, Format.short(gain) }))
			end
			local prompt = sign and sign:FindFirstChild("TrainPrompt") :: ProximityPrompt?
			if prompt then
				prompt.ActionText = if cost >= 0
					then T("Train_Prompt", { Format.short(cost) })
					else T("Train_Max")
				prompt.ObjectText = T("Train_Object", { level })
				prompt.Enabled = pond:GetAttribute("OwnerId") == player.UserId and cost >= 0
			end
		end
	end
	-- Prompts de expandir cercado
	local pens = map:FindFirstChild("Pens")
	if pens then
		for _, pen in pens:GetChildren() do
			local sign = pen:FindFirstChild("PenSign")
			local prompt = sign and sign:FindFirstChild("ExpandPrompt") :: ProximityPrompt?
			local cost = pen:GetAttribute("ExpandCost")
			if prompt and typeof(cost) == "number" then
				prompt.ActionText = T("Pen_Prompt", { Format.short(cost) })
				prompt.ObjectText = T("Pen_Object")
				-- Só o dono vê o prompt de expandir
				local owner = pen:GetAttribute("OwnerId")
				prompt.Enabled = owner == player.UserId and cost > 0
			end
		end
	end
	refreshEggs()
end

function WorldController:RefreshTexts()
	refreshTexts()
end

local function connectPrompt(stand: Instance, promptName: string, signal: any)
	local counter = stand:WaitForChild("Counter")
	local prompt = counter:WaitForChild(promptName) :: ProximityPrompt
	prompt.Triggered:Connect(function()
		signal:Fire()
	end)
end

-- Mar voxel. light = modo desempenho: menos blocos e menos atualizações por segundo.
local sea: any = nil
function WorldController:SetLightSea(light: boolean)
	local ok, result = pcall(function()
		local VoxelSea = require(script.Parent.Parent.Visual.VoxelSea) :: any
		return VoxelSea.Create({
			CanalHalfWidth = Zones.CanalHalfWidth,
			UpdateRate = if light then 10 else nil,
			RowCount = if light then 26 else nil,
		})
	end)
	if not ok then
		warn("[WorldController] VoxelSea falhou:", result)
		return
	end
	if sea then
		sea.Destroy()
	end
	sea = result
end

function WorldController:Start()
	local map = Workspace:WaitForChild("Map")
	-- Mar voxel do frontend: só no mapa novo (lá a água do Terrain fica invisível, só para a física)
	if map:GetAttribute("VoxelSea") then
		WorldController:SetLightSea(false)
	end
	-- Água e monumentos animados dos lagos de treino (efeito do frontend; acompanha os upgrades sozinho)
	task.spawn(function()
		if map:FindFirstChild("Ponds") or map:WaitForChild("Ponds", 10) then
			local ok, err = pcall(function()
				local TrainingPondVFX = require(script.Parent.Parent.Visual.TrainingPondVFX) :: any
				TrainingPondVFX.Create()
			end)
			if not ok then
				warn("[WorldController] TrainingPondVFX falhou:", err)
			end
		end
	end)
	DataController:WaitForData()
	refreshTexts()

	DataController.LanguageChanged:Connect(refreshTexts)
	-- A Força sobe a cada segundo no treino: só refaz os textos quando ela passa de uma área
	local function reachedZones(): number
		local count = 0
		for _, zone in Zones.List do
			if Training.required(zone) < strength() then
				count += 1
			end
		end
		return count
	end
	local reached = reachedZones()
	player:GetAttributeChangedSignal("Strength"):Connect(function()
		local now = reachedZones()
		if now ~= reached then
			reached = now
			refreshTexts()
		end
	end)
	-- lagos são refeitos quando sobem de nível e mudam de dono
	local ponds = map:WaitForChild("Ponds", 10)
	if ponds then
		ponds.ChildAdded:Connect(function()
			task.defer(refreshTexts)
		end)
		for _, pond in ponds:GetChildren() do
			pond.AttributeChanged:Connect(refreshTexts)
		end
		ponds.ChildAdded:Connect(function(pond)
			pond.AttributeChanged:Connect(refreshTexts)
		end)
	end

	local eggs = Workspace:WaitForChild("Eggs")
	eggs.ChildAdded:Connect(function(child)
		task.defer(localizeEgg, child)
	end)

	local plaza = map:WaitForChild("Plaza")
	task.spawn(
		connectPrompt,
		plaza:WaitForChild("FruitStand"),
		"FruitStandPrompt",
		WorldController.ShopRequested
	)
	task.spawn(connectPrompt, plaza:WaitForChild("RodStand"), "RodStandPrompt", WorldController.RodsRequested)

	-- Placas e prompts podem chegar depois (streaming); cercados mudam de dono
	map.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("SurfaceGui") or descendant:IsA("ProximityPrompt") then
			task.defer(refreshTexts)
		end
	end)
	local pens = map:WaitForChild("Pens")
	for _, pen in pens:GetChildren() do
		pen:GetAttributeChangedSignal("ExpandCost"):Connect(refreshTexts)
		pen:GetAttributeChangedSignal("OwnerId"):Connect(refreshTexts)
	end
end

return WorldController
