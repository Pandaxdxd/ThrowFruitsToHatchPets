--!strict
-- Áreas do mar. Não há portões nem preço: a área é alcançada pela força da vara. Quando o jogador pesca
-- numa área pela primeira vez, ela fica marcada como descoberta (usado na renda dos personagens do evento).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Zones = require(Shared.Zones)

local DataService = require(script.Parent.DataService)

local ZoneService = {}

function ZoneService:MaxZoneOrder(player: Player): number
	local data = DataService:Get(player)
	return if data then Formulas.maxZoneOrder(data.UnlockedZones) else 1
end

function ZoneService:Discover(player: Player, zoneId: string)
	local data = DataService:Get(player)
	local zone = Zones.get(zoneId)
	if not data or not zone or zone.Id == Zones.Event.Id or data.UnlockedZones[zone.Id] then
		return
	end
	data.UnlockedZones[zone.Id] = true
	DataService:Replicate(player, "UnlockedZones")
	DataService:Notify(player, "Ok_ZoneDiscovered", { { key = zone.NameKey } }, "rare")
end

return ZoneService
