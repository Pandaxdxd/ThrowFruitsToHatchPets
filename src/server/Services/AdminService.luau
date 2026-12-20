--!strict
-- Painel de admin. Só quem tem permissão usa: o dono do jogo (ou cargo 254+ se o jogo for de um grupo),
-- os UserIds em Config.AdminUserIds e qualquer um testando no Studio. O servidor confere a permissão em
-- TODA ação; o atributo "IsAdmin" no jogador só serve para o cliente mostrar o botão.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared.Characters)
local Config = require(Shared.Config)
local Fruits = require(Shared.Fruits)
local Rods = require(Shared.Rods)
local Training = require(Shared.Training)
local Upgrades = require(Shared.Upgrades)
local Zones = require(Shared.Zones)

local DataService = require(script.Parent.DataService)
local EventEggService = require(script.Parent.EventEggService)
local InventoryService = require(script.Parent.InventoryService)
local MapService = require(script.Parent.MapService)
local RateLimiter = require(script.Parent.RateLimiter)
local ShopService = require(script.Parent.ShopService)

local AdminService = {}

local MAX_COINS = 1e15

function AdminService:IsAdmin(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if table.find(Config.AdminUserIds, player.UserId) then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(function()
		return player:GetRankInGroup(game.CreatorId)
	end)
	return ok and rank >= 254
end

local function replicate(player: Player, paths: { string })
	for _, path in paths do
		DataService:Replicate(player, path)
	end
end

local ACTIONS: { [string]: (player: Player, data: any, arg: any) -> () } = {
	-- Tudo de uma vez: iscas, varas no nível máximo, upgrades no máximo, áreas e índice completos
	unlockAll = function(player, data)
		for _, fruit in Fruits.List do
			data.OwnedBaits[fruit.Id] = true
		end
		local best = Rods.List[#Rods.List]
		for _, rod in Rods.List do
			data.OwnedRods[rod.Id] = true
		end
		data.EquippedRod = best.Id
		data.Strength = math.max(tonumber(data.Strength) or 0, Training.MaxStrength)
		for _, upgrade in Upgrades.List do
			data.Upgrades[upgrade.Id] = upgrade.MaxLevel
		end
		for _, zone in Zones.List do
			data.UnlockedZones[zone.Id] = true
		end
		for _, def in Characters.List do
			data.Index[def.Id] = true
		end
		replicate(
			player,
			{ "OwnedBaits", "OwnedRods", "EquippedRod", "Upgrades", "UnlockedZones", "Index", "Strength" }
		)
		ShopService:PublishPower(player)
		InventoryService:PublishEquipped(player)
	end,
	allBaits = function(player, data)
		for _, fruit in Fruits.List do
			data.OwnedBaits[fruit.Id] = true
		end
		replicate(player, { "OwnedBaits" })
	end,
	maxRods = function(player, data)
		for _, rod in Rods.List do
			data.OwnedRods[rod.Id] = true
		end
		data.EquippedRod = Rods.List[#Rods.List].Id
		replicate(player, { "OwnedRods", "EquippedRod" })
		ShopService:PublishPower(player)
	end,
	maxUpgrades = function(player, data)
		for _, upgrade in Upgrades.List do
			data.Upgrades[upgrade.Id] = upgrade.MaxLevel
		end
		replicate(player, { "Upgrades" })
		InventoryService:PublishEquipped(player)
	end,
	-- Um de cada personagem no inventário (a mochila vai ao máximo antes, para caber)
	allPets = function(player, data)
		data.Upgrades.Backpack = Upgrades.get("Backpack").MaxLevel
		replicate(player, { "Upgrades" })
		for _, def in Characters.List do
			data.Index[def.Id] = true
			InventoryService:AddCharacter(player, def.Id)
		end
		replicate(player, { "Index" })
		InventoryService:EquipBest(player)
	end,
	coins = function(player, _data, arg)
		local amount = tonumber(arg)
		if amount and amount == amount and amount > 0 then
			DataService:AddCoins(player, math.min(math.floor(amount), MAX_COINS))
		end
	end,
	event = function()
		EventEggService:Force()
	end,
	-- Liga/desliga a pesca automática (lança e puxa sozinho). Ao ligar, leva o admin para a ponta da doca.
	autoFish = function(player, data)
		data.Settings.AutoThrow = not data.Settings.AutoThrow
		replicate(player, { "Settings" })
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local spot = MapService:GetCastSpots()[1]
		if data.Settings.AutoThrow and root and spot then
			local position = spot + Vector3.new(0, 3, 0)
			character:PivotTo(CFrame.lookAt(position, position + Vector3.new(0, 0, -1)))
		end
	end,
	reset = function(player)
		DataService:Reset(player)
	end,
}

local function onAction(player: Player, action: any, arg: any)
	if typeof(action) ~= "string" or not ACTIONS[action] then
		return { ok = false, err = "Err_Generic" }
	end
	if not AdminService:IsAdmin(player) then
		warn(
			string.format(
				"[AdminService] %s (%d) tentou usar o painel sem permissão",
				player.Name,
				player.UserId
			)
		)
		return { ok = false, err = "Err_NoPermission" }
	end
	local data = DataService:Get(player)
	if not data then
		return { ok = false, err = "Err_NotLoaded" }
	end
	local ok, err = pcall(ACTIONS[action], player, data, arg)
	if not ok then
		warn("[AdminService] " .. action .. ": " .. tostring(err))
		return { ok = false, err = "Err_Generic" }
	end
	DataService:Notify(player, "Admin_Done", nil, "success")
	return { ok = true }
end

function AdminService:Init()
	RateLimiter:BindFunction("AdminAction", onAction)
	local function mark(player: Player)
		player:SetAttribute("IsAdmin", AdminService:IsAdmin(player))
	end
	Players.PlayerAdded:Connect(mark)
	for _, player in Players:GetPlayers() do
		task.spawn(mark, player)
	end
end

return AdminService
