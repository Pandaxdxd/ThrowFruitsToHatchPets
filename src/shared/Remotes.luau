--!strict
-- Cria (servidor) ou espera (cliente) a pasta ReplicatedStorage.Remotes e retorna as referências.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENT_NAMES = {
	"FishingState", -- S→C (todos) player, state ("cast"/"hooked"/"ended"), { fruitId, origin, target, flightTime }
	"HatchResult", -- S→C { characterId, uid, rarity, isNew, autoSold, soldFor, eggZoneId }
	"SpecialCatch", -- S→C resultado de HatchService:Give: toca a cinemática do Secreto/Divino
	"DataUpdated", -- S→C path, value (ou dados completos no join)
	"Notify", -- S→C { key, args, kind }
	"ServerAnnounce", -- S→C (todos) { key, args, rarity? }
}

local FUNCTION_NAMES = {
	"CastBait", -- clickServerTime, aim → { ok, meter, distance, meterLuck, rodLuck, dice, diceLuck, zoneId, origin, target, flightTime, hatch? }
	"BuyBait", -- fruitId: compra única, já equipa
	"SelectFruit", -- fruitId: equipa uma isca já comprada
	"SelectTargetZone", -- zoneId ou "": área do Mapa do Mar onde a isca deve cair ("" = automático)
	"BuyRod", -- rodId: compra e equipa
	"EquipRod", -- rodId
	"BuyUpgrade",
	"Equip",
	"Unequip",
	"EquipBest",
	"Sell",
	"SellBulk",
	"ToggleLock",
	"Rebirth",
	"SetSetting",
	"DevSimulatePurchase", -- só funciona no Studio (DevMode) para itens com ID 0
	"AdminAction", -- action, arg: painel de admin (o servidor confere a permissão)
}

local Events: { [string]: RemoteEvent } = {}
local Functions: { [string]: RemoteFunction } = {}

if RunService:IsServer() then
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in EVENT_NAMES do
		local remote = folder:FindFirstChild(name) :: RemoteEvent?
		if not remote then
			local created = Instance.new("RemoteEvent")
			created.Name = name
			created.Parent = folder
			remote = created
		end
		Events[name] = remote :: RemoteEvent
	end
	for _, name in FUNCTION_NAMES do
		local remote = folder:FindFirstChild(name) :: RemoteFunction?
		if not remote then
			local created = Instance.new("RemoteFunction")
			created.Name = name
			created.Parent = folder
			remote = created
		end
		Functions[name] = remote :: RemoteFunction
	end
else
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in EVENT_NAMES do
		Events[name] = folder:WaitForChild(name) :: RemoteEvent
	end
	for _, name in FUNCTION_NAMES do
		Functions[name] = folder:WaitForChild(name) :: RemoteFunction
	end
end

return {
	Events = Events,
	Functions = Functions,
}
