--!strict
-- Barraca de iscas: cada isca é comprada uma vez e fica infinita. Comprar já equipa; dá para trocar entre
-- as iscas compradas pelo botão Equipar (ou pela barra embaixo da tela).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local ShopWindow = {}

local function owns(fruit: Fruits.Fruit): boolean
	return fruit.Infinite or (DataController:Get("OwnedBaits") or {})[fruit.Id] == true
end

function ShopWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Shop_Title"), Color3.fromHex("#E53935"))
	Components.Label({
		Text = T("Shop_Hint"),
		Color = Theme.Coins,
		Size = UDim2.fromScale(1, 0.07),
		MaxSize = 22,
		Parent = window.Content,
	})
	local scroll = Components.Scroll(window.Content, UDim2.fromScale(1, 0.92), UDim2.fromScale(0, 0.08))
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = scroll
	Components.FitCanvas(scroll, layout)

	local buttons: { [string]: TextButton } = {}

	for index, fruit in Fruits.List do
		local row = Components.Card(Theme.Panel)
		row.Name = fruit.Id
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -12, 0, 0)
		row.Parent = scroll
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 7
		-- altura vem da largura (com FitWithinMaxSize e altura 0 a linha ficava invisível)
		aspect.AspectType = Enum.AspectType.ScaleWithParentSize
		aspect.DominantAxis = Enum.DominantAxis.Width
		aspect.Parent = row

		-- Ícone em pixel art (fundo quadrado escuro); se faltar desenho, cai na bolinha de cor
		local iconHolder = Instance.new("Frame")
		iconHolder.AnchorPoint = Vector2.new(0, 0.5)
		iconHolder.Position = UDim2.fromScale(0.02, 0.5)
		iconHolder.Size = UDim2.fromScale(0.82, 0.82)
		iconHolder.SizeConstraint = Enum.SizeConstraint.RelativeYY
		iconHolder.BackgroundColor3 = Theme.Background
		iconHolder.Parent = row
		Theme.corner(iconHolder, 0.2)
		Theme.stroke(iconHolder, 2)
		local icon = PixelIcons.Create(fruit.Id)
		if icon then
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5)
			icon.Size = UDim2.fromScale(0.84, 0.84)
			icon.Parent = iconHolder
		else
			iconHolder.BackgroundColor3 = fruit.Color
		end

		Components.Label({
			Text = T(fruit.NameKey),
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.42, 0.42),
			Position = UDim2.fromScale(0.13, 0.08),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 26,
			Parent = row,
		})
		Components.Label({
			Text = T("Shop_Luck", { fruit.Luck })
				.. "   "
				.. T("Shop_Feed", { math.floor(fruit.Ease * 100 + 0.5) }),
			Color = Theme.SubText,
			Size = UDim2.fromScale(0.42, 0.3),
			Position = UDim2.fromScale(0.13, 0.52),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 18,
			Parent = row,
		})

		local button = Components.Button("", Theme.Success, function()
			if owns(fruit) then
				Components.Invoke("SelectFruit", fruit.Id)
			else
				Components.Invoke("BuyBait", fruit.Id)
			end
		end)
		button.Size = UDim2.fromScale(0.3, 0.7)
		button.Position = UDim2.fromScale(0.68, 0.15)
		button.Parent = row
		buttons[fruit.Id] = button
	end

	local function refresh()
		local coins = DataController:Get("Coins") or 0
		local selected = DataController:Get("SelectedFruit") or Fruits.DefaultId
		for _, fruit in Fruits.List do
			local button = buttons[fruit.Id]
			if fruit.Id == selected then
				button.Text = T("Shop_Equipped")
				Components.SetButtonColor(button, Theme.PanelLight)
			elseif owns(fruit) then
				button.Text = T("Shop_Equip")
				Components.SetButtonColor(button, Theme.Secondary)
			else
				button.Text = T("Shop_Buy", { Format.short(fruit.Price) })
				Components.SetButtonColor(
					button,
					if coins >= fruit.Price then Theme.Success else Theme.Disabled
				)
			end
		end
	end

	track(DataController:OnChanged("Coins", refresh))
	track(DataController:OnChanged("OwnedBaits", refresh))
	track(DataController:OnChanged("SelectedFruit", refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return ShopWindow
