--!strict
-- Loja de Varas no estilo do Figma (Frame 2/4 — "EQUIPAMENTOS DA DOCA / Loja de Varas"):
-- cabeçalho creme com pílula de moedas ao vivo, coluna esquerda creme "01 / SEU EQUIPAMENTO"
-- com vitrine 3D da vara equipada + selo "EQUIPADA" + barra dourada de Sorte,
-- e coluna direita "02 / CATÁLOGO" em grade 3 colunas de cartões creme com retratos 3D girando.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Localization = require(Shared.Localization)
local Rods = require(Shared.Rods)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local RodShopWindow = {}

type Spin = { model: Model, base: CFrame, center: Vector3 }

local function spinEntry(model: Model): Spin
	local cf = model:GetBoundingBox()
	return { model = model, base = model:GetPivot(), center = cf.Position }
end

local function spin(item: Spin, angle: number)
	local c = item.center
	item.model:PivotTo(CFrame.new(c) * CFrame.Angles(0, angle, 0) * CFrame.new(-c) * item.base)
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

local function rodWellColor(rod: Rods.Rod): Color3
	return Theme.darken(rod.Color, 0.5):Lerp(Color3.fromHex("#1B4955"), 0.48)
end

function RodShopWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Rods_Title"), Theme.Secondary, "rod", T("Rods_Eyebrow"))
	local headerCoins = mountHeaderCoinPill(window.TitleBar)

	-- ========================================================================
	-- COLUNA ESQUERDA: 01 / SEU EQUIPAMENTO (Cartão creme alto)
	-- ========================================================================
	local hero = Components.Card(Theme.Cream)
	hero.Name = "EquippedShowcase"
	hero.Position = UDim2.fromScale(0, 0)
	hero.Size = UDim2.fromScale(0.325, 1)
	hero.Parent = window.Content

	local heroEyebrow = Components.Label({
		Name = "Eyebrow",
		Text = T("Rods_YourGear"),
		Font = Theme.TextFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.88, 0.052),
		Position = UDim2.fromScale(0.06, 0.028),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 12,
		Stroke = false,
		Parent = hero,
	})
	heroEyebrow.ZIndex = 3

	local heroWell = Instance.new("Frame")
	heroWell.Name = "HeroPortrait"
	heroWell.Position = UDim2.fromScale(0.06, 0.092)
	heroWell.Size = UDim2.fromScale(0.88, 0.54)
	heroWell.BackgroundColor3 = Color3.fromHex("#1B4955")
	heroWell.BorderSizePixel = 0
	heroWell.ClipsDescendants = true
	heroWell.ZIndex = 3
	heroWell.Parent = hero
	Theme.corner(heroWell, nil, 11)
	Theme.stroke(heroWell, 2.2, Theme.Stroke)

	local heroViewportHolder = Instance.new("Frame")
	heroViewportHolder.Name = "ViewportHolder"
	heroViewportHolder.BackgroundTransparency = 1
	heroViewportHolder.Size = UDim2.fromScale(1, 1)
	heroViewportHolder.ZIndex = 3
	heroViewportHolder.Parent = heroWell

	-- Selo verde menta "EQUIPADA" no topo esquerdo da vitrine (igual ao Figma!)
	local eqBadge = Instance.new("Frame")
	eqBadge.Name = "EquippedBadge"
	eqBadge.Position = UDim2.fromScale(0.05, 0.05)
	eqBadge.Size = UDim2.fromScale(0.46, 0.125)
	eqBadge.BackgroundColor3 = Theme.Success
	eqBadge.BorderSizePixel = 0
	eqBadge.ZIndex = 6
	eqBadge.Parent = heroWell
	Theme.corner(eqBadge, nil, 7)
	Theme.stroke(eqBadge, 1.8, Theme.Stroke)

	local checkIco = PixelIcons.Create("check")
	if checkIco then
		checkIco.AnchorPoint = Vector2.new(0, 0.5)
		checkIco.Position = UDim2.fromScale(0.08, 0.5)
		checkIco.Size = UDim2.fromScale(0.62, 0.62)
		checkIco.ZIndex = 7
		checkIco.Parent = eqBadge
	end

	local eqBadgeLbl = Components.Label({
		Text = string.upper(T("Rods_Equipped")),
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.68, 0.8),
		Position = UDim2.fromScale(0.28, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 12,
		Stroke = false,
		Parent = eqBadge,
	})
	eqBadgeLbl.ZIndex = 7

	local currentName = Components.Label({
		Name = "CurrentName",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.88, 0.082),
		Position = UDim2.fromScale(0.06, 0.655),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 26,
		Stroke = false,
		Parent = hero,
	})
	currentName.ZIndex = 3

	local trainHint = Components.Label({
		Name = "TrainHint",
		Text = T("Rods_TrainHint"),
		Font = Theme.TextFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.88, 0.092),
		Position = UDim2.fromScale(0.06, 0.74),
		XAlign = Enum.TextXAlignment.Left,
		YAlign = Enum.TextYAlignment.Top,
		MaxSize = 13,
		Stroke = false,
		Parent = hero,
	})
	trainHint.ZIndex = 3

	-- Pílula dourada de Sorte embaixo do cartão esquerdo (Figma Frame 2/4)
	local luckPill = Instance.new("Frame")
	luckPill.Name = "LuckPill"
	luckPill.Position = UDim2.fromScale(0.06, 0.848)
	luckPill.Size = UDim2.fromScale(0.88, 0.115)
	luckPill.BackgroundColor3 = Theme.Coins
	luckPill.BorderSizePixel = 0
	luckPill.ZIndex = 3
	luckPill.Parent = hero
	Theme.corner(luckPill, nil, 9)
	Theme.stroke(luckPill, 2.2, Theme.Stroke)
	Theme.pixelBevel(luckPill, Theme.Coins, 3)

	local starIco = PixelIcons.Create("star")
	if starIco then
		starIco.AnchorPoint = Vector2.new(0, 0.5)
		starIco.Position = UDim2.fromScale(0.06, 0.48)
		starIco.Size = UDim2.fromScale(0.62, 0.62)
		starIco.ZIndex = 4
		starIco.Parent = luckPill
	end

	local currentLuck = Components.Label({
		Name = "CurrentLuck",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.74, 0.78),
		Position = UDim2.fromScale(0.22, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 20,
		Stroke = false,
		Parent = luckPill,
	})
	currentLuck.ZIndex = 4

	-- ========================================================================
	-- COLUNA DIREITA: 02 / CATÁLOGO (grade 3 colunas de cartões creme)
	-- ========================================================================
	local rightCol = Instance.new("Frame")
	rightCol.Name = "CatalogColumn"
	rightCol.BackgroundTransparency = 1
	rightCol.Position = UDim2.fromScale(0.345, 0)
	rightCol.Size = UDim2.fromScale(0.655, 1)
	rightCol.Parent = window.Content

	Components.Label({
		Name = "CatalogEyebrow",
		Text = T("Rods_Catalog"),
		Font = Theme.TextFont,
		Color = Theme.Eyebrow,
		Size = UDim2.fromScale(0.6, 0.05),
		Position = UDim2.fromScale(0.005, 0.005),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 13,
		Stroke = false,
		Parent = rightCol,
	})

	Components.Label({
		Name = "CatalogCount",
		Text = T("Rods_Count", { #Rods.List }),
		Font = Theme.TextFont,
		Color = Theme.Eyebrow,
		Size = UDim2.fromScale(0.38, 0.05),
		Position = UDim2.fromScale(0.615, 0.005),
		XAlign = Enum.TextXAlignment.Right,
		MaxSize = 13,
		Stroke = false,
		Parent = rightCol,
	})

	local scroll = Components.Scroll(rightCol, UDim2.fromScale(1, 0.935), UDim2.fromScale(0, 0.065))
	local grid = Components.ResponsiveGrid(scroll, 3, 1.08, 8)
	Components.FitCanvas(scroll, grid)

	type Row = { button: TextButton, luck: TextLabel, card: Frame, stroke: UIStroke }
	local rows: { [string]: Row } = {}
	local rodModels: { Spin } = {}

	for _, rod in Rods.List do
		local card = Components.Card(Theme.Cream)
		card.Name = rod.Id
		card.LayoutOrder = rod.Order
		card.Parent = scroll
		local cardStroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke

		-- Janela escura tingida do modelo 3D no topo do cartão (igual ao Figma Frame 2/4!)
		local well = Instance.new("Frame")
		well.Name = "Portrait"
		well.Position = UDim2.fromScale(0.055, 0.05)
		well.Size = UDim2.fromScale(0.89, 0.47)
		well.BackgroundColor3 = rodWellColor(rod)
		well.BorderSizePixel = 0
		well.ClipsDescendants = true
		well.ZIndex = 3
		well.Parent = card
		Theme.corner(well, nil, 8)
		Theme.stroke(well, 2, Theme.Stroke)

		local vp, model = Components.RodViewport(rod.Id, 1.06)
		if vp and model then
			vp.ZIndex = 3
			vp.Parent = well
			table.insert(rodModels, spinEntry(model))
		else
			local fallback = PixelIcons.Rod(rod.Color, rod.Accent, rod.Neon)
			fallback.AnchorPoint = Vector2.new(0.5, 0.5)
			fallback.Position = UDim2.fromScale(0.5, 0.5)
			fallback.Size = UDim2.fromScale(0.76, 0.76)
			fallback.ZIndex = 3
			fallback.Parent = well
		end

		local nameLbl = Components.Label({
			Name = "RodName",
			Text = T(rod.NameKey),
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(0.89, 0.13),
			Position = UDim2.fromScale(0.055, 0.545),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 18,
			Stroke = false,
			Parent = card,
		})
		nameLbl.ZIndex = 3

		local miniStar = PixelIcons.Create("star")
		if miniStar then
			miniStar.AnchorPoint = Vector2.new(0, 0.5)
			miniStar.Position = UDim2.fromScale(0.055, 0.715)
			miniStar.Size = UDim2.fromScale(0.085, 0.085)
			miniStar.ZIndex = 3
			miniStar.Parent = card
		end

		local luckLbl = Components.Label({
			Name = "Luck",
			Text = "",
			Font = Theme.TextFont,
			Color = Theme.InkMuted,
			Size = UDim2.fromScale(0.76, 0.1),
			Position = UDim2.fromScale(0.165, 0.665),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 13,
			Stroke = false,
			Parent = card,
		})
		luckLbl.ZIndex = 3

		local button = Components.Button("", Theme.Coins, function()
			local owned = DataController:Get("OwnedRods") or {}
			if owned[rod.Id] then
				Components.Invoke("EquipRod", rod.Id)
			else
				Components.Invoke("BuyRod", rod.Id)
			end
		end)
		button.Size = UDim2.fromScale(0.89, 0.175)
		button.Position = UDim2.fromScale(0.055, 0.785)
		button.ZIndex = 3
		button.Parent = card

		rows[rod.Id] = { button = button, luck = luckLbl, card = card, stroke = cardStroke }
	end

	local heroRodId: string? = nil
	local heroSpin: Spin? = nil

	local function refreshHeroModel(rod: Rods.Rod)
		if heroRodId == rod.Id then
			return
		end
		heroRodId = rod.Id
		heroSpin = nil
		heroViewportHolder:ClearAllChildren()
		heroWell.BackgroundColor3 = rodWellColor(rod)

		local vp, model = Components.RodViewport(rod.Id, 1.0)
		if vp and model then
			vp.ZIndex = 3
			vp.Parent = heroViewportHolder
			heroSpin = spinEntry(model)
		else
			local fallback = PixelIcons.Rod(rod.Color, rod.Accent, rod.Neon)
			fallback.AnchorPoint = Vector2.new(0.5, 0.5)
			fallback.Position = UDim2.fromScale(0.5, 0.5)
			fallback.Size = UDim2.fromScale(0.8, 0.8)
			fallback.ZIndex = 3
			fallback.Parent = heroViewportHolder
		end
	end

	local function refresh()
		local data = DataController:Get()
		if not data then
			return
		end
		local coins = data.Coins or 0
		headerCoins.Text = Format.short(coins)

		local owned = data.OwnedRods or {}
		local equipped = Rods.get(data.EquippedRod or "") or Rods.get(Rods.DefaultId) :: Rods.Rod
		currentName.Text = T(equipped.NameKey)
		currentLuck.Text = T("Rods_Luck", { equipped.Luck })
		trainHint.Text = T("Rods_TrainHint")
		refreshHeroModel(equipped)

		for _, rod in Rods.List do
			local row = rows[rod.Id]
			row.luck.Text = T("Rods_Luck", { rod.Luck })
			if rod.Id == equipped.Id then
				row.card.BackgroundColor3 = Color3.fromHex("#E2FBE8")
				row.stroke.Color = Theme.Success
				row.stroke.Thickness = 3.2
				Theme.pixelBevel(row.card, Color3.fromHex("#E2FBE8"), 3)
				row.button.Text = T("Rods_Equipped")
				Components.SetButtonColor(row.button, Theme.Success)
			elseif owned[rod.Id] then
				row.card.BackgroundColor3 = Theme.Cream
				row.stroke.Color = Theme.Stroke
				row.stroke.Thickness = 2.4
				Theme.pixelBevel(row.card, Theme.Cream, 3)
				row.button.Text = T("Rods_Equip")
				Components.SetButtonColor(row.button, Theme.Secondary)
			else
				row.card.BackgroundColor3 = Theme.Cream
				row.stroke.Color = Theme.Stroke
				row.stroke.Thickness = 2.4
				Theme.pixelBevel(row.card, Theme.Cream, 3)
				row.button.Text = if rod.Price == 0
					then T("Rods_Free")
					else T("Rods_Buy", { Format.short(rod.Price) })
				Components.SetButtonColor(
					row.button,
					if coins >= rod.Price then Theme.Coins else Theme.Disabled
				)
			end
		end
	end

	-- Varas girando em volta do próprio centro enquanto a janela está aberta
	local spinTime = 0
	track(RunService.RenderStepped:Connect(function(dt: number)
		if not window.IsOpen then
			return
		end
		spinTime += dt
		for _, item in rodModels do
			spin(item, spinTime * 0.9)
		end
		if heroSpin then
			spin(heroSpin, math.sin(spinTime * 1.4) * 0.45)
		end
	end))

	track(DataController:OnChanged("Coins", refresh))
	track(DataController:OnChanged("OwnedRods", refresh))
	track(DataController:OnChanged("EquippedRod", refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return RodShopWindow
