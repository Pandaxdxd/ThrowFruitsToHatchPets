--!strict
-- Cercados: cada jogador recebe um cercado ao entrar. Os personagens equipados ficam lá dentro gerando
-- dinheiro. A placa mostra o dono e as vagas; o prompt da placa expande o cercado (preço cada vez maior).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Upgrades = require(Shared.Upgrades)

local DataService = require(script.Parent.DataService)
local MapService = require(script.Parent.MapService)
local RateLimiter = require(script.Parent.RateLimiter)
local ShopService = require(script.Parent.ShopService)

local PenService = {}

local owners: { [number]: Player } = {}

local function penByIndex(index: number): Model?
	for _, pen in MapService:GetPens() do
		if pen:GetAttribute("PenIndex") == index then
			return pen
		end
	end
	return nil
end

local function countEquipped(player: Player): number
	local data = DataService:Get(player)
	return if data then #data.Equipped else 0
end

local function refreshSign(index: number)
	local pen = penByIndex(index)
	local sign = pen and pen:FindFirstChild("PenSign")
	if not pen or not sign then
		return
	end
	local gui = sign:FindFirstChild("PenSignGui")
	local label = gui and gui:FindFirstChild("Text") :: TextLabel?
	local prompt = sign:FindFirstChild("ExpandPrompt") :: ProximityPrompt?
	local owner = owners[index]
	if owner then
		local slots = tonumber(owner:GetAttribute("TeamSlots")) or 0
		pen:SetAttribute("OwnerId", owner.UserId)
		pen:SetAttribute("OwnerName", owner.DisplayName)
		pen:SetAttribute("Count", countEquipped(owner))
		pen:SetAttribute("Slots", slots)
		local data = DataService:Get(owner)
		local level = if data then data.Upgrades.TeamSlots or 0 else 0
		local upgrade = Upgrades.get("TeamSlots")
		local maxed = upgrade ~= nil and level >= upgrade.MaxLevel
		pen:SetAttribute("ExpandCost", if maxed then 0 else Upgrades.cost("TeamSlots", level))
		if label then
			label.Text = string.format("🏡 %s\n👥 %d/%d", owner.DisplayName, countEquipped(owner), slots)
		end
		if prompt then
			prompt.Enabled = not maxed
			prompt.ActionText = "+1 👥  " .. Format.short(Upgrades.cost("TeamSlots", level)) .. " 💰"
			prompt.ObjectText = owner.DisplayName
		end
	else
		pen:SetAttribute("OwnerId", 0)
		pen:SetAttribute("OwnerName", "")
		pen:SetAttribute("Count", 0)
		pen:SetAttribute("Slots", 0)
		if label then
			label.Text = "🏡"
		end
		if prompt then
			prompt.Enabled = false
		end
	end
end

local function indexOf(player: Player): number?
	for index, owner in owners do
		if owner == player then
			return index
		end
	end
	return nil
end

local function assign(player: Player)
	if indexOf(player) then
		return
	end
	for i = 1, #MapService:GetPens() do
		if not owners[i] then
			owners[i] = player
			player:SetAttribute("PenIndex", i)
			refreshSign(i)
			return
		end
	end
end

function PenService:GetPen(player: Player): Model?
	local index = indexOf(player)
	return if index then penByIndex(index) else nil
end

function PenService:Init()
	for _, pen in MapService:GetPens() do
		local index = pen:GetAttribute("PenIndex") :: number
		local sign = pen:FindFirstChild("PenSign")
		local prompt = sign and sign:FindFirstChild("ExpandPrompt") :: ProximityPrompt?
		if prompt then
			prompt.Triggered:Connect(function(player)
				if not RateLimiter:Check(player, "PenExpand", 3) then
					return
				end
				if owners[index] ~= player then
					DataService:Notify(player, "Err_NotYourPen", nil, "error")
					return
				end
				local result = ShopService:BuyUpgrade(player, "TeamSlots")
				if not result.ok and result.err then
					DataService:Notify(player, result.err, nil, "error")
				end
			end)
		end
	end

	DataService.Loaded:Connect(function(player)
		assign(player)
		local function refresh()
			local index = indexOf(player)
			if index then
				refreshSign(index)
			end
		end
		player:GetAttributeChangedSignal("TeamSlots"):Connect(refresh)
		player:GetAttributeChangedSignal("EquippedIds"):Connect(refresh)
		refresh()
	end)
	Players.PlayerRemoving:Connect(function(player)
		local index = indexOf(player)
		if index then
			owners[index] = nil
			refreshSign(index)
		end
	end)
end

return PenService
