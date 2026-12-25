--!strict
-- Todas as fórmulas de balanceamento. Usadas pelo servidor (autoridade) e pelo cliente (só para exibir).

local Characters = require(script.Parent.Characters)
local Config = require(script.Parent.Config)
local Dice = require(script.Parent.Dice)
local Fruits = require(script.Parent.Fruits)
local Monetization = require(script.Parent.Monetization)
local Rarities = require(script.Parent.Rarities)
local Rods = require(script.Parent.Rods)
local Upgrades = require(script.Parent.Upgrades)
local WeightedRandom = require(script.Parent.Util.WeightedRandom)
local Training = require(script.Parent.Training)
local Zones = require(script.Parent.Zones)

export type WeightEntry = { Id: string, Weight: number }
export type Passes = { [string]: boolean }

local Formulas = {}

-- Pesos de raridade com sorte aplicada, já normalizados.
-- rarityIds limita o pool (ex.: ovo de evento). nil = todas.
function Formulas.rollWeights(luck: number, rarityIds: { string }?): { WeightEntry }
	local allowed: { [string]: boolean }? = nil
	if rarityIds then
		allowed = {}
		for _, id in rarityIds do
			(allowed :: any)[id] = true
		end
	end
	local entries: { WeightEntry } = {}
	local total = 0
	for _, rarity in Rarities.List do
		if allowed == nil or allowed[rarity.Id] then
			local weight = rarity.Weight
			if rarity.Order >= 3 then
				weight = rarity.Weight * math.max(luck, 0) ^ (rarity.Order - 2)
			end
			total += weight
			table.insert(entries, { Id = rarity.Id, Weight = weight })
		end
	end
	if total > 0 then
		for _, entry in entries do
			entry.Weight = entry.Weight / total
		end
	end
	return entries
end

function Formulas.rollRarity(luck: number, rarityIds: { string }?, rng: Random?): string
	local entries = Formulas.rollWeights(luck, rarityIds)
	local picked = WeightedRandom.pick(entries, rng)
	return if picked then picked.Id else "Common"
end

-- Chance (0..1) do Secreto ou do Divino num lançamento, com a sorte bruta (cresce em log, com teto).
function Formulas.specialChance(rarityId: string, rawLuck: number): number
	local rule = Config.SpecialOdds[rarityId]
	if not rule then
		return 0
	end
	local alpha = math.clamp(math.log10(math.max(rawLuck, 1)) / Config.SpecialLuckTop, 0, 1)
	return (1 + (rule.MaxLuck - 1) * alpha) / rule.Odds
end

-- Sorteia primeiro o Divino e depois o Secreto da ilha. nil = segue para a tabela normal.
function Formulas.rollSpecial(zoneId: string, rawLuck: number, rng: Random): string?
	for _, rarityId in { "Divine", "Secret" } do
		if
			Characters.special(zoneId, rarityId)
			and rng:NextNumber() < Formulas.specialChance(rarityId, rawLuck)
		then
			return rarityId
		end
	end
	return nil
end

-- Chance base (sem sorte) de cada raridade do pool de uma área, em ordem crescente de raridade.
-- odds = N em "1/N".
function Formulas.baseOdds(zoneId: string): { { rarityId: string, odds: number } }
	local present: { [string]: boolean } = {}
	local ids: { string } = {}
	for _, def in Characters.ByZone[zoneId] or {} do
		if not present[def.Rarity] then
			present[def.Rarity] = true
			table.insert(ids, def.Rarity)
		end
	end
	local result = {}
	for _, entry in Formulas.rollWeights(1, if #ids > 0 then ids else nil) do
		local odds = if entry.Weight > 0 then math.max(1, math.floor(1 / entry.Weight + 0.5)) else math.huge
		table.insert(result, { rarityId = entry.Id, odds = odds })
	end
	table.sort(result, function(a, b)
		return Rarities.order(a.rarityId) < Rarities.order(b.rarityId)
	end)
	return result
end

-- Força atual do jogador (vara equipada + nível dela).
-- Alcance máximo do lançamento (studs, medidor no 20): vem só da Força treinada no lago.
function Formulas.playerPower(data: any): number
	return Training.distance(if data then tonumber(data.Strength) or 0 else 0)
end

-- Multiplicador de sorte da vara equipada.
function Formulas.rodLuck(data: any): number
	return Rods.luck(if data then data.EquippedRod or "" else "")
end

-- Valor do medidor (0..MeterMax) num instante do relógio do servidor. Ponteiro sobe e desce (onda triangular).
function Formulas.meterValue(serverTime: number): number
	local phase = (serverTime % Config.MeterPeriod) / Config.MeterPeriod
	local tri = 1 - math.abs(2 * phase - 1)
	return math.floor(tri * Config.MeterMax + 0.5)
end

-- Posição contínua (0..1) do ponteiro, só para desenhar.
function Formulas.meterAlpha(serverTime: number): number
	local phase = (serverTime % Config.MeterPeriod) / Config.MeterPeriod
	return 1 - math.abs(2 * phase - 1)
end

-- Distância do lançamento: força * valor/20, com um mínimo.
function Formulas.castDistance(power: number, meter: number): number
	local distance = power * math.clamp(meter, 0, Config.MeterMax) / Config.MeterMax
	return math.clamp(distance, Config.MinCastDistance, Zones.SeaEndDistance - 20)
end

-- Área escolhida no Mapa do Mar, se ainda estiver ao alcance da força (senão nil = automático).
function Formulas.targetZone(data: any, power: number): Zones.Zone?
	local zone = Zones.get(if data and type(data.TargetZone) == "string" then data.TargetZone else "")
	if zone and Zones.List[zone.Order] == zone and power > zone.MinDistance then
		return zone
	end
	return nil
end

-- Valor mínimo do medidor para a isca chegar ao começo de uma área (0 = qualquer valor chega).
function Formulas.meterToReach(zone: Zones.Zone, power: number): number
	if power <= 0 then
		return Config.MeterMax
	end
	return math.clamp(math.ceil(zone.MinDistance / power * Config.MeterMax), 0, Config.MeterMax)
end

-- Multiplicador de sorte do lançamento: quanto mais longe (mais alto no medidor), mais sorte.
function Formulas.throwLuck(meter: number): number
	return 1 + Config.MeterLuckPerPoint * math.clamp(meter, 0, Config.MeterMax)
end

-- Tempo de voo da isca para uma distância.
function Formulas.baitFlightTime(distance: number): number
	return math.clamp(0.5 + distance / 200, 0.5, 3.5)
end

export type DiceRoll = { tier: string, face: number }

-- Rola os Dados da Sorte de uma fruta (no servidor). Devolve cada dado e o produto das faces.
function Formulas.rollDice(fruitId: string, rng: Random): ({ DiceRoll }, number)
	local fruit = Fruits.get(fruitId) or Fruits.get(Fruits.DefaultId)
	local rolls: { DiceRoll } = {}
	local product = 1
	for _, tierId in if fruit then fruit.Dice else { "common" } do
		local face = Dice.roll(tierId, rng)
		product *= face
		table.insert(rolls, { tier = tierId, face = face })
	end
	return rolls, product
end

-- Sorte bruta (pode passar de x100.000) → sorte usada na raridade, em curva logarítmica.
function Formulas.effectiveLuck(rawLuck: number): number
	return 1 + Config.LuckLogFactor * math.log10(math.max(rawLuck, 1))
end

-- Sorte bruta = dados × força do lançamento * (1 + 0.05 * nívelLuck) * (2x Sorte ? 2 : 1)
function Formulas.luckMultiplier(fruitLuck: number, luckLevel: number, doubleLuck: boolean): number
	return fruitLuck * (1 + Upgrades.LuckPerLevel * luckLevel) * (if doubleLuck then 2 else 1)
end

function Formulas.teamSlots(data: any, passes: Passes?): number
	local level = math.min((data.Upgrades and data.Upgrades.TeamSlots) or 0, Upgrades.ById.TeamSlots.MaxLevel)
	local extra = if passes and passes.ExtraSlots then Monetization.ExtraSlotsAmount else 0
	return Config.BaseTeamSlots + Upgrades.SlotsPerLevel * level + extra
end

function Formulas.inventorySize(data: any, passes: Passes?): number
	local level = (data.Upgrades and data.Upgrades.Backpack) or 0
	local extra = if passes and passes.BigBackpack then Monetization.BigBackpackAmount else 0
	return Config.BaseInventorySize + Upgrades.BackpackPerLevel * level + extra
end

function Formulas.maxZoneOrder(unlockedZones: { [string]: boolean }?): number
	local best = 1
	for zoneId, unlocked in unlockedZones or {} do
		local zone = Zones.get(zoneId)
		if unlocked and zone and zone.Order <= #Zones.List and zone.Order > best then
			best = zone.Order
		end
	end
	return best
end

-- Renda base (sem multiplicadores) de um personagem.
function Formulas.characterIncome(characterId: string, _maxZoneOrder: number): number
	local def = Characters.get(characterId)
	if not def then
		return 0
	end
	return def.Income
end

function Formulas.sellValue(characterId: string, maxZoneOrder: number): number
	return math.floor(Formulas.characterIncome(characterId, maxZoneOrder) * Config.SellMultiplierSeconds)
end

function Formulas.autoSellValue(characterId: string, maxZoneOrder: number): number
	return math.floor(Formulas.characterIncome(characterId, maxZoneOrder) * Config.AutoSellOnFullSeconds)
end

-- Lista de abas do índice (uma por zona).
function Formulas.indexZoneIds(): { string }
	local ids = {}
	for _, zone in Zones.List do
		table.insert(ids, zone.Id)
	end
	return ids
end

function Formulas.indexProgress(index: { [string]: boolean }?, zoneId: string): (number, number)
	local found, total = 0, 0
	for _, def in Characters.ByZone[zoneId] or {} do
		total += 1
		if index and index[def.Id] then
			found += 1
		end
	end
	return found, total
end

function Formulas.completedIndexZones(index: { [string]: boolean }?): number
	local count = 0
	for _, zoneId in Formulas.indexZoneIds() do
		local found, total = Formulas.indexProgress(index, zoneId)
		if total > 0 and found >= total then
			count += 1
		end
	end
	return count
end

-- (1 + 0.5 * rebirths) * (1 + 0.10 * zonasComÍndiceCompleto) * (passe 2x Moedas ? 2 : 1)
function Formulas.incomeMultiplier(data: any, passes: Passes?): number
	local rebirths = data.Rebirths or 0
	local completed = Formulas.completedIndexZones(data.Index)
	return (1 + Config.RebirthIncomeBonus * rebirths)
		* (1 + Config.IndexZoneBonus * completed)
		* (if passes and passes.DoubleCoins then 2 else 1)
end

function Formulas.findInventoryEntry(data: any, uid: string): any?
	for _, entry in data.Inventory or {} do
		if entry.uid == uid then
			return entry
		end
	end
	return nil
end

-- Soma da renda base dos equipados.
function Formulas.equippedBaseIncome(data: any): number
	local maxZone = Formulas.maxZoneOrder(data.UnlockedZones)
	local sum = 0
	for _, uid in data.Equipped or {} do
		local entry = Formulas.findInventoryEntry(data, uid)
		if entry then
			sum += Formulas.characterIncome(entry.id, maxZone)
		end
	end
	return sum
end

function Formulas.totalIncome(data: any, passes: Passes?): number
	return Formulas.equippedBaseIncome(data) * Formulas.incomeMultiplier(data, passes)
end

function Formulas.rebirthCost(rebirths: number): number
	return Config.RebirthBaseCost * Config.RebirthCostGrowth ^ rebirths
end

return Formulas
