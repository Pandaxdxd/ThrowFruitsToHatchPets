--!strict
-- Rebirth: reseta progresso de moedas/upgrades/zonas em troca de +50% de renda permanente.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Fruits = require(Shared.Fruits)
local Rods = require(Shared.Rods)
local Upgrades = require(Shared.Upgrades)
local Zones = require(Shared.Zones)

local DataService = require(script.Parent.DataService)
local InventoryService = require(script.Parent.InventoryService)
local RateLimiter = require(script.Parent.RateLimiter)
local ShopService = require(script.Parent.ShopService)

local RebirthService = {}

function RebirthService:TryRebirth(player: Player)
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	local cost = Formulas.rebirthCost(data.Rebirths)
	if data.Coins < cost then
		return { ok = false, err = "Err_NotEnoughCoins" }
	end

	-- Reseta
	data.Coins = 0
	data.OwnedBaits = { [Fruits.DefaultId] = true }
	data.SelectedFruit = Fruits.DefaultId
	data.OwnedRods = { [Rods.DefaultId] = true }
	data.EquippedRod = Rods.DefaultId
	data.RodLevels = { [Rods.DefaultId] = 0 }
	for _, upgrade in Upgrades.List do
		if upgrade.ResetOnRebirth then
			data.Upgrades[upgrade.Id] = 0
		end
	end
	data.UnlockedZones = { [Zones.FirstId] = true }

	-- Bônus
	data.Rebirths += 1

	DataService:SendAll(player)
	InventoryService:PublishEquipped(player)
	ShopService:PublishPower(player)
	local bonus = Format.percent(Config.RebirthIncomeBonus * data.Rebirths)
	DataService:Notify(player, "Ok_Rebirth", { bonus }, "rare")
	return { ok = true }
end

function RebirthService:Init()
	RateLimiter:BindFunction("Rebirth", function(player)
		return RebirthService:TryRebirth(player)
	end)
end

return RebirthService
