--!strict
-- Loja de Varas no estilo Dark Pixel-Voxel:
-- destaque no topo com a vara equipada girando em 3D (ViewportFrame real de Models/Rods),
-- seguido por grade 2 colunas com retratos 3D voxel de todas as 16 varas, sorte e botão Comprar/Equipar.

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

-- Moldura escura pixelada com retrato 3D voxel da vara (Models/Rods/<id>) + fallback pixel art
local function mountRodPortrait(parent: Instance, rod: Rods.Rod): Model?
	local box = Instance.new("Frame")
	box.Name = "Portrait"
	box.AnchorPoint = Vector2.new(0, 0.5)
	box.Position = UDim2.fromScale(0.04, 0.5)
	box.Size = UDim2.fromScale(0.8, 0.8)
	box.SizeConstraint = Enum.SizeConstraint.RelativeYY
	box.BackgroundColor3 = Theme.darken(rod.Color, 0.72)
	box.BorderSizePixel = 0
	box.ZIndex = 3
	box.Parent = parent
	Theme.pixelCorner(box, 2)
	Theme.stroke(box, 2, if rod.Neon then rod.Accent else rod.Color)

	local innerRim = Instance.new("Frame")
	innerRim.BackgroundTransparency = 1
	innerRim.Position = UDim2.fromOffset(2, 2)
	innerRim.Size = UDim2.new(1, -4, 1, -4)
	innerRim.ZIndex = 4
	innerRim.Parent = box
	Theme.stroke(innerRim, 1.5, Theme.Stroke)

	local vp, model = Components.RodViewport(rod.Id, 1.06)
	if vp then
		vp.ZIndex = 3
		vp.Parent = box
		return model
	end

	local fallback = PixelIcons.Rod(rod.Color, rod.Accent, rod.Neon)
	fallback.AnchorPoint = Vector2.new(0.5, 0.5)
	fallback.Position = UDim2.fromScale(0.5, 0.5)
	fallback.Size = UDim2.fromScale(0.84, 0.84)
	fallback.ZIndex = 3
	fallback.Parent = box
	return nil
end

function RodShopWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Rods_Title"), Color3.fromHex("#2185E8"), "rod")

	-- Destaque da vara equipada no topo (com ViewportFrame 3D girando!)
	local hero = Components.Card(Color3.fromHex("#282348"), Color3.fromHex("#A855F7"))
	hero.Name = "EquippedHero"
	hero.Size = UDim2.fromScale(1, 0.24)
	hero.Parent = window.Content

	local heroBox = Instance.new("Frame")
	heroBox.Name = "HeroPortrait"
	heroBox.AnchorPoint = Vector2.new(0, 0.5)
	heroBox.Position = UDim2.fromScale(0.025, 0.5)
	heroBox.Size = UDim2.fromScale(0.82, 0.82)
	heroBox.SizeConstraint = Enum.SizeConstraint.RelativeYY
	heroBox.BackgroundColor3 = Theme.PanelDeep
	heroBox.BorderSizePixel = 0
	heroBox.ZIndex = 3
	heroBox.Parent = hero
	Theme.pixelCorner(heroBox, 2)
	local heroStroke = Theme.stroke(heroBox, 2.5, Theme.Coins)

	local currentName = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.74, 0.36),
		Position = UDim2.fromScale(0.18, 0.08),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 28,
		Parent = hero,
	})
	currentName.ZIndex = 3

	local luckBadge = Instance.new("Frame")
	luckBadge.BackgroundColor3 = Theme.Success
	luckBadge.BorderSizePixel = 0
	luckBadge.Position = UDim2.fromScale(0.18, 0.46)
	luckBadge.Size = UDim2.fromScale(0.24, 0.24)
	luckBadge.ZIndex = 3
	luckBadge.Parent = hero
	Theme.pixelCorner(luckBadge, 2)
	Theme.stroke(luckBadge, 1.5, Theme.Stroke)
	Theme.pixelBevel(luckBadge, Theme.Success, 2)

	local currentLuck = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Text,
		Size = UDim2.fromScale(0.92, 0.88),
		Position = UDim2.fromScale(0.04, 0.06),
		MaxSize = 18,
		Parent = luckBadge,
	})
	currentLuck.ZIndex = 4

	local trainHint = Components.Label({
		Text = "",
		Color = Color3.fromHex("#93C5FD"),
		Size = UDim2.fromScale(0.78, 0.22),
		Position = UDim2.fromScale(0.18, 0.74),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 17,
		Parent = hero,
	})
	trainHint.ZIndex = 3

	-- Grade 2 colunas de todas as 16 varas com fotos 3D voxel
	local scroll = Components.Scroll(window.Content, UDim2.fromScale(1, 0.73), UDim2.fromScale(0, 0.27))
	local grid = Components.ResponsiveGrid(scroll, 2, 0.34, 8)
	Components.FitCanvas(scroll, grid)

	type Row = { button: TextButton, luck: TextLabel, card: Frame }
	local rows: { [string]: Row } = {}

	-- Retratos que giram (igual às frutas da loja de iscas): giro em volta do centro da vara
	type Spin = { model: Model, base: CFrame, center: Vector3 }
	local rodModels: { Spin } = {}
	local function spinEntry(model: Model): Spin
		local cf = model:GetBoundingBox()
		return { model = model, base = model:GetPivot(), center = cf.Position }
	end
	local function spin(item: Spin, angle: number)
		local c = item.center
		item.model:PivotTo(CFrame.new(c) * CFrame.Angles(0, angle, 0) * CFrame.new(-c) * item.base)
	end

	for _, rod in Rods.List do
		local accentCol = if rod.Neon then rod.Accent else rod.Color
		local card = Components.Card(Theme.Panel, accentCol)
		card.Name = rod.Id
		card.LayoutOrder = rod.Order
		card.Parent = scroll

		local portrait = mountRodPortrait(card, rod)
		if portrait then
			table.insert(rodModels, spinEntry(portrait))
		end

		local nameLbl = Components.Label({
			Text = T(rod.NameKey),
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.62, 0.3),
			Position = UDim2.fromScale(0.35, 0.08),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 22,
			Parent = card,
		})
		nameLbl.ZIndex = 3

		local luckLbl = Components.Label({
			Text = "",
			Font = Theme.TitleFont,
			Color = Color3.fromHex("#4ADE80"),
			Size = UDim2.fromScale(0.62, 0.22),
			Position = UDim2.fromScale(0.35, 0.38),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 16,
			Parent = card,
		})
		luckLbl.ZIndex = 3

		local button = Components.Button("", Theme.Success, function()
			local owned = DataController:Get("OwnedRods") or {}
			if owned[rod.Id] then
				Components.Invoke("EquipRod", rod.Id)
			else
				Components.Invoke("BuyRod", rod.Id)
			end
		end)
		button.Size = UDim2.fromScale(0.6, 0.32)
		button.Position = UDim2.fromScale(0.35, 0.62)
		button.ZIndex = 3
		button.Parent = card

		rows[rod.Id] = { button = button, luck = luckLbl, card = card }
	end

	local heroRodId: string? = nil
	local heroModel: Model? = nil
	local heroBaseCF: CFrame = CFrame.new()

	local function refreshHeroModel(rod: Rods.Rod)
		if heroRodId == rod.Id then
			return
		end
		heroRodId = rod.Id
		heroModel = nil
		heroBox:ClearAllChildren()
		heroBox.BackgroundColor3 = Theme.darken(rod.Color, 0.72)
		heroStroke.Color = if rod.Neon then rod.Accent else Theme.Coins

		local vp, model = Components.RodViewport(rod.Id, 1.04)
		if vp and model then
			vp.ZIndex = 3
			vp.Parent = heroBox
			heroModel = model
			heroBaseCF = model:GetPivot()
		else
			local fallback = PixelIcons.Rod(rod.Color, rod.Accent, rod.Neon)
			fallback.AnchorPoint = Vector2.new(0.5, 0.5)
			fallback.Position = UDim2.fromScale(0.5, 0.5)
			fallback.Size = UDim2.fromScale(0.84, 0.84)
			fallback.ZIndex = 3
			fallback.Parent = heroBox
		end
	end

	local function refresh()
		local data = DataController:Get()
		if not data then
			return
		end
		local coins = data.Coins or 0
		local owned = data.OwnedRods or {}
		local equipped = Rods.get(data.EquippedRod or "") or Rods.get(Rods.DefaultId) :: Rods.Rod
		currentName.Text = T("Rods_Current", { T(equipped.NameKey) })
		currentLuck.Text = T("Rods_Luck", { equipped.Luck })
		trainHint.Text = T("Rods_TrainHint")
		refreshHeroModel(equipped)

		for _, rod in Rods.List do
			local row = rows[rod.Id]
			row.luck.Text = T("Rods_Luck", { rod.Luck })
			if rod.Id == equipped.Id then
				row.button.Text = T("Rods_Equipped")
				Components.SetButtonColor(row.button, Theme.Disabled)
			elseif owned[rod.Id] then
				row.button.Text = T("Rods_Equip")
				Components.SetButtonColor(row.button, Theme.Secondary)
			else
				row.button.Text = if rod.Price == 0
					then T("Rods_Free")
					else T("Rods_Buy", { Format.short(rod.Price) })
				Components.SetButtonColor(
					row.button,
					if coins >= rod.Price then Theme.Success else Theme.Disabled
				)
			end
		end
	end

	-- Varas girando enquanto a loja está aberta (a do destaque balança devagar)
	local spinTime = 0
	track(RunService.RenderStepped:Connect(function(dt: number)
		if not window.IsOpen then
			return
		end
		spinTime += dt
		for _, item in rodModels do
			spin(item, spinTime * 0.9) -- todas no mesmo ângulo (sincronizadas)
		end
		if heroModel then
			heroModel:PivotTo(heroBaseCF * CFrame.Angles(0, math.sin(spinTime * 1.4) * 0.45, 0))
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
