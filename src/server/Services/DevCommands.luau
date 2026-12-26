--!strict
-- Comandos de desenvolvedor via TextChatCommand. Só ativos quando Config.DevMode é true (Studio).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared.Characters)
local Config = require(Shared.Config)
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Remotes = require(Shared.Remotes)
local Rods = require(Shared.Rods)
local Training = require(Shared.Training)
local Zones = require(Shared.Zones)

local DataService = require(script.Parent.DataService)
local HatchService = require(script.Parent.HatchService)
local InventoryService = require(script.Parent.InventoryService)
local ShopService = require(script.Parent.ShopService)

local DevCommands = {}

-- Devolver true = o próprio comando já avisou o jogador
type Handler = (player: Player, args: { string }) -> boolean?

local ACCENTS = {
	["á"] = "a",
	["â"] = "a",
	["ã"] = "a",
	["é"] = "e",
	["ê"] = "e",
	["í"] = "i",
	["ó"] = "o",
	["ô"] = "o",
	["ú"] = "u",
	["ç"] = "c",
}

local function plain(text: string): string
	local lower = string.lower(text)
	for from, to in ACCENTS do
		lower = string.gsub(lower, from, to)
	end
	return lower
end

-- Mar pelo número (1 a 14), pelo id ("abyss") ou por parte do nome ("abismo", "deep abyss").
local function findSea(args: { string }): Zones.Zone?
	local query = plain(table.concat(args, " "))
	if query == "" then
		return nil
	end
	local byNumber = tonumber(query)
	if byNumber then
		return Zones.List[byNumber]
	end
	for _, zone in Zones.List do
		if zone.Id == query then
			return zone
		end
		for _, language in { "pt-br", "en-us" } do
			if string.find(plain(Localization.TFor(language, zone.NameKey)), query, 1, true) then
				return zone
			end
		end
	end
	return nil
end

local NEXT_NAMES = { divine = "Divine", divino = "Divine", secret = "Secret", secreto = "Secret" }

-- Garante um Secreto/Divino na próxima pesca.
local function forceNext(player: Player, rarityId: string): boolean
	HatchService:ForceNext(player, rarityId)
	DataService:Notify(player, "Dev_Next", { { key = Rarities.get(rarityId).NameKey } }, "success")
	return true
end

-- Sem mar: vale para a próxima pesca. Com mar: traz na hora. Entrega o pet e toca a cinemática de captura dele.
local function bringSpecial(player: Player, args: { string }, rarityId: string): boolean
	if #args == 0 then
		return forceNext(player, rarityId)
	end
	local zone = findSea(args)
	if not zone then
		DataService:Notify(player, "Dev_SeaNotFound", nil, "error")
		return true
	end
	local def = Characters.special(zone.Id, rarityId)
	if not def then
		local rarity = Rarities.get(rarityId)
		DataService:Notify(
			player,
			"Dev_NoSpecial",
			{ { key = rarity.NameKey }, { key = zone.NameKey } },
			"error"
		)
		return true
	end
	local payload = HatchService:Give(player, def.Id, zone.Id, true)
	if payload then
		Remotes.Events.SpecialCatch:FireClient(player, payload)
	end
	return true
end

local SECOND_ALIAS = { secret = "/secreto", divino = "/divine" }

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
	-- /lago 7: põe o lago de treino no nível (1 a 14); o TrainingService refaz o lago no próximo segundo
	lago = function(player, args)
		local data = DataService:Get(player)
		local level = tonumber(args[1])
		if data and level then
			data.TrainingLevel = math.clamp(math.floor(level), 1, Training.MaxLevel)
			DataService:Replicate(player, "TrainingLevel")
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
	-- /next divine (ou secret): a próxima pesca traz essa raridade
	next = function(player, args)
		local rarityId = NEXT_NAMES[plain(args[1] or "")]
		if not rarityId then
			DataService:Notify(player, "Dev_NextUsage", nil, "error")
			return true
		end
		return forceNext(player, rarityId)
	end,
	-- /secret e /divino: igual ao /next; com um mar (número ou nome), traz na hora sem pescar
	secret = function(player, args)
		return bringSpecial(player, args, "Secret")
	end,
	divino = function(player, args)
		return bringSpecial(player, args, "Divine")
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
		command.SecondaryAlias = SECOND_ALIAS[name] or ""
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
			local ok, result = pcall(handler, player, args)
			if ok and result ~= true then
				DataService:Notify(player, "Ok_DevCommand", { "/" .. name }, "info")
			elseif not ok then
				warn("[DevCommands] /" .. name .. ": " .. tostring(result))
			end
		end)
	end
	print(
		"[DevCommands] Comandos ativos: /coins /fruit /rod /strength /lago /unlockall /hatch /next /secret /divino /reset"
	)
end

return DevCommands
