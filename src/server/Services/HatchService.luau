--!strict
-- Rolagem de raridade e entrega do personagem chocado.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared.Characters)
local Config = require(Shared.Config)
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
	-- defer: não dispara HatchResult; devolve o resultado para a cinemática do lançamento mostrar
	-- (o anúncio de Lendário/Mítico espera Config.HatchAnnounceDelay)
	defer: boolean?,
}

export type HatchPayload = {
	characterId: string,
	uid: string?,
	rarity: string,
	isNew: boolean,
	autoSold: boolean?,
	soldFor: number?,
	eggZoneId: string,
}

local rng = Random.new()
local forcedNext: { [Player]: string } = {} -- comando /next: raridade garantida na próxima pesca

-- (dev) A próxima pesca num mar que tenha essa raridade ("Secret" ou "Divine") traz ela.
function HatchService:ForceNext(player: Player, rarityId: string)
	forcedNext[player] = rarityId
end

-- Entrega um personagem específico (usado pela rolagem e pelo comando /hatch). Com defer, não dispara
-- HatchResult e devolve o resultado (a cinemática do lançamento mostra o ovo rachando).
function HatchService:Give(
	player: Player,
	characterId: string,
	eggZoneId: string?,
	defer: boolean?
): HatchPayload?
	local data = DataService:Get(player)
	local def = Characters.get(characterId)
	if not data or not def then
		return nil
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
	local payload: HatchPayload = {
		characterId = def.Id,
		uid = result.uid,
		rarity = rarity.Id,
		isNew = isNew,
		autoSold = result.autoSold,
		soldFor = result.soldFor,
		eggZoneId = eggZoneId or def.Zone,
	}
	if not defer then
		Remotes.Events.HatchResult:FireClient(player, payload)
	end

	if rarity.Order >= 5 then
		-- O anúncio vai só para os OUTROS jogadores: quem chocou já tem a revelação na tela, com o som
		-- do Lendário na hora em que o ovo quebra (o anúncio chegava antes disso e estragava a surpresa)
		task.delay(if defer then Config.HatchAnnounceDelay else 0, function()
			local announce = {
				key = "Announce_Hatch",
				args = { player.DisplayName, def.Name, { key = rarity.NameKey } },
				rarity = rarity.Id,
			}
			for _, other in Players:GetPlayers() do
				if other ~= player then
					Remotes.Events.ServerAnnounce:FireClient(other, announce)
				end
			end
		end)
	end
	HatchService.Hatched:Fire(player, def.Id)
	return payload
end

-- Rola um personagem do pool de uma zona. fruitLuck = sorte bruta (dados × força).
function HatchService:Roll(
	player: Player,
	poolZoneId: string,
	fruitLuck: number,
	options: RollOptions?
): HatchPayload?
	if not player.Parent or not Players:GetPlayerByUserId(player.UserId) then
		return nil
	end
	local data = DataService:Get(player)
	if not data then
		return nil
	end
	local opts: RollOptions = options or {}
	local pool = Characters.ByZone[poolZoneId]
	if not pool or #pool == 0 then
		return nil
	end

	local rarityIds = {}
	for _, def in pool do
		table.insert(rarityIds, def.Rarity)
	end

	local luck = Formulas.luckMultiplier(
		if fruitLuck == fruitLuck and fruitLuck > 0 then fruitLuck else 1,
		data.Upgrades.Luck or 0,
		MonetizationService:HasPass(player, "DoubleLuck")
	)
	-- Divino e Secreto primeiro; só depois a tabela normal
	local specialId = Formulas.rollSpecial(poolZoneId, luck, rng)
	local forced = forcedNext[player]
	if forced then
		if Characters.special(poolZoneId, forced) then
			forcedNext[player] = nil
			specialId = forced
		else
			DataService:Notify(
				player,
				"Dev_NextWaiting",
				{ { key = "Zone_" .. poolZoneId }, { key = Rarities.get(forced).NameKey } },
				"info"
			)
		end
	end
	local special = specialId and Characters.special(poolZoneId, specialId)
	if special then
		return HatchService:Give(player, special.Id, poolZoneId, opts.defer)
	end
	local rarityId = Formulas.rollRarity(Formulas.effectiveLuck(luck), rarityIds, rng)
	local def = Characters.findInZone(poolZoneId, rarityId) or pool[1]
	return HatchService:Give(player, def.Id, poolZoneId, opts.defer)
end

Players.PlayerRemoving:Connect(function(player)
	forcedNext[player] = nil
end)

return HatchService
