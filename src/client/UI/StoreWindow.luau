--!strict
-- Loja Robux no estilo do Figma ("Componentes da Doca"):
-- cabeçalho creme com badge dourado, seções em barra oceânica, cartões pergaminho creme
-- com ícones pixel art em nichos pastéis e botões táteis.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Localization = require(Shared.Localization)
local Monetization = require(Shared.Monetization)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local StoreWindow = {}

local ITEM_ICONS: { [string]: string } = {
	DoubleLuck = "clover",
	DoubleCoins = "coin",
	AutoThrow = "bolt",
	ExtraSlots = "home",
	BigBackpack = "bag",
	CoinsSmall = "coin_bag",
	CoinsBig = "coin_chest",
	GoldenApples10 = "golden_apple",
	CosmicFruits5 = "cosmic_fruit",
}

local ITEM_ACCENTS: { [string]: Color3 } = {
	DoubleLuck = Theme.Lime,
	DoubleCoins = Theme.Coins,
	AutoThrow = Theme.Secondary,
	ExtraSlots = Theme.Lavender,
	BigBackpack = Theme.Accent,
	CoinsSmall = Theme.Coins,
	CoinsBig = Theme.Sky,
	GoldenApples10 = Theme.Coins,
	CosmicFruits5 = Theme.Lavender,
}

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
	local window = Components.Window(T("Store_Title"), Theme.Coins, "store", T("Store_Eyebrow"))
	local scroll = Components.Scroll(window.Content)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 9)
	layout.Parent = scroll
	Components.FitCanvas(scroll, layout)

	local order = 0
	local function header(text: string, color: Color3)
		order += 1
		local bar = Instance.new("Frame")
		bar.Name = "SectionHeader_" .. order
		bar.LayoutOrder = order
		bar.BackgroundColor3 = Theme.PanelDeep
		bar.BorderSizePixel = 0
		bar.Size = UDim2.new(1, -12, 0, 0)
		bar.Parent = scroll
		Theme.corner(bar, nil, 8)
		Theme.stroke(bar, 2, Theme.Stroke)

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 15
		aspect.AspectType = Enum.AspectType.ScaleWithParentSize
		aspect.DominantAxis = Enum.DominantAxis.Width
		aspect.Parent = bar

		Components.Label({
			Text = string.upper(text),
			Font = Theme.TitleFont,
			Color = color,
			Size = UDim2.fromScale(0.94, 0.78),
			Position = UDim2.fromScale(0.03, 0.11),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 18,
			Stroke = false,
			Parent = bar,
		})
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
		local accent = ITEM_ACCENTS[id] or Theme.Success
		local row = Components.Card(Theme.Cream)
		row.Name = "StoreItem_" .. id
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -12, 0, 0)
		row.Parent = scroll

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 6.3
		aspect.AspectType = Enum.AspectType.ScaleWithParentSize
		aspect.DominantAxis = Enum.DominantAxis.Width
		aspect.Parent = row

		local iconBox = Instance.new("Frame")
		iconBox.Name = "IconBox"
		iconBox.BackgroundColor3 = accent
		iconBox.BorderSizePixel = 0
		iconBox.AnchorPoint = Vector2.new(0, 0.5)
		iconBox.Position = UDim2.fromScale(0.025, 0.5)
		iconBox.Size = UDim2.fromScale(0.74, 0.74)
		iconBox.SizeConstraint = Enum.SizeConstraint.RelativeYY
		iconBox.ZIndex = 3
		iconBox.Parent = row
		Theme.corner(iconBox, nil, 10)
		Theme.stroke(iconBox, 2, Theme.Stroke)

		local pixelArt = ITEM_ICONS[id] and PixelIcons.Create(ITEM_ICONS[id]) or nil
		if pixelArt then
			pixelArt.AnchorPoint = Vector2.new(0.5, 0.5)
			pixelArt.Position = UDim2.fromScale(0.5, 0.5)
			pixelArt.Size = UDim2.fromScale(0.72, 0.72)
			pixelArt.ZIndex = 4
			pixelArt.Parent = iconBox
		else
			local fallback = Components.Label({
				Text = emoji,
				Color = Theme.Ink,
				Size = UDim2.fromScale(0.85, 0.85),
				Position = UDim2.fromScale(0.075, 0.075),
				MaxSize = 40,
				Stroke = false,
				Parent = iconBox,
			})
			fallback.ZIndex = 4
		end

		local titleLbl = Components.Label({
			Text = T(nameKey),
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(0.52, 0.42),
			Position = UDim2.fromScale(0.15, 0.1),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 23,
			Stroke = false,
			Parent = row,
		})
		titleLbl.ZIndex = 3

		local descLbl = Components.Label({
			Text = T(descKey),
			Color = Theme.InkMuted,
			Size = UDim2.fromScale(0.52, 0.34),
			Position = UDim2.fromScale(0.15, 0.54),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 16,
			Stroke = false,
			Parent = row,
		})
		descLbl.ZIndex = 3

		local button = Components.Button("…", Theme.Coins, function()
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
		button.Size = UDim2.fromScale(0.285, 0.68)
		button.Position = UDim2.fromScale(0.695, 0.16)
		button.ZIndex = 3
		button.Parent = row

		table.insert(items, { kind = kind, id = id, robloxId = robloxId, button = button })
	end

	header(T("Store_Passes"), Theme.Coins)
	for _, pass in Monetization.Passes do
		itemRow("pass", pass.Id, pass.GamePassId, pass.Emoji, pass.NameKey, pass.DescKey)
	end
	header(T("Store_Products"), Theme.Eyebrow)
	for _, product in Monetization.Products do
		itemRow("product", product.Id, product.ProductId, product.Emoji, product.NameKey, product.DescKey)
	end

	local function refresh()
		for _, item in items do
			if item.kind == "pass" and DataController:HasPass(item.id) then
				item.button.Text = T("Store_Owned")
				Components.SetButtonColor(item.button, Theme.Success)
			elseif item.robloxId == 0 then
				item.button.Text = T("Store_Test")
				Components.SetButtonColor(item.button, Theme.Secondary)
			else
				Components.SetButtonColor(item.button, Theme.Coins)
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
