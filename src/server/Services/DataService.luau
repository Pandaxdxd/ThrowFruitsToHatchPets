--!strict
-- Carrega, salva e replica os dados do jogador. Servidor é a autoridade de todos os dados.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Util.Format)
local Remotes = require(Shared.Remotes)
local Signal = require(Shared.Util.Signal)

local DataService = {
	Loaded = Signal.new(), -- (player, data)
	Removing = Signal.new(), -- (player, data)
}

local TEMPLATE = {
	Version = 1,
	Coins = 0,
	TotalHatches = 0,
	Rebirths = 0,
	OwnedBaits = { apple = true }, -- iscas compradas (infinitas)
	SelectedFruit = "apple",
	TargetZone = "", -- área escolhida no Mapa do Mar ("" = automático: a mais longe que a força alcança)
	OwnedRods = { wooden = true },
	EquippedRod = "wooden",
	Strength = 0, -- Força treinada no lago (decide o alcance do lançamento; o Rebirth não zera)
	TrainingLevel = 1, -- nível do lago de treino (Shared.Training)
	Upgrades = { Luck = 0, TeamSlots = 0, Backpack = 0, TrainBoost = 0 },
	UnlockedZones = { sakura = true }, -- áreas do mar já pescadas (escala a renda do evento)
	Inventory = {}, -- lista de { uid, id, locked }
	Equipped = {}, -- lista de uids
	Index = {}, -- { [characterId] = true }
	Settings = {
		Music = true,
		SFX = true,
		Animations = true,
		Language = "auto",
		AutoThrow = false,
		Performance = false,
	},
	ProcessedReceipts = {}, -- { [purchaseId] = os.time() }, só os últimos 50
	FirstJoin = 0,
}

-- Campos que são listas (não devem ser reconciliados chave a chave)
local ARRAY_FIELDS = { Inventory = true, Equipped = true }

local MAX_LOAD_ATTEMPTS = 5
local MAX_LOCK_RETRIES = 3
local LOCK_TIMEOUT = 300
local MAX_RECEIPTS = 50

local profiles: { [Player]: any } = {}
local saving: { [Player]: boolean } = {}
local store: DataStore? = nil
local useMemory = false
local memoryStore: { [number]: any } = {}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Preenche campos faltando a partir do template (sem apagar o que já existe).
local function reconcile(data: any, template: any)
	for key, value in template do
		if data[key] == nil then
			data[key] = deepCopy(value)
		elseif type(value) == "table" and type(data[key]) == "table" and not ARRAY_FIELDS[key] then
			reconcile(data[key], value)
		end
	end
end

local function migrate(data: any)
	local version = tonumber(data.Version) or 0
	if version < 1 then
		-- v0 → v1: nada a converter ainda; a reconciliação cuida dos campos novos.
		version = 1
	end
	data.Version = version
end

local function keyFor(player: Player): string
	return "Player_" .. player.UserId
end

local function isAccessError(message: string): boolean
	local lower = string.lower(message)
	return string.find(lower, "studio") ~= nil
		or string.find(lower, "api services") ~= nil
		or string.find(lower, "403") ~= nil
		or string.find(lower, "not allowed") ~= nil
		or string.find(lower, "publish") ~= nil
end

local function enableMemoryMode()
	if not useMemory then
		useMemory = true
		warn("[DataService] DataStore indisponível no Studio — usando dados temporários")
	end
end

local function loadFromStore(player: Player): any?
	if useMemory or not store then
		local existing = memoryStore[player.UserId]
		return if existing then deepCopy(existing) else deepCopy(TEMPLATE)
	end

	local key = keyFor(player)
	local lockRetries = 0
	local attempt = 0
	while attempt < MAX_LOAD_ATTEMPTS do
		attempt += 1
		local lockedByOther = false
		local loaded: any = nil
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(key, function(old: any)
				if
					type(old) == "table"
					and type(old.SessionLock) == "table"
					and old.SessionLock.jobId ~= game.JobId
					and os.time() - (tonumber(old.SessionLock.time) or 0) < LOCK_TIMEOUT
					and lockRetries < MAX_LOCK_RETRIES
				then
					lockedByOther = true
					return nil
				end
				local data = if type(old) == "table" then old else deepCopy(TEMPLATE)
				data.SessionLock = { jobId = game.JobId, time = os.time() }
				loaded = data
				return data, { player.UserId }
			end)
		end)
		if ok then
			if lockedByOther then
				-- Outra sessão ainda segura o registro: espera e tenta de novo (até 3x, depois assume)
				lockRetries += 1
				attempt -= 1
				task.wait(5)
			elseif loaded then
				return loaded
			end
		else
			local message = tostring(err)
			if RunService:IsStudio() and isAccessError(message) then
				enableMemoryMode()
				return deepCopy(TEMPLATE)
			end
			warn(
				string.format(
					"[DataService] Falha ao carregar %s (tentativa %d): %s",
					player.Name,
					attempt,
					message
				)
			)
			if attempt < MAX_LOAD_ATTEMPTS then
				task.wait(2 ^ (attempt - 1)) -- 1, 2, 4, 8 s
			end
		end
		if not player.Parent then
			return nil
		end
	end
	return nil
end

local function saveToStore(player: Player, data: any, release: boolean): boolean
	if useMemory or not store then
		memoryStore[player.UserId] = deepCopy(data)
		return true
	end
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(keyFor(player), function(old: any)
			if
				type(old) == "table"
				and type(old.SessionLock) == "table"
				and old.SessionLock.jobId ~= game.JobId
				and os.time() - (tonumber(old.SessionLock.time) or 0) < LOCK_TIMEOUT
			then
				-- Outra sessão assumiu o registro: não sobrescrever
				return nil
			end
			local copy = table.clone(data)
			copy.SessionLock = if release then nil else { jobId = game.JobId, time = os.time() }
			return copy, { player.UserId }
		end)
	end)
	if not ok then
		warn(string.format("[DataService] Falha ao salvar %s: %s", player.Name, tostring(err)))
	end
	return ok
end

local function sanitizedCopy(data: any): any
	local copy = deepCopy(data)
	copy.SessionLock = nil
	copy.ProcessedReceipts = nil
	return copy
end

local function setupLeaderstats(player: Player, data: any)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local coins = Instance.new("StringValue")
	coins.Name = "Moedas"
	coins.Value = Format.short(data.Coins)
	coins.Parent = folder
	local hatches = Instance.new("IntValue")
	hatches.Name = "Chocados"
	hatches.Value = data.TotalHatches
	hatches.Parent = folder
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Value = data.Rebirths
	rebirths.Parent = folder
	folder.Parent = player
end

function DataService:UpdateLeaderstats(player: Player)
	local data = profiles[player]
	local folder = player:FindFirstChild("leaderstats")
	if not data or not folder then
		return
	end
	local coins = folder:FindFirstChild("Moedas") :: StringValue?
	local hatches = folder:FindFirstChild("Chocados") :: IntValue?
	local rebirths = folder:FindFirstChild("Rebirths") :: IntValue?
	if coins then
		coins.Value = Format.short(data.Coins)
	end
	if hatches then
		hatches.Value = data.TotalHatches
	end
	if rebirths then
		rebirths.Value = data.Rebirths
	end
end

function DataService:Get(player: Player): any?
	return profiles[player]
end

function DataService:IsLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

function DataService:GetLoadedPlayers(): { Player }
	local list = {}
	for player in profiles do
		table.insert(list, player)
	end
	return list
end

-- Lê um valor por caminho "A.B.C".
function DataService:GetPath(player: Player, path: string): any
	local node = profiles[player]
	for _, part in string.split(path, ".") do
		if type(node) ~= "table" then
			return nil
		end
		node = node[part]
	end
	return node
end

-- Envia ao cliente o valor atual de um caminho.
function DataService:Replicate(player: Player, path: string)
	if not profiles[player] then
		return
	end
	local value = DataService:GetPath(player, path)
	Remotes.Events.DataUpdated:FireClient(player, path, deepCopy(value))
	local root = string.split(path, ".")[1]
	if root == "Coins" or root == "TotalHatches" or root == "Rebirths" then
		DataService:UpdateLeaderstats(player)
	end
end

-- Define um valor por caminho e replica.
function DataService:Set(player: Player, path: string, value: any)
	local data = profiles[player]
	if not data then
		return
	end
	local parts = string.split(path, ".")
	local node = data
	for i = 1, #parts - 1 do
		local nextNode = node[parts[i]]
		if type(nextNode) ~= "table" then
			nextNode = {}
			node[parts[i]] = nextNode
		end
		node = nextNode
	end
	node[parts[#parts]] = value
	DataService:Replicate(player, path)
end

function DataService:AddCoins(player: Player, amount: number)
	local data = profiles[player]
	if not data or amount ~= amount then
		return
	end
	data.Coins = math.max(0, data.Coins + amount)
	DataService:Replicate(player, "Coins")
end

-- Debita se houver saldo. Retorna true se debitou.
function DataService:SpendCoins(player: Player, amount: number): boolean
	local data = profiles[player]
	if not data or amount ~= amount or amount < 0 or data.Coins < amount then
		return false
	end
	data.Coins -= amount
	DataService:Replicate(player, "Coins")
	return true
end

function DataService:SendAll(player: Player)
	local data = profiles[player]
	if data then
		Remotes.Events.DataUpdated:FireClient(player, nil, sanitizedCopy(data))
		DataService:UpdateLeaderstats(player)
	end
end

function DataService:Notify(player: Player, key: string, args: { any }?, kind: string?)
	Remotes.Events.Notify:FireClient(player, { key = key, args = args or {}, kind = kind or "info" })
end

function DataService:SaveNow(player: Player): boolean
	local data = profiles[player]
	if not data then
		return false
	end
	return saveToStore(player, data, false)
end

-- Recibos processados (idempotência do ProcessReceipt)
function DataService:HasReceipt(player: Player, purchaseId: string): boolean
	local data = profiles[player]
	return data ~= nil and data.ProcessedReceipts[purchaseId] ~= nil
end

function DataService:MarkReceipt(player: Player, purchaseId: string)
	local data = profiles[player]
	if not data then
		return
	end
	data.ProcessedReceipts[purchaseId] = os.time()
	local entries = {}
	for id, time in data.ProcessedReceipts do
		table.insert(entries, { id = id, time = time })
	end
	if #entries > MAX_RECEIPTS then
		table.sort(entries, function(a, b)
			return a.time > b.time
		end)
		for i = MAX_RECEIPTS + 1, #entries do
			data.ProcessedReceipts[entries[i].id] = nil
		end
	end
end

-- Reseta os dados do jogador (comando de dev).
function DataService:Reset(player: Player)
	if not profiles[player] then
		return
	end
	local fresh = deepCopy(TEMPLATE)
	fresh.FirstJoin = os.time()
	profiles[player] = fresh
	DataService:SendAll(player)
	DataService.Loaded:Fire(player, fresh)
end

local function onPlayerAdded(player: Player)
	local data = loadFromStore(player)
	if not player.Parent then
		if data and not useMemory then
			saveToStore(player, data, true)
		end
		return
	end
	if not data then
		player:Kick(
			"Não conseguimos carregar seus dados. Tente entrar de novo em instantes.\nWe couldn't load your data. Please rejoin in a moment."
		)
		return
	end
	data.SessionLock = nil
	reconcile(data, TEMPLATE)
	migrate(data)
	if data.FirstJoin == 0 then
		data.FirstJoin = os.time()
	end
	profiles[player] = data
	setupLeaderstats(player, data)
	DataService:SendAll(player)
	DataService.Loaded:Fire(player, data)
end

local function onPlayerRemoving(player: Player)
	local data = profiles[player]
	if not data or saving[player] then
		return
	end
	saving[player] = true
	DataService.Removing:Fire(player, data)
	saveToStore(player, data, true)
	profiles[player] = nil
	saving[player] = nil
end

function DataService:Init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		if RunService:IsStudio() then
			enableMemoryMode()
		else
			warn("[DataService] Não foi possível abrir o DataStore: " .. tostring(result))
		end
	end
end

function DataService:Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Autosave
	task.spawn(function()
		while true do
			task.wait(Config.AutosaveSeconds)
			for player, data in profiles do
				if not saving[player] then
					task.spawn(saveToStore, player, data, false)
				end
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player, data in profiles do
			if not saving[player] then
				pending += 1
				task.spawn(function()
					saveToStore(player, data, true)
					pending -= 1
				end)
			end
		end
		local started = os.clock()
		while pending > 0 and os.clock() - started < 25 do
			task.wait(0.1)
		end
	end)
end

return DataService
