--!strict
-- Barraca de Iscas (Frutas) no estilo do Figma ("Componentes da Doca"):
-- cabeçalho creme com saldo ao vivo, faixa de aviso pergaminho e grade de cartões creme
-- com retratos 3D giratórios (Models/Fruits/<id>), Dados da Sorte e botões pastéis táteis.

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

local function mountHeaderCoinPill(titleBar: Frame): TextLabel
	local pill = Instance.new("Frame")
	pill.Name = "CoinsPill"
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(0.982, -66, 0.48, 0)
	pill.Size = UDim2.fromScale(0.18, 0.6)
	pill.BackgroundColor3 = Theme.Panel
	pill.BorderSizePixel = 0
	pill.ZIndex = 5
	pill.Parent = titleBar
	Theme.corner(pill, nil, 10)
	Theme.stroke(pill, 2.2, Theme.Stroke)
	Theme.gradient(pill, Theme.PanelLight, Theme.Background)

	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(96, 26)
	limit.MaxSize = Vector2.new(185, 48)
	limit.Parent = pill

	local coinIcon = PixelIcons.Create("coin")
	if coinIcon then
		coinIcon.AnchorPoint = Vector2.new(0, 0.5)
		coinIcon.Position = UDim2.fromScale(0.07, 0.5)
		coinIcon.Size = UDim2.fromScale(0.68, 0.68)
		coinIcon.ZIndex = 6
		coinIcon.Parent = pill
	end

	local lbl = Components.Label({
		Name = "Amount",
		Text = "0",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.68, 0.78),
		Position = UDim2.fromScale(0.28, 0.11),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 22,
		Stroke = true,
		Parent = pill,
	})
	lbl.ZIndex = 6
	return lbl
end

function ShopWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Shop_Title"), Theme.Error, "apple", T("Shop_Eyebrow"))
	local headerCoins = mountHeaderCoinPill(window.TitleBar)

	-- Faixa superior com dica + contagem de iscas
	local hintBar = Instance.new("Frame")
	hintBar.Name = "HintBar"
	hintBar.BackgroundColor3 = Theme.PanelDeep
	hintBar.BorderSizePixel = 0
	hintBar.Size = UDim2.fromScale(1, 0.082)
	hintBar.Parent = window.Content
	Theme.corner(hintBar, nil, 9)
	Theme.stroke(hintBar, 2, Theme.Stroke)

	local hintLbl = Components.Label({
		Text = T("Shop_Hint"),
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.74, 0.8),
		Position = UDim2.fromScale(0.025, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 18,
		Stroke = false,
		Parent = hintBar,
	})
	hintLbl.ZIndex = 3

	local countLbl = Components.Label({
		Text = T("Shop_CatalogCount", { #Fruits.List }),
		Font = Theme.TextFont,
		Color = Theme.Eyebrow,
		Size = UDim2.fromScale(0.21, 0.72),
		Position = UDim2.fromScale(0.765, 0.14),
		XAlign = Enum.TextXAlignment.Right,
		MaxSize = 14,
		Stroke = false,
		Parent = hintBar,
	})
	countLbl.ZIndex = 3

	-- Grade 2 colunas de cartões creme com retratos 3D das 8 frutas
	local scroll = Components.Scroll(window.Content, UDim2.fromScale(1, 0.89), UDim2.fromScale(0, 0.108))
	local grid = Components.ResponsiveGrid(scroll, 2, 0.35, 9)
	Components.FitCanvas(scroll, grid)

	type Row = { button: TextButton, card: Frame, stroke: UIStroke }
	local rows: { [string]: Row } = {}
	local fruitModels: { { model: Model, base: CFrame, phase: number } } = {}

	for index, fruit in Fruits.List do
		local card = Components.Card(Theme.Cream)
		card.Name = fruit.Id
		card.LayoutOrder = index
		card.Parent = scroll
		local cardStroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke

		-- Nicho escuro tingido para o retrato 3D da fruta (Models/Fruits/<id>)
		local box = Instance.new("Frame")
		box.Name = "Portrait"
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = UDim2.fromScale(0.035, 0.5)
		box.Size = UDim2.fromScale(0.8, 0.8)
		box.SizeConstraint = Enum.SizeConstraint.RelativeYY
		box.BackgroundColor3 = Theme.darken(fruit.Color, 0.52):Lerp(Theme.Panel, 0.42)
		box.BorderSizePixel = 0
		box.ClipsDescendants = true
		box.ZIndex = 3
		box.Parent = card
		Theme.corner(box, nil, 10)
		Theme.stroke(box, 2.2, Theme.Stroke)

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
				icon.Size = UDim2.fromScale(0.8, 0.8)
				icon.ZIndex = 3
				icon.Parent = box
			end
		end

		local nameLbl = Components.Label({
			Text = T(fruit.NameKey),
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(0.62, 0.28),
			Position = UDim2.fromScale(0.34, 0.07),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 22,
			Stroke = false,
			Parent = card,
		})
		nameLbl.ZIndex = 3

		local diceRow = DiceIcons.Row(fruit.Dice)
		diceRow.Size = UDim2.fromScale(0.61, 0.22)
		diceRow.Position = UDim2.fromScale(0.34, 0.365)
		diceRow.ZIndex = 3
		diceRow.Parent = card

		local button = Components.Button("", Theme.Coins, function()
			if owns(fruit) then
				Components.Invoke("SelectFruit", fruit.Id)
			else
				Components.Invoke("BuyBait", fruit.Id)
			end
		end)
		button.Size = UDim2.fromScale(0.61, 0.31)
		button.Position = UDim2.fromScale(0.34, 0.62)
		button.ZIndex = 3
		button.Parent = card

		rows[fruit.Id] = { button = button, card = card, stroke = cardStroke }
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
		headerCoins.Text = Format.short(coins)
		local selected = DataController:Get("SelectedFruit") or Fruits.DefaultId
		for _, fruit in Fruits.List do
			local row = rows[fruit.Id]
			if fruit.Id == selected then
				row.card.BackgroundColor3 = Color3.fromHex("#E2FBE8")
				row.stroke.Color = Theme.Success
				row.stroke.Thickness = 3.2
				Theme.pixelBevel(row.card, Color3.fromHex("#E2FBE8"), 3)
				row.button.Text = T("Shop_Equipped")
				Components.SetButtonColor(row.button, Theme.Success)
			elseif owns(fruit) then
				row.card.BackgroundColor3 = Theme.Cream
				row.stroke.Color = Theme.Stroke
				row.stroke.Thickness = 2.4
				Theme.pixelBevel(row.card, Theme.Cream, 3)
				row.button.Text = T("Shop_Equip")
				Components.SetButtonColor(row.button, Theme.Secondary)
			else
				row.card.BackgroundColor3 = Theme.Cream
				row.stroke.Color = Theme.Stroke
				row.stroke.Thickness = 2.4
				Theme.pixelBevel(row.card, Theme.Cream, 3)
				row.button.Text = T("Shop_Buy", { Format.short(fruit.Price) })
				Components.SetButtonColor(
					row.button,
					if coins >= fruit.Price then Theme.Coins else Theme.Disabled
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
