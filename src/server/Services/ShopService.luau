--!strict
-- Iscas (compra única, equipa a mais recente), varas (compra, equipar, melhorar), upgrades e configurações.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Formulas)
local Fruits = require(Shared.Fruits)
local Rods = require(Shared.Rods)
local Upgrades = require(Shared.Upgrades)

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local RateLimiter = require(script.Parent.RateLimiter)

local ShopService = {}

local VALID_LANGUAGES = { auto = true, ["pt-br"] = true, ["en-us"] = true }
local BOOLEAN_SETTINGS = { Music = true, SFX = true, AutoThrow = true, Animations = true }

local function publishPower(player: Player)
	local data = DataService:Get(player)
	if data then
		player:SetAttribute("Power", Formulas.playerPower(data))
		player:SetAttribute("RodId", data.EquippedRod)
	end
end

function ShopService:PublishPower(player: Player)
	publishPower(player)
end

local function ownsBait(data: any, fruit: Fruits.Fruit): boolean
	return fruit.Infinite or data.OwnedBaits[fruit.Id] == true
end

-- Compra única de isca. A isca comprada já fica equipada.
local function buyBait(player: Player, fruitId: any)
	if typeof(fruitId) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local fruit = Fruits.get(fruitId)
	local data = DataService:Get(player)
	if not fruit then
		return { ok = false, err = "Err_NotFound" }
	end
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	if ownsBait(data, fruit) then
		return { ok = false, err = "Err_AlreadyOwned" }
	end
	if not DataService:SpendCoins(player, fruit.Price) then
		return { ok = false, err = "Err_NotEnoughCoins" }
	end
	data.OwnedBaits[fruit.Id] = true
	data.SelectedFruit = fruit.Id
	DataService:Replicate(player, "OwnedBaits")
	DataService:Replicate(player, "SelectedFruit")
	DataService:Notify(player, "Ok_BaitBought", { { key = fruit.NameKey } }, "success")
	return { ok = true }
end

function ShopService:GrantBait(player: Player, fruitId: string)
	local data = DataService:Get(player)
	local fruit = Fruits.get(fruitId)
	if not data or not fruit then
		return
	end
	data.OwnedBaits[fruit.Id] = true
	data.SelectedFruit = fruit.Id
	DataService:Replicate(player, "OwnedBaits")
	DataService:Replicate(player, "SelectedFruit")
end

local function selectFruit(player: Player, fruitId: any)
	if typeof(fruitId) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local fruit = Fruits.get(fruitId)
	local data = DataService:Get(player)
	if not fruit then
		return { ok = false, err = "Err_NotFound" }
	end
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	if not ownsBait(data, fruit) then
		return { ok = false, err = "Err_NotOwned" }
	end
	data.SelectedFruit = fruit.Id
	DataService:Replicate(player, "SelectedFruit")
	return { ok = true }
end

local function buyRod(player: Player, rodId: any)
	if typeof(rodId) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local rod = Rods.get(rodId)
	local data = DataService:Get(player)
	if not rod then
		return { ok = false, err = "Err_NotFound" }
	end
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	if data.OwnedRods[rod.Id] then
		return { ok = false, err = "Err_AlreadyOwned" }
	end
	if not DataService:SpendCoins(player, rod.Price) then
		return { ok = false, err = "Err_NotEnoughCoins" }
	end
	data.OwnedRods[rod.Id] = true
	data.RodLevels[rod.Id] = data.RodLevels[rod.Id] or 0
	data.EquippedRod = rod.Id
	DataService:Replicate(player, "OwnedRods")
	DataService:Replicate(player, "RodLevels")
	DataService:Replicate(player, "EquippedRod")
	publishPower(player)
	DataService:Notify(player, "Ok_RodBought", { { key = rod.NameKey } }, "success")
	return { ok = true }
end

local function equipRod(player: Player, rodId: any)
	if typeof(rodId) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local rod = Rods.get(rodId)
	local data = DataService:Get(player)
	if not rod then
		return { ok = false, err = "Err_NotFound" }
	end
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	if not data.OwnedRods[rod.Id] then
		return { ok = false, err = "Err_NotOwned" }
	end
	data.EquippedRod = rod.Id
	DataService:Replicate(player, "EquippedRod")
	publishPower(player)
	return { ok = true }
end

local function upgradeRod(player: Player)
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	local rod = Rods.get(data.EquippedRod) or Rods.get(Rods.DefaultId) :: Rods.Rod
	local level = data.RodLevels[rod.Id] or 0
	if level >= Rods.MaxLevel then
		return { ok = false, err = "Err_MaxLevel" }
	end
	if not DataService:SpendCoins(player, Rods.upgradeCost(rod.Id, level)) then
		return { ok = false, err = "Err_NotEnoughCoins" }
	end
	data.RodLevels[rod.Id] = level + 1
	DataService:Replicate(player, "RodLevels")
	publishPower(player)
	DataService:Notify(
		player,
		"Ok_RodUpgrade",
		{ { key = rod.NameKey }, level + 1, Rods.power(rod.Id, level + 1) },
		"success"
	)
	return { ok = true }
end

function ShopService:BuyUpgrade(player: Player, upgradeId: any)
	if typeof(upgradeId) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local upgrade = Upgrades.get(upgradeId)
	local data = DataService:Get(player)
	if not upgrade then
		return { ok = false, err = "Err_NotFound" }
	end
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	local level = data.Upgrades[upgrade.Id] or 0
	if level >= upgrade.MaxLevel then
		return { ok = false, err = "Err_MaxLevel" }
	end
	if not DataService:SpendCoins(player, Upgrades.cost(upgrade.Id, level)) then
		return { ok = false, err = "Err_NotEnoughCoins" }
	end
	data.Upgrades[upgrade.Id] = level + 1
	DataService:Replicate(player, "Upgrades." .. upgrade.Id)
	DataService:Notify(player, "Ok_Upgrade", { { key = upgrade.NameKey }, level + 1 }, "success")
	if upgrade.Id == "TeamSlots" or upgrade.Id == "Backpack" then
		InventoryService:PublishEquipped(player)
	end
	return { ok = true }
end

local function setSetting(player: Player, key: any, value: any)
	if typeof(key) ~= "string" then
		return { ok = false, err = "Err_Generic" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	if BOOLEAN_SETTINGS[key] then
		if typeof(value) ~= "boolean" then
			return { ok = false, err = "Err_Generic" }
		end
	elseif key == "Language" then
		if typeof(value) ~= "string" or not VALID_LANGUAGES[value] then
			return { ok = false, err = "Err_Generic" }
		end
	else
		return { ok = false, err = "Err_Generic" }
	end
	data.Settings[key] = value
	DataService:Replicate(player, "Settings." .. key)
	return { ok = true }
end

-- Corrige dados antigos/inválidos (isca ou vara que o jogador não tem).
local function sanitize(player: Player, data: any)
	local selected = Fruits.get(data.SelectedFruit or "")
	if not selected or not ownsBait(data, selected) then
		data.SelectedFruit = Fruits.DefaultId
	end
	data.OwnedRods[Rods.DefaultId] = true
	if not Rods.get(data.EquippedRod or "") or not data.OwnedRods[data.EquippedRod] then
		data.EquippedRod = Rods.DefaultId
	end
	DataService:Replicate(player, "SelectedFruit")
	DataService:Replicate(player, "EquippedRod")
	publishPower(player)
end

function ShopService:Init()
	RateLimiter:BindFunction("BuyBait", buyBait)
	RateLimiter:BindFunction("SelectFruit", selectFruit)
	RateLimiter:BindFunction("BuyRod", buyRod)
	RateLimiter:BindFunction("EquipRod", equipRod)
	RateLimiter:BindFunction("UpgradeRod", upgradeRod)
	RateLimiter:BindFunction("BuyUpgrade", function(player, upgradeId)
		return ShopService:BuyUpgrade(player, upgradeId)
	end)
	RateLimiter:BindFunction("SetSetting", setSetting)
	DataService.Loaded:Connect(sanitize)
end

return ShopService
