--!strict
-- Loja Robux: Game Passes e Developer Products. ID 0: aparece só no Studio e simula a compra.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Localization = require(Shared.Localization)
local Monetization = require(Shared.Monetization)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local StoreWindow = {}

local priceCache: { [string]: number } = {}

local function fetchPrice(kind: string, id: number): number?
	local key = kind .. id
	if priceCache[key] then
		return priceCache[key]
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(
			id,
			if kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
		)
	end)
	if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
		priceCache[key] = info.PriceInRobux
		return info.PriceInRobux
	end
	return nil
end

function StoreWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Store_Title"), Color3.fromHex("#5CD65C"))
	local scroll = Components.Scroll(window.Content)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = scroll

	local order = 0
	local function header(text: string)
		order += 1
		local label = Components.Label({
			Text = text,
			Font = Theme.TitleFont,
			Color = Theme.Coins,
			Size = UDim2.new(1, -12, 0, 0),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 30,
			Parent = scroll,
		})
		label.LayoutOrder = order
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 14
		aspect.Parent = label
	end

	type Item = { kind: string, id: string, robloxId: number, button: TextButton }
	local items: { Item } = {}

	local function itemRow(
		kind: string,
		id: string,
		robloxId: number,
		emoji: string,
		nameKey: string,
		descKey: string
	)
		if robloxId == 0 and not Config.DevMode then
			return
		end
		order += 1
		local row = Components.Card(Theme.Panel)
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -12, 0, 0)
		row.Parent = scroll
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 7
		aspect.Parent = row
		local icon = Components.Label({
			Text = emoji,
			Size = UDim2.fromScale(0.75, 0.75),
			Position = UDim2.fromScale(0.015, 0.125),
			MaxSize = 50,
			Stroke = false,
			Parent = row,
		})
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		Components.Label({
			Text = T(nameKey),
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.52, 0.45),
			Position = UDim2.fromScale(0.13, 0.08),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 26,
			Parent = row,
		})
		Components.Label({
			Text = T(descKey),
			Color = Theme.SubText,
			Size = UDim2.fromScale(0.52, 0.32),
			Position = UDim2.fromScale(0.13, 0.55),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 18,
			Parent = row,
		})
		local button = Components.Button("…", Theme.Success, function()
			if kind == "pass" and DataController:HasPass(id) then
				return
			end
			if robloxId == 0 then
				Components.Invoke("DevSimulatePurchase", kind, id)
			elseif kind == "pass" then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, robloxId)
			else
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, robloxId)
			end
		end)
		button.Size = UDim2.fromScale(0.3, 0.7)
		button.Position = UDim2.fromScale(0.68, 0.15)
		button.Parent = row
		table.insert(items, { kind = kind, id = id, robloxId = robloxId, button = button })
	end

	header(T("Store_Passes"))
	for _, pass in Monetization.Passes do
		itemRow("pass", pass.Id, pass.GamePassId, pass.Emoji, pass.NameKey, pass.DescKey)
	end
	header(T("Store_Products"))
	for _, product in Monetization.Products do
		itemRow("product", product.Id, product.ProductId, product.Emoji, product.NameKey, product.DescKey)
	end

	local function refresh()
		for _, item in items do
			if item.kind == "pass" and DataController:HasPass(item.id) then
				item.button.Text = T("Store_Owned")
				Components.SetButtonColor(item.button, Theme.Disabled)
			elseif item.robloxId == 0 then
				item.button.Text = T("Store_Test")
				Components.SetButtonColor(item.button, Theme.Secondary)
			else
				Components.SetButtonColor(item.button, Theme.Success)
				task.spawn(function()
					local price = fetchPrice(item.kind, item.robloxId)
					item.button.Text = if price then T("Store_Robux", { price }) else "R$"
				end)
			end
		end
	end

	track(DataController.PassesChanged:Connect(refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return StoreWindow
