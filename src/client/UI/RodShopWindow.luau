--!strict
-- Loja de varas: no topo, a vara equipada e a sorte que ela dá; embaixo, todas as varas com a sorte e o
-- botão Comprar/Equipar. A vara não muda o alcance: isso é a Força, treinada no lago do cercado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Localization = require(Shared.Localization)
local Rods = require(Shared.Rods)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local RodShopWindow = {}

-- Ícone da vara em pixel art, num quadradinho escuro
local function rodSwatch(parent: Instance, rod: Rods.Rod, position: UDim2, size: UDim2)
	local swatch = Instance.new("Frame")
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = position
	swatch.Size = size
	swatch.SizeConstraint = Enum.SizeConstraint.RelativeYY
	swatch.BackgroundColor3 = Theme.Background
	swatch.Parent = parent
	Theme.corner(swatch, 0.2)
	Theme.stroke(swatch, 2)
	local icon = PixelIcons.Rod(rod.Color, rod.Accent, rod.Neon)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.84, 0.84)
	icon.Parent = swatch
end

function RodShopWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Rods_Title"), Color3.fromHex("#1E88E5"))

	-- Vara atual + melhoria
	local current = Components.Card(Theme.PanelLight)
	current.Size = UDim2.fromScale(1, 0.24)
	current.Parent = window.Content
	local currentName = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.6, 0.36),
		Position = UDim2.fromScale(0.03, 0.08),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 30,
		Parent = current,
	})
	local currentLevel = Components.Label({
		Text = "",
		Color = Theme.Secondary,
		Size = UDim2.fromScale(0.6, 0.24),
		Position = UDim2.fromScale(0.03, 0.44),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 22,
		Parent = current,
	})
	local currentPower = Components.Label({
		Text = "",
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.94, 0.24),
		Position = UDim2.fromScale(0.03, 0.7),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 22,
		Parent = current,
	})

	local scroll = Components.Scroll(window.Content, UDim2.fromScale(1, 0.73), UDim2.fromScale(0, 0.27))
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = scroll
	Components.FitCanvas(scroll, layout)

	type Row = { button: TextButton, power: TextLabel }
	local rows: { [string]: Row } = {}
	for _, rod in Rods.List do
		local row = Components.Card(Theme.Panel)
		row.LayoutOrder = rod.Order
		row.Size = UDim2.new(1, -12, 0, 0)
		row.Parent = scroll
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 7
		-- altura vem da largura (com FitWithinMaxSize e altura 0 a linha ficava invisível)
		aspect.AspectType = Enum.AspectType.ScaleWithParentSize
		aspect.DominantAxis = Enum.DominantAxis.Width
		aspect.Parent = row
		rodSwatch(row, rod, UDim2.fromScale(0.015, 0.5), UDim2.fromScale(0.8, 0.8))
		Components.Label({
			Text = T(rod.NameKey),
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.45, 0.42),
			Position = UDim2.fromScale(0.13, 0.08),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 26,
			Parent = row,
		})
		local power = Components.Label({
			Text = "",
			Color = Theme.SubText,
			Size = UDim2.fromScale(0.52, 0.3),
			Position = UDim2.fromScale(0.13, 0.54),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 18,
			Parent = row,
		})
		local button = Components.Button("", Theme.Success, function()
			local owned = DataController:Get("OwnedRods") or {}
			if owned[rod.Id] then
				Components.Invoke("EquipRod", rod.Id)
			else
				Components.Invoke("BuyRod", rod.Id)
			end
		end)
		button.Size = UDim2.fromScale(0.3, 0.7)
		button.Position = UDim2.fromScale(0.68, 0.15)
		button.Parent = row
		rows[rod.Id] = { button = button, power = power }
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
		currentLevel.Text = T("Rods_Luck", { equipped.Luck })
		currentPower.Text = T("Rods_TrainHint")

		for _, rod in Rods.List do
			local row = rows[rod.Id]
			row.power.Text = T("Rods_Luck", { rod.Luck })
			if rod.Id == equipped.Id then
				row.button.Text = T("Rods_Equipped")
				Components.SetButtonColor(row.button, Theme.PanelLight)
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

	track(DataController:OnChanged("Coins", refresh))
	track(DataController:OnChanged("OwnedRods", refresh))
	track(DataController:OnChanged("EquippedRod", refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return RodShopWindow
