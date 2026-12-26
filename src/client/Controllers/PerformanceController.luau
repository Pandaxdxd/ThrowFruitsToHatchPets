--!strict
-- Modo desempenho (Configurações): deixa o jogo leve para aparelhos fracos.
--   some o que é só enfeite (tag MapDetail: flores, capim, amuletos, lascas da rocha...)
--   sem sombras, mar com menos blocos
--   só as margens do canal perto da câmera ficam no mundo, com névoa escondendo o resto
-- Tudo acontece só no cliente e volta ao desligar.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared.Zones)

local DataController = require(script.Parent.DataController)
local WorldController = require(script.Parent.WorldController)

local PerformanceController = {}

local DETAIL_TAG = "MapDetail"
local ZONES_BEHIND, ZONES_AHEAD = 1, 2
local FOG_DENSITY = 0.42

local active = false
local hidden: { [Instance]: Instance } = {} -- o que saiu do mundo → de onde saiu
local savedDensity: { [Atmosphere]: number } = {}

local function hide(item: Instance)
	local parent = item.Parent
	if parent and not hidden[item] then
		hidden[item] = parent
		item.Parent = nil
	end
end

local function show(item: Instance)
	local parent = hidden[item]
	if parent then
		hidden[item] = nil
		item.Parent = parent
	end
end

local function zoneIndex(z: number): number
	local distance = Zones.DockTipZ - z
	for i = #Zones.List, 1, -1 do
		if distance >= Zones.List[i].MinDistance then
			return i
		end
	end
	return 1
end

local banks: { Instance } = {} -- uma pasta por área, na ordem do canal

local function updateBanks()
	local camera = Workspace.CurrentCamera
	local current = if camera then zoneIndex(camera.CFrame.Position.Z) else 1
	for i, bank in banks do
		if i >= current - ZONES_BEHIND and i <= current + ZONES_AHEAD then
			show(bank)
		else
			hide(bank)
		end
	end
end

local function apply(on: boolean)
	if on == active then
		return
	end
	active = on
	Lighting.GlobalShadows = not on
	WorldController:SetLightSea(on)
	if on then
		for _, item in CollectionService:GetTagged(DETAIL_TAG) do
			hide(item)
		end
		for _, item in Lighting:GetChildren() do
			if item:IsA("Atmosphere") then
				savedDensity[item] = item.Density
				item.Density = FOG_DENSITY
			end
		end
		updateBanks()
		task.spawn(function()
			while active do
				updateBanks()
				task.wait(0.25)
			end
		end)
	else
		for item in table.clone(hidden) do
			show(item)
		end
		for atmosphere, density in savedDensity do
			atmosphere.Density = density
		end
		table.clear(savedDensity)
	end
end

function PerformanceController:Start()
	local map = Workspace:WaitForChild("Map")
	local seaFolder = map:WaitForChild("Sea")
	for _, zone in Zones.List do
		local bank = seaFolder:FindFirstChild("Bank_" .. zone.Id)
		if bank then
			table.insert(banks, bank)
		end
	end
	CollectionService:GetInstanceAddedSignal(DETAIL_TAG):Connect(function(item)
		if active and not hidden[item] then
			hide(item)
		end
	end)
	DataController:WaitForData()
	local function refresh()
		apply(DataController:Get("Settings.Performance") == true)
	end
	refresh()
	DataController:OnChanged("Settings.Performance", refresh)
end

return PerformanceController
