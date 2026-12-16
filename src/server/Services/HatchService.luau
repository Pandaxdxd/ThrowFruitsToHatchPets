--!strict
-- Rolagem de raridade e entrega do personagem chocado.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared.Characters)
local Formulas = require(Shared.Formulas)
local Rarities = require(Shared.Rarities)
local Remotes = require(Shared.Remotes)
local Signal = require(Shared.Util.Signal)

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local MonetizationService = require(script.Parent.MonetizationService)

local HatchService = {
	Hatched = Signal.new(), -- (player, characterId)
}

export type RollOptions = {
	isEvent: boolean?,
	guaranteedEpic: boolean?,
}

local rng = Random.new()

-- Entrega um personagem específico (usado pela rolagem e pelo comando /hatch).
function HatchService:Give(player: Player, characterId: string, eggZoneId: string?): boolean
	local data = DataService:Get(player)
	local def = Characters.get(characterId)
	if not data or not def then
		return false
	end
	local rarity = Rarities.get(def.Rarity)

	local isNew = not data.Index[def.Id]
	if isNew then
		data.Index[def.Id] = true
		DataService:Replicate(player, "Index")
	end
	data.TotalHatches += 1
	DataService:Replicate(player, "TotalHatches")

	local result = InventoryService:AddCharacter(player, def.Id)
	Remotes.Events.HatchResult:FireClient(player, {
		characterId = def.Id,
		uid = result.uid,
		rarity = rarity.Id,
		isNew = isNew,
		autoSold = result.autoSold,
		soldFor = result.soldFor,
		eggZoneId = eggZoneId or def.Zone,
	})

	if rarity.Order >= 5 then
		Remotes.Events.ServerAnnounce:FireAllClients({
			key = "Announce_Hatch",
			args = { player.DisplayName, def.Name, { key = rarity.NameKey } },
			rarity = rarity.Id,
		})
	end
	HatchService.Hatched:Fire(player, def.Id)
	return true
end

-- Rola um personagem do pool de uma zona. fruitLuck = média ponderada da sorte das frutas usadas.
function HatchService:Roll(
	player: Player,
	poolZoneId: string,
	fruitLuck: number,
	options: RollOptions?
): boolean
	if not player.Parent or not Players:GetPlayerByUserId(player.UserId) then
		return false
	end
	local data = DataService:Get(player)
	if not data then
		return false
	end
	local opts: RollOptions = options or {}
	local pool = Characters.ByZone[poolZoneId]
	if not pool or #pool == 0 then
		return false
	end

	local rarityIds = {}
	for _, def in pool do
		local order = Rarities.order(def.Rarity)
		if not opts.guaranteedEpic or order >= 4 then
			table.insert(rarityIds, def.Rarity)
		end
	end

	local luck = Formulas.luckMultiplier(
		if fruitLuck == fruitLuck and fruitLuck > 0 then fruitLuck else 1,
		data.Upgrades.Luck or 0,
		MonetizationService:HasPass(player, "DoubleLuck"),
		opts.isEvent == true
	)
	local rarityId = Formulas.rollRarity(luck, rarityIds, rng)
	local def = Characters.findInZone(poolZoneId, rarityId) or pool[1]
	return HatchService:Give(player, def.Id, poolZoneId)
end

return HatchService
