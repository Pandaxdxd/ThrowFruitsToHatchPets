--!strict
-- Loja de varas: no topo, a vara equipada com nível e botão de melhorar (força +5%/nível); embaixo, todas
-- as varas com força, área que alcançam e botão Comprar/Equipar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Localization = require(Shared.Localization)
local Rods = require(Shared.Rods)
local Zones = require(Shared.Zones)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local RodShopWindow = {}

-- Área mais distante que uma força alcança (com o medidor no 20).
local function reachName(power: number): string
	local zone = Zones.forDistance(power)
	return Localization.T(zone.NameKey)
end

local function rodSwatch(parent: Instance, rod: Rods.Rod, position: UDim2, size: UDim2)
	local swatch = Instance.new("Frame")
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = position
	swatch.Size = size
	swatch.SizeConstraint = Enum.SizeConstraint.RelativeYY
	swatch.BackgroundTransparency = 1
	swatch.Parent = parent
	local pole = Instance.new("Frame")
	pole.AnchorPoint = Vector2.new(0.5, 0.5)
	pole.Position = UDim2.fromScale(0.55, 0.45)
	pole.Size = UDim2.fromScale(0.12, 1)
	pole.Rotation = 35
	pole.BackgroundColor3 = rod.Color
	pole.Parent = swatch
	Theme.corner(pole, 0.5)
	Theme.stroke(pole, 2)
	local grip = Instance.new("Frame")
	grip.AnchorPoint = Vector2.new(0.5, 0.5)
	grip.Position = UDim2.fromScale(0.3, 0.8)
	grip.Size = UDim2.fromScale(0.2, 0.36)
	grip.Rotation = 35
	grip.BackgroundColor3 = rod.Accent
	grip.Parent = swatch
	Theme.corner(grip, 0.4)
	Theme.stroke(grip, 2)
	if rod.Neon then
		local glow = Instance.new("UIGradient")
		glow.Color = ColorSequence.new(Theme.lighten(rod.Color, 0.6), rod.Color)
		glow.Parent = pole
	end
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
		Size = UDim2.fromScale(0.6, 0.24),
		Position = UDim2.fromScale(0.03, 0.7),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 22,
		Parent = current,
	})
	local upgradeButton = Components.Button("", Theme.Success, function()
		Components.Invoke("UpgradeRod")
	end)
	upgradeButton.Size = UDim2.fromScale(0.32, 0.6)
	upgradeButton.Position = UDim2.fromScale(0.65, 0.2)
	upgradeButton.Parent = current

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
		local levels = data.RodLevels or {}
		local equipped = Rods.get(data.EquippedRod or "") or Rods.get(Rods.DefaultId) :: Rods.Rod
		local level = levels[equipped.Id] or 0
		local nowPower = Rods.power(equipped.Id, level)
		currentName.Text = T("Rods_Current", { T(equipped.NameKey) })
		currentLevel.Text = T("Rods_Level", { level, Rods.MaxLevel })
			.. "   •   "
			.. T("Rods_Reach", { reachName(nowPower) })
		if level >= Rods.MaxLevel then
			currentPower.Text = T("Rods_Power", { nowPower })
			upgradeButton.Text = T("Rods_Max")
			Components.SetButtonColor(upgradeButton, Theme.Disabled)
		else
			currentPower.Text = T("Rods_PowerUp", { nowPower, Rods.power(equipped.Id, level + 1) })
			local cost = Rods.upgradeCost(equipped.Id, level)
			upgradeButton.Text = T("Rods_Upgrade", { Format.short(cost) })
			Components.SetButtonColor(upgradeButton, if coins >= cost then Theme.Success else Theme.Disabled)
		end

		for _, rod in Rods.List do
			local row = rows[rod.Id]
			local rodLevel = levels[rod.Id] or 0
			local power = Rods.power(rod.Id, rodLevel)
			row.power.Text = T("Rods_Power", { power })
				.. "   •   "
				.. T("Rods_Reach", { reachName(power) })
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
	track(DataController:OnChanged("RodLevels", refresh))
	track(DataController:OnChanged("EquippedRod", refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return RodShopWindow
