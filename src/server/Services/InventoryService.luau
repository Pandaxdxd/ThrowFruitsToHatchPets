--!strict
-- Inventário de personagens: adicionar, equipar, vender, travar. Publica EquippedIds no jogador.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared.Characters)
local Formulas = require(Shared.Formulas)
local Rarities = require(Shared.Rarities)

local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)
local RateLimiter = require(script.Parent.RateLimiter)

local InventoryService = {}

local function maxZone(data: any): number
	return Formulas.maxZoneOrder(data.UnlockedZones)
end

function InventoryService:GetSlots(player: Player): number
	local data = DataService:Get(player)
	if not data then
		return 0
	end
	return Formulas.teamSlots(data, MonetizationService:GetPasses(player))
end

function InventoryService:GetCapacity(player: Player): number
	local data = DataService:Get(player)
	if not data then
		return 0
	end
	return Formulas.inventorySize(data, MonetizationService:GetPasses(player))
end

function InventoryService:PublishEquipped(player: Player)
	local data = DataService:Get(player)
	if not data then
		return
	end
	local ids = {}
	for _, uid in data.Equipped do
		local entry = Formulas.findInventoryEntry(data, uid)
		if entry then
			table.insert(ids, entry.id)
		end
	end
	player:SetAttribute("EquippedIds", HttpService:JSONEncode(ids))
	player:SetAttribute("TeamSlots", InventoryService:GetSlots(player))
	player:SetAttribute("InventoryCapacity", InventoryService:GetCapacity(player))
end

-- Remove uids inválidos/duplicados e corta o excesso de vagas.
function InventoryService:Sanitize(player: Player)
	local data = DataService:Get(player)
	if not data then
		return
	end
	-- Remove entradas de personagens que não existem mais (antes dos equipados, para não prenderem vagas)
	local inventory = {}
	for _, entry in data.Inventory do
		if type(entry) == "table" and Characters.get(entry.id) then
			table.insert(inventory, entry)
		end
	end
	data.Inventory = inventory
	local slots = InventoryService:GetSlots(player)
	local seen = {}
	local clean = {}
	for _, uid in data.Equipped do
		if
			typeof(uid) == "string"
			and not seen[uid]
			and Formulas.findInventoryEntry(data, uid)
			and #clean < slots
		then
			seen[uid] = true
			table.insert(clean, uid)
		end
	end
	data.Equipped = clean
	DataService:Replicate(player, "Inventory")
	DataService:Replicate(player, "Equipped")
	InventoryService:PublishEquipped(player)
end

-- Adiciona um personagem. Se o inventário estiver cheio, vende automaticamente.
function InventoryService:AddCharacter(
	player: Player,
	characterId: string
): { uid: string?, autoSold: boolean, soldFor: number }
	local data = DataService:Get(player)
	if not data then
		return { uid = nil, autoSold = false, soldFor = 0 }
	end
	-- Secreto e Divino entram mesmo com a mochila cheia e já nascem travados
	local def = Characters.get(characterId)
	local special = def ~= nil and Rarities.order(def.Rarity) >= Rarities.order("Secret")
	if not special and #data.Inventory >= InventoryService:GetCapacity(player) then
		local value = Formulas.autoSellValue(characterId, maxZone(data))
		DataService:AddCoins(player, value)
		DataService:Notify(player, "Ok_AutoSold", { if def then def.Name else characterId, value }, "info")
		return { uid = nil, autoSold = true, soldFor = value }
	end
	local uid = HttpService:GenerateGUID(false)
	table.insert(data.Inventory, { uid = uid, id = characterId, locked = special })
	DataService:Replicate(player, "Inventory")
	return { uid = uid, autoSold = false, soldFor = 0 }
end

local function removeEquipped(data: any, uid: string): boolean
	local index = table.find(data.Equipped, uid)
	if index then
		table.remove(data.Equipped, index)
		return true
	end
	return false
end

local function equip(player: Player, uid: any)
	if typeof(uid) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	if not Formulas.findInventoryEntry(data, uid) then
		return { ok = false, err = "Err_NotFound" }
	end
	if table.find(data.Equipped, uid) then
		return { ok = true }
	end
	if #data.Equipped >= InventoryService:GetSlots(player) then
		return { ok = false, err = "Err_TeamFull" }
	end
	table.insert(data.Equipped, uid)
	DataService:Replicate(player, "Equipped")
	InventoryService:PublishEquipped(player)
	return { ok = true }
end

local function unequip(player: Player, uid: any)
	if typeof(uid) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	if removeEquipped(data, uid) then
		DataService:Replicate(player, "Equipped")
		InventoryService:PublishEquipped(player)
	end
	return { ok = true }
end

function InventoryService:EquipBest(player: Player)
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	local zone = maxZone(data)
	local sorted = table.clone(data.Inventory)
	table.sort(sorted, function(a, b)
		local ia, ib = Formulas.characterIncome(a.id, zone), Formulas.characterIncome(b.id, zone)
		if ia ~= ib then
			return ia > ib
		end
		return a.uid < b.uid
	end)
	local slots = InventoryService:GetSlots(player)
	local equipped = {}
	for i = 1, math.min(slots, #sorted) do
		table.insert(equipped, sorted[i].uid)
	end
	data.Equipped = equipped
	DataService:Replicate(player, "Equipped")
	InventoryService:PublishEquipped(player)
	DataService:Notify(player, "Ok_EquippedBest", nil, "success")
	return { ok = true }
end

local function removeEntry(data: any, uid: string): any?
	for index, entry in data.Inventory do
		if entry.uid == uid then
			table.remove(data.Inventory, index)
			return entry
		end
	end
	return nil
end

local function sell(player: Player, uid: any)
	if typeof(uid) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	local entry = Formulas.findInventoryEntry(data, uid)
	if not entry then
		return { ok = false, err = "Err_NotFound" }
	end
	if entry.locked then
		return { ok = false, err = "Err_Locked" }
	end
	local def = Characters.get(entry.id)
	if def and def.Rarity == "Divine" then
		return { ok = false, err = "Err_DivineSell" }
	end
	local wasEquipped = removeEquipped(data, uid)
	removeEntry(data, uid)
	local value = Formulas.sellValue(entry.id, maxZone(data))
	DataService:AddCoins(player, value)
	DataService:Replicate(player, "Inventory")
	if wasEquipped then
		DataService:Replicate(player, "Equipped")
		InventoryService:PublishEquipped(player)
	end
	DataService:Notify(player, "Ok_Sold", { value }, "success")
	return { ok = true }
end

local function sellBulk(player: Player, maxRarityOrder: any)
	if typeof(maxRarityOrder) ~= "number" or maxRarityOrder ~= maxRarityOrder then
		return { ok = false, err = "Err_Generic" }
	end
	local limit = math.clamp(math.floor(maxRarityOrder), 1, 2) -- só Comum/Incomum em massa
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	local zone = maxZone(data)
	local keep = {}
	local count, total = 0, 0
	for _, entry in data.Inventory do
		local def = Characters.get(entry.id)
		local order = if def then Rarities.order(def.Rarity) else 99
		if not entry.locked and not table.find(data.Equipped, entry.uid) and order <= limit then
			count += 1
			total += Formulas.sellValue(entry.id, zone)
		else
			table.insert(keep, entry)
		end
	end
	if count == 0 then
		return { ok = false, err = "Err_NothingToSell" }
	end
	data.Inventory = keep
	DataService:AddCoins(player, total)
	DataService:Replicate(player, "Inventory")
	DataService:Notify(player, "Ok_SoldBulk", { count, total }, "success")
	return { ok = true }
end

local function toggleLock(player: Player, uid: any)
	if typeof(uid) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	local entry = Formulas.findInventoryEntry(data, uid)
	if not entry then
		return { ok = false, err = "Err_NotFound" }
	end
	entry.locked = not entry.locked
	DataService:Replicate(player, "Inventory")
	return { ok = true }
end

function InventoryService:Init()
	RateLimiter:BindFunction("Equip", equip)
	RateLimiter:BindFunction("Unequip", unequip)
	RateLimiter:BindFunction("EquipBest", function(player)
		return InventoryService:EquipBest(player)
	end)
	RateLimiter:BindFunction("Sell", sell)
	RateLimiter:BindFunction("SellBulk", sellBulk)
	RateLimiter:BindFunction("ToggleLock", toggleLock)

	DataService.Loaded:Connect(function(player)
		InventoryService:Sanitize(player)
	end)
	MonetizationService.PassesChanged:Connect(function(player)
		if DataService:IsLoaded(player) then
			InventoryService:PublishEquipped(player)
		end
	end)
end

return InventoryService
