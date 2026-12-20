--!strict
-- Comandos de desenvolvedor via TextChatCommand. Só ativos quando Config.DevMode é true (Studio).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared.Characters)
local Config = require(Shared.Config)
local Fruits = require(Shared.Fruits)
local Rods = require(Shared.Rods)
local Zones = require(Shared.Zones)

local DataService = require(script.Parent.DataService)
local EventEggService = require(script.Parent.EventEggService)
local HatchService = require(script.Parent.HatchService)
local InventoryService = require(script.Parent.InventoryService)
local ShopService = require(script.Parent.ShopService)

local DevCommands = {}

type Handler = (player: Player, args: { string }) -> ()

local COMMANDS: { [string]: Handler } = {
	coins = function(player, args)
		local amount = tonumber(args[1])
		local data = DataService:Get(player)
		if amount and data then
			data.Coins = math.max(0, math.floor(amount))
			DataService:Replicate(player, "Coins")
		end
	end,
	fruit = function(player, args)
		local fruit = Fruits.get(args[1] or "")
		local data = DataService:Get(player)
		if fruit and data then
			data.OwnedBaits[fruit.Id] = true
			data.SelectedFruit = fruit.Id
			DataService:Replicate(player, "OwnedBaits")
			DataService:Replicate(player, "SelectedFruit")
		end
	end,
	rod = function(player, args)
		local rod = Rods.get(args[1] or "")
		local data = DataService:Get(player)
		if rod and data then
			data.OwnedRods[rod.Id] = true
			data.EquippedRod = rod.Id
			DataService:Replicate(player, "OwnedRods")
			DataService:Replicate(player, "EquippedRod")
			ShopService:PublishPower(player)
		end
	end,
	-- /strength 5000: define a Força treinada (teste do alcance)
	strength = function(player, args)
		local data = DataService:Get(player)
		local value = tonumber(args[1])
		if data and value then
			data.Strength = math.max(0, value)
			DataService:Replicate(player, "Strength")
			ShopService:PublishPower(player)
		end
	end,
	unlockall = function(player)
		local data = DataService:Get(player)
		if data then
			for _, zone in Zones.List do
				data.UnlockedZones[zone.Id] = true
			end
			DataService:Replicate(player, "UnlockedZones")
			InventoryService:PublishEquipped(player)
		end
	end,
	hatch = function(player, args)
		local id = args[1] or ""
		if Characters.get(id) then
			HatchService:Give(player, id)
		else
			DataService:Notify(player, "Err_NotFound", nil, "error")
		end
	end,
	event = function()
		EventEggService:Force()
	end,
	reset = function(player)
		DataService:Reset(player)
	end,
}

function DevCommands:Start()
	if not Config.DevMode then
		return
	end
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		warn("[DevCommands] TextChatService desativado; comandos de dev indisponíveis")
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "DevCommands"
	folder.Parent = TextChatService
	for name, handler in COMMANDS do
		local command = Instance.new("TextChatCommand")
		command.Name = "Dev_" .. name
		command.PrimaryAlias = "/" .. name
		command.Parent = folder
		command.Triggered:Connect(function(source: TextSource, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if not player or not DataService:IsLoaded(player) then
				return
			end
			local parts = string.split(text, " ")
			table.remove(parts, 1)
			local args = {}
			for _, part in parts do
				if part ~= "" then
					table.insert(args, part)
				end
			end
			local ok, err = pcall(handler, player, args)
			if ok then
				DataService:Notify(player, "Ok_DevCommand", { "/" .. name }, "info")
			else
				warn("[DevCommands] /" .. name .. ": " .. tostring(err))
			end
		end)
	end
	print("[DevCommands] Comandos ativos: /coins /fruit /rod /strength /unlockall /hatch /event /reset")
end

return DevCommands
