--!strict
-- Game Passes e Developer Products. ProcessReceipt idempotente: só retorna PurchaseGranted depois de salvar.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Formulas = require(Shared.Formulas)
local Monetization = require(Shared.Monetization)
local Signal = require(Shared.Util.Signal)

local DataService = require(script.Parent.DataService)
local RateLimiter = require(script.Parent.RateLimiter)

local MonetizationService = {
	PassesChanged = Signal.new(), -- (player)
}

local owned: { [Player]: { [string]: boolean } } = {}

local function publish(player: Player)
	local list = {}
	for id, has in owned[player] or {} do
		if has then
			table.insert(list, id)
		end
	end
	player:SetAttribute("Passes", HttpService:JSONEncode(list))
end

function MonetizationService:HasPass(player: Player, passId: string): boolean
	local passes = owned[player]
	return passes ~= nil and passes[passId] == true
end

function MonetizationService:GetPasses(player: Player): { [string]: boolean }
	return table.clone(owned[player] or {})
end

function MonetizationService:GrantPass(player: Player, passId: string)
	if not Monetization.PassById[passId] then
		return
	end
	owned[player] = owned[player] or {}
	if owned[player][passId] then
		return
	end
	owned[player][passId] = true
	publish(player)
	MonetizationService.PassesChanged:Fire(player)
end

local function grantProduct(player: Player, productId: string): boolean
	local data = DataService:Get(player)
	if not data then
		return false
	end
	local passes = MonetizationService:GetPasses(player)
	if productId == "CoinsSmall" then
		local amount = math.max(500, math.floor(Formulas.totalIncome(data, passes) * 600))
		DataService:AddCoins(player, amount)
	elseif productId == "CoinsBig" then
		local amount = math.max(5000, math.floor(Formulas.totalIncome(data, passes) * 3600))
		DataService:AddCoins(player, amount)
	elseif productId == "GoldenApples10" then
		-- Libera a isca Maçã Dourada para sempre (e equipa)
		data.OwnedBaits.golden_apple = true
		data.SelectedFruit = "golden_apple"
		DataService:Replicate(player, "OwnedBaits")
		DataService:Replicate(player, "SelectedFruit")
	elseif productId == "CosmicFruits5" then
		data.OwnedBaits.cosmic_fruit = true
		data.SelectedFruit = "cosmic_fruit"
		DataService:Replicate(player, "OwnedBaits")
		DataService:Replicate(player, "SelectedFruit")
	else
		return false
	end
	local product = Monetization.ProductById[productId]
	DataService:Notify(player, "Ok_Purchase", { { key = product.NameKey } }, "success")
	return true
end

local function checkOwnership(player: Player)
	owned[player] = owned[player] or {}
	for _, pass in Monetization.Passes do
		if pass.GamePassId ~= 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.GamePassId)
			end)
			if ok and has then
				owned[player][pass.Id] = true
			end
		end
	end
	publish(player)
	MonetizationService.PassesChanged:Fire(player)
end

local function processReceipt(receiptInfo: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player or not DataService:IsLoaded(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(receiptInfo.PurchaseId)

	if DataService:HasReceipt(player, purchaseId) then
		-- Já concedido antes (talvez o save tenha falhado): só confirma depois de salvar.
		if DataService:SaveNow(player) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local productKey: string? = nil
	for _, product in Monetization.Products do
		if product.ProductId ~= 0 and product.ProductId == receiptInfo.ProductId then
			productKey = product.Id
			break
		end
	end
	if not productKey then
		warn("[MonetizationService] Produto desconhecido: " .. tostring(receiptInfo.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if not grantProduct(player, productKey) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	DataService:MarkReceipt(player, purchaseId)
	if DataService:SaveNow(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function MonetizationService:Init()
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, purchased)
		if not purchased then
			return
		end
		for _, pass in Monetization.Passes do
			if pass.GamePassId ~= 0 and pass.GamePassId == gamePassId then
				MonetizationService:GrantPass(player, pass.Id)
				DataService:Notify(player, "Ok_Purchase", { { key = pass.NameKey } }, "success")
			end
		end
	end)

	-- Simulação de compra no Studio (itens com ID 0)
	RateLimiter:BindFunction("DevSimulatePurchase", function(player, kind, id)
		if not Config.DevMode then
			return { ok = false, err = "Err_Unavailable" }
		end
		if typeof(kind) ~= "string" or typeof(id) ~= "string" then
			return { ok = false, err = "Err_Generic" }
		end
		if kind == "pass" and Monetization.PassById[id] then
			MonetizationService:GrantPass(player, id)
			DataService:Notify(
				player,
				"Ok_Purchase",
				{ { key = Monetization.PassById[id].NameKey } },
				"success"
			)
			return { ok = true }
		elseif kind == "product" and Monetization.ProductById[id] then
			return { ok = grantProduct(player, id) }
		end
		return { ok = false, err = "Err_NotFound" }
	end)

	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
end

function MonetizationService:Start()
	Players.PlayerAdded:Connect(checkOwnership)
	for _, player in Players:GetPlayers() do
		task.spawn(checkOwnership, player)
	end
end

return MonetizationService
