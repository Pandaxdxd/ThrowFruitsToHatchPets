--!strict
-- Barraca de Iscas (Frutas) no estilo Dark Pixel-Voxel:
-- grade 2 colunas com retratos 3D voxel reais das frutas (Models/Fruits/<id>),
-- Dados da Sorte em blocos pixelados e botões Comprar/Equipar 3D.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local DiceIcons = require(script.Parent.DiceIcons)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local ShopWindow = {}

local function owns(fruit: Fruits.Fruit): boolean
	return fruit.Infinite or (DataController:Get("OwnedBaits") or {})[fruit.Id] == true
end

function ShopWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Shop_Title"), Color3.fromHex("#DF3838"), "apple")

	-- Faixa de aviso no topo ("cada isca é comprada uma vez e fica infinita")
	local hintCard = Components.Card(Theme.PanelDeep, Theme.Coins)
	hintCard.Size = UDim2.fromScale(1, 0.085)
	hintCard.Parent = window.Content
	local hintLbl = Components.Label({
		Text = T("Shop_Hint"),
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.94, 0.84),
		Position = UDim2.fromScale(0.03, 0.08),
		MaxSize = 20,
		Parent = hintCard,
	})
	hintLbl.ZIndex = 3

	-- Grade 2 colunas com retratos 3D reais das 8 frutas
	local scroll = Components.Scroll(window.Content, UDim2.fromScale(1, 0.89), UDim2.fromScale(0, 0.11))
	local grid = Components.ResponsiveGrid(scroll, 2, 0.34, 8)
	Components.FitCanvas(scroll, grid)

	local buttons: { [string]: TextButton } = {}
	local fruitModels: { { model: Model, base: CFrame, phase: number } } = {}

	for index, fruit in Fruits.List do
		local card = Components.Card(Theme.Panel, fruit.Color)
		card.Name = fruit.Id
		card.LayoutOrder = index
		card.Parent = scroll

		-- Nicho escuro pixelado com retrato 3D da fruta (Models/Fruits/<id>)
		local box = Instance.new("Frame")
		box.Name = "Portrait"
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = UDim2.fromScale(0.04, 0.5)
		box.Size = UDim2.fromScale(0.8, 0.8)
		box.SizeConstraint = Enum.SizeConstraint.RelativeYY
		box.BackgroundColor3 = Theme.darken(fruit.Color, 0.72)
		box.BorderSizePixel = 0
		box.ZIndex = 3
		box.Parent = card
		Theme.pixelCorner(box, 2)
		Theme.stroke(box, 2, fruit.Color)

		local innerRim = Instance.new("Frame")
		innerRim.BackgroundTransparency = 1
		innerRim.Position = UDim2.fromOffset(2, 2)
		innerRim.Size = UDim2.new(1, -4, 1, -4)
		innerRim.ZIndex = 4
		innerRim.Parent = box
		Theme.stroke(innerRim, 1.5, Theme.Stroke)

		local vp, model = Components.FruitViewport(fruit.Id, 0.94)
		if vp and model then
			vp.ZIndex = 3
			vp.Parent = box
			table.insert(fruitModels, { model = model, base = model:GetPivot(), phase = index * 0.65 })
		else
			local icon = PixelIcons.Create(fruit.Id)
			if icon then
				icon.AnchorPoint = Vector2.new(0.5, 0.5)
				icon.Position = UDim2.fromScale(0.5, 0.5)
				icon.Size = UDim2.fromScale(0.84, 0.84)
				icon.ZIndex = 3
				icon.Parent = box
			else
				box.BackgroundColor3 = fruit.Color
			end
		end

		local nameLbl = Components.Label({
			Text = T(fruit.NameKey),
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.62, 0.29),
			Position = UDim2.fromScale(0.35, 0.06),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 22,
			Parent = card,
		})
		nameLbl.ZIndex = 3

		local diceRow = DiceIcons.Row(fruit.Dice)
		diceRow.Size = UDim2.fromScale(0.6, 0.22)
		diceRow.Position = UDim2.fromScale(0.35, 0.36)
		diceRow.ZIndex = 3
		diceRow.Parent = card

		local button = Components.Button("", Theme.Success, function()
			if owns(fruit) then
				Components.Invoke("SelectFruit", fruit.Id)
			else
				Components.Invoke("BuyBait", fruit.Id)
			end
		end)
		button.Size = UDim2.fromScale(0.6, 0.32)
		button.Position = UDim2.fromScale(0.35, 0.62)
		button.ZIndex = 3
		button.Parent = card
		buttons[fruit.Id] = button
	end

	-- Rotação 3D suave nos retratos das frutas enquanto a janela está aberta
	local elapsed = 0
	track(RunService.RenderStepped:Connect(function(dt: number)
		if not window.IsOpen then
			return
		end
		elapsed += dt
		for _, item in fruitModels do
			item.model:PivotTo(item.base * CFrame.Angles(0, elapsed * 0.9 + item.phase, 0))
		end
	end))

	local function refresh()
		local coins = DataController:Get("Coins") or 0
		local selected = DataController:Get("SelectedFruit") or Fruits.DefaultId
		for _, fruit in Fruits.List do
			local button = buttons[fruit.Id]
			if fruit.Id == selected then
				button.Text = T("Shop_Equipped")
				Components.SetButtonColor(button, Theme.Disabled)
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
