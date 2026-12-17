--!strict
-- Todas as fórmulas de balanceamento. Usadas pelo servidor (autoridade) e pelo cliente (só para exibir).

local Characters = require(script.Parent.Characters)
local Config = require(script.Parent.Config)
local Fruits = require(script.Parent.Fruits)
local Monetization = require(script.Parent.Monetization)
local Rarities = require(script.Parent.Rarities)
local Rods = require(script.Parent.Rods)
local Upgrades = require(script.Parent.Upgrades)
local WeightedRandom = require(script.Parent.Util.WeightedRandom)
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
function Formulas.playerPower(data: any): number
	local rodId = if data and Rods.get(data.EquippedRod or "") then data.EquippedRod else Rods.DefaultId
	local level = if data and data.RodLevels then data.RodLevels[rodId] or 0 else 0
	return Rods.power(rodId, level)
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

-- Multiplicador de sorte do lançamento: quanto mais longe (mais alto no medidor), mais sorte.
function Formulas.throwLuck(meter: number): number
	return 1 + Config.MeterLuckPerPoint * math.clamp(meter, 0, Config.MeterMax)
end

-- Tempo de voo da isca para uma distância.
function Formulas.baitFlightTime(distance: number): number
	return math.clamp(0.5 + distance / 200, 0.5, 3.5)
end

-- luck = sorteFrutaMédia * (1 + 0.05 * nívelLuck) * (passe 2x Sorte ? 2 : 1) * (ovo de evento ? 3 : 1)
function Formulas.luckMultiplier(
	fruitLuck: number,
	luckLevel: number,
	doubleLuck: boolean,
	isEvent: boolean
): number
	return fruitLuck
		* (1 + Upgrades.LuckPerLevel * luckLevel)
		* (if doubleLuck then 2 else 1)
		* (if isEvent then Config.EventEggLuckMultiplier else 1)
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

-- Renda do evento escala com a maior zona liberada: renda * 10^(maiorZona - 1) / 1000, mínimo tabela / 100.
function Formulas.eventIncome(baseIncome: number, maxZoneOrder: number): number
	local scaled = baseIncome * 10 ^ (maxZoneOrder - 1) / 1000
	return math.max(scaled, baseIncome / 100)
end

-- Renda base (sem multiplicadores) de um personagem para um jogador.
function Formulas.characterIncome(characterId: string, maxZoneOrder: number): number
	local def = Characters.get(characterId)
	if not def then
		return 0
	end
	if def.Zone == "event" then
		return Formulas.eventIncome(def.Income, maxZoneOrder)
	end
	return def.Income
end

function Formulas.sellValue(characterId: string, maxZoneOrder: number): number
	return math.floor(Formulas.characterIncome(characterId, maxZoneOrder) * Config.SellMultiplierSeconds)
end

function Formulas.autoSellValue(characterId: string, maxZoneOrder: number): number
	return math.floor(Formulas.characterIncome(characterId, maxZoneOrder) * Config.AutoSellOnFullSeconds)
end

-- Lista de abas do índice (zonas + evento).
function Formulas.indexZoneIds(): { string }
	local ids = {}
	for _, zone in Zones.List do
		table.insert(ids, zone.Id)
	end
	table.insert(ids, Zones.Event.Id)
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

export type ReelParams = {
	catchZone: number, -- altura da zona de captura (0..1)
	markerSpeed: number, -- velocidade do ovo na barra
	fill: number, -- progresso/s dentro da zona
	drain: number, -- progresso/s fora da zona
	start: number, -- progresso inicial
	minTime: number, -- tempo mínimo teórico para vencer (validação no servidor)
}

-- Parâmetros do minigame de puxar. A isca (Ease) aumenta a zona e acalma o ovo; a zona define a agitação.
-- Os upgrades ReelSpeed (enche mais rápido) e CatchZone (zona verde maior) vêm de data.Upgrades.
function Formulas.reelParams(zoneId: string, fruitId: string, upgrades: { [string]: number }?): ReelParams
	local zone = Zones.get(zoneId)
	local difficulty = if zone then zone.Difficulty else 1
	local fruit = Fruits.get(fruitId)
	local ease = if fruit then fruit.Ease else 0
	local speedLevel = (upgrades and upgrades.ReelSpeed) or 0
	local zoneLevel = (upgrades and upgrades.CatchZone) or 0
	local fill = Config.ReelFillPerSecond * (1 + Upgrades.ReelSpeedPerLevel * speedLevel)
	local start = Config.ReelStartProgress
	local zoneBonus = 1 + Upgrades.CatchZonePerLevel * zoneLevel
	return {
		catchZone = math.clamp(
			Config.BaseCatchZone * (1 + ease * 1.2) * zoneBonus / math.sqrt(difficulty),
			0.12,
			0.7
		),
		markerSpeed = Config.BaseMarkerSpeed * difficulty * (1 - ease * 0.45),
		fill = fill,
		drain = Config.ReelDrainPerSecond * (1 - ease * 0.4),
		start = start,
		minTime = (1 - start) / fill,
	}
end

function Formulas.rebirthCost(rebirths: number): number
	return Config.RebirthBaseCost * Config.RebirthCostGrowth ^ rebirths
end

return Formulas
