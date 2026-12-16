--!strict
-- Placar global de ovos chocados (OrderedDataStore) exibido num painel na praça.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Util.Format)

local DataService = require(script.Parent.DataService)
local MapService = require(script.Parent.MapService)

local LeaderboardService = {}

local LOCAL_REFRESH_SECONDS = 10

local store: OrderedDataStore? = nil
local storeWorking = true
local nameCache: { [number]: string } = {}

type Entry = { name: string, value: number }

local function nameFor(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		nameCache[userId] = player.DisplayName
		return player.DisplayName
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local result = if ok and type(name) == "string" then name else ("#" .. userId)
	nameCache[userId] = result
	return result
end

local function render(entries: { Entry }?)
	local gui = MapService:GetLeaderboardGui()
	if not gui then
		return
	end
	local loading = gui:FindFirstChild("Loading") :: TextLabel?
	for i = 1, 10 do
		local row = gui:FindFirstChild("Row" .. i) :: TextLabel?
		if row then
			local entry = entries and entries[i]
			row.Text = if entry
				then string.format("%d. %s  —  %s", i, entry.name, Format.short(entry.value))
				else ""
		end
	end
	if loading then
		loading.Visible = entries == nil or #entries == 0
	end
end

-- Placar com os jogadores do servidor (quando o DataStore não está disponível, ex.: Studio sem API).
local function localEntries(): { Entry }
	local entries = {}
	for _, player in DataService:GetLoadedPlayers() do
		local data = DataService:Get(player)
		if data then
			table.insert(entries, { name = player.DisplayName, value = data.TotalHatches })
		end
	end
	table.sort(entries, function(a, b)
		return a.value > b.value
	end)
	return entries
end

local function refreshGlobal(): boolean
	if not store then
		return false
	end
	for _, player in DataService:GetLoadedPlayers() do
		local data = DataService:Get(player)
		if data then
			local ok, err = pcall(function()
				(store :: OrderedDataStore):SetAsync(tostring(player.UserId), math.floor(data.TotalHatches))
			end)
			if not ok then
				warn("[LeaderboardService] Falha ao gravar: " .. tostring(err))
				return false
			end
		end
	end
	local ok, pages = pcall(function()
		return (store :: OrderedDataStore):GetSortedAsync(false, 10)
	end)
	if not ok or not pages then
		return false
	end
	local entries: { Entry } = {}
	for _, item in (pages :: DataStorePages):GetCurrentPage() do
		local userId = tonumber(item.key)
		if userId then
			table.insert(entries, { name = nameFor(userId), value = tonumber(item.value) or 0 })
		end
	end
	render(entries)
	return true
end

function LeaderboardService:Init()
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(Config.LeaderboardStoreName)
	end)
	if ok then
		store = result
	else
		storeWorking = false
	end
end

function LeaderboardService:Start()
	render(nil)
	task.wait(5)
	local lastGlobal = -math.huge
	while true do
		if storeWorking and os.clock() - lastGlobal >= Config.LeaderboardRefreshSeconds then
			lastGlobal = os.clock()
			storeWorking = refreshGlobal()
		end
		if not storeWorking then
			render(localEntries())
		end
		task.wait(LOCAL_REFRESH_SECONDS)
	end
end

return LeaderboardService
