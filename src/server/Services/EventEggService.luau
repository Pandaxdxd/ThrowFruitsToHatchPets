--!strict
-- Ovo Celestial: aparece no mar perto das docas a cada intervalo; cada captura conta, top 3 garantem Épico+.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local EggFactory = require(Shared.Factories.EggFactory)
local Format = require(Shared.Util.Format)
local Remotes = require(Shared.Remotes)
local Zones = require(Shared.Zones)

local EggService = require(script.Parent.EggService)
local HatchService = require(script.Parent.HatchService)
local MapService = require(script.Parent.MapService)

local EventEggService = {}

local EVENT_SCALE = 3

local activeEgg: EggService.EggState? = nil
local nextAt = 0
local warned = false

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function announce(key: string, args: { any }?)
	Remotes.Events.ServerAnnounce:FireAllClients({ key = key, args = args or {}, rarity = "Event" })
end

local function sortedContributors(
	state: EggService.EggState
): { { player: Player, feed: number, luckWeighted: number } }
	local list = {}
	for player, contribution in state.Contributions do
		if player.Parent then
			table.insert(
				list,
				{ player = player, feed = contribution.feed, luckWeighted = contribution.luckWeighted }
			)
		end
	end
	table.sort(list, function(a, b)
		return a.feed > b.feed
	end)
	return list
end

local function updateTop(state: EggService.EggState)
	local list = sortedContributors(state)
	local lines = { "TOP 3" }
	for i = 1, math.min(3, #list) do
		table.insert(
			lines,
			string.format("%d. %s — %s", i, list[i].player.DisplayName, Format.short(list[i].feed))
		)
	end
	EggFactory.setTopList(state.Model, table.concat(lines, "\n"))
end

local function onHatch(state: EggState)
	activeEgg = nil
	Workspace:SetAttribute("EventEggActiveUntil", 0)
	announce("Event_Hatched")
	local list = sortedContributors(state)
	for index, entry in list do
		local avgLuck = if entry.feed > 0 then entry.luckWeighted / entry.feed else 1
		-- Top 3: rolagem garantida Épico ou melhor
		if index <= Config.EventEggTopGuaranteedCount then
			task.spawn(function()
				HatchService:Roll(
					entry.player,
					Zones.Event.Id,
					avgLuck,
					{ isEvent = true, guaranteedEpic = true }
				)
			end)
		end
		-- Todos com >= 1%: rolagem normal no pool do evento com sorte x3
		if entry.feed / state.FeedRequired >= Config.EventEggMinShare then
			task.spawn(function()
				HatchService:Roll(entry.player, Zones.Event.Id, avgLuck, { isEvent = true })
			end)
		end
	end
end

type EggState = EggService.EggState

function EventEggService:SpawnEgg()
	if activeEgg then
		return
	end
	warned = false
	nextAt = now() + Config.EventEggIntervalSeconds
	Workspace:SetAttribute("EventEggAt", nextAt)

	local required = Config.EventCatchesPerPlayer * math.max(1, #Players:GetPlayers())
	local state = EggService:CreateEgg(Zones.Event.Id, MapService:GetEventPosition(), {
		scale = EVENT_SCALE,
		feedRequired = required,
		isEvent = true,
		onHatch = onHatch,
		onFed = updateTop,
	})
	activeEgg = state
	updateTop(state)
	Workspace:SetAttribute("EventEggActiveUntil", now() + Config.EventEggDurationSeconds)
	announce("Event_Spawned")

	task.delay(Config.EventEggDurationSeconds, function()
		if activeEgg == state and state.Active then
			activeEgg = nil
			Workspace:SetAttribute("EventEggActiveUntil", 0)
			EggService:RemoveEgg(state, true)
			announce("Event_FlewAway")
		end
	end)
end

function EventEggService:GetActiveEgg(): EggState?
	return activeEgg
end

-- Comando /event: força o ovo agora.
function EventEggService:Force()
	EventEggService:SpawnEgg()
end

function EventEggService:Start()
	nextAt = now() + Config.EventEggIntervalSeconds
	Workspace:SetAttribute("EventEggAt", nextAt)
	Workspace:SetAttribute("EventEggActiveUntil", 0)
	while true do
		task.wait(1)
		if not activeEgg then
			local t = now()
			if not warned and t >= nextAt - Config.EventEggWarningSeconds then
				warned = true
				announce("Event_Incoming", { Config.EventEggWarningSeconds })
			end
			if t >= nextAt then
				EventEggService:SpawnEgg()
			end
		end
	end
end

return EventEggService
