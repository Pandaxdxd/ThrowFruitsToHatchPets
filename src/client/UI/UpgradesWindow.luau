--!strict
-- Upgrades no estilo do Figma ("Componentes da Doca"):
-- cabeçalho creme com saldo ao vivo, cartões pergaminho creme com emblema pastel,
-- barra arredondada de nível e botão dourado/aço de compra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)
local Training = require(Shared.Training)
local Upgrades = require(Shared.Upgrades)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local UpgradesWindow = {}

local ICON_IDS: { [string]: string } = {
	Luck = "clover",
	TeamSlots = "home",
	Backpack = "bag",
	TrainBoost = "strength",
}

local ACCENTS: { [string]: Color3 } = {
	Luck = Theme.Lime,
	TeamSlots = Theme.Sky,
	Backpack = Theme.Accent,
	TrainBoost = Theme.Secondary,
}

local function passes(): { [string]: boolean }
	return {
		ExtraSlots = DataController:HasPass("ExtraSlots"),
		BigBackpack = DataController:HasPass("BigBackpack"),
	}
end

local function effectValue(upgradeId: string, level: number): string
	local data = DataController:Get() or {}
	if upgradeId == "Luck" then
		return Format.percent(Upgrades.LuckPerLevel * level)
	elseif upgradeId == "TeamSlots" then
		local copy = { Upgrades = table.clone(data.Upgrades or {}) }
		copy.Upgrades.TeamSlots = level
		return tostring(Formulas.teamSlots(copy, passes()))
	elseif upgradeId == "TrainBoost" then
		return "x" .. tostring(Training.boost(level))
	elseif upgradeId == "Backpack" then
		local copy = { Upgrades = table.clone(data.Upgrades or {}) }
		copy.Upgrades.Backpack = level
		return tostring(Formulas.inventorySize(copy, passes()))
	end
	return ""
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

function UpgradesWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Upgrades_Title"), Theme.Lime, "up", T("Upgrades_Eyebrow"))
	local headerCoins = mountHeaderCoinPill(window.TitleBar)

	local scroll = Components.Scroll(window.Content)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 10)
	layout.Parent = scroll
	Components.FitCanvas(scroll, layout)

	type Row = {
		level: TextLabel,
		effect: TextLabel,
		bar: Components.ProgressBar,
		button: TextButton,
	}
	local rows: { [string]: Row } = {}

	for _, upgrade in Upgrades.List do
		local accent = ACCENTS[upgrade.Id] or Theme.Secondary
		local row = Components.Card(Theme.Cream)
		row.Name = "Upgrade_" .. upgrade.Id
		row.LayoutOrder = upgrade.Order
		row.Size = UDim2.new(1, -12, 0, 0)
		row.Parent = scroll

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 5.4
		aspect.AspectType = Enum.AspectType.ScaleWithParentSize
		aspect.DominantAxis = Enum.DominantAxis.Width
		aspect.Parent = row

		-- Emblema pastel quadrado com ícone pixel-art
		local iconFrame = Instance.new("Frame")
		iconFrame.Name = "IconFrame"
		iconFrame.BackgroundColor3 = accent
		iconFrame.BorderSizePixel = 0
		iconFrame.AnchorPoint = Vector2.new(0, 0.5)
		iconFrame.Position = UDim2.fromScale(0.025, 0.5)
		iconFrame.Size = UDim2.fromScale(0.72, 0.72)
		iconFrame.SizeConstraint = Enum.SizeConstraint.RelativeYY
		iconFrame.ZIndex = 3
		iconFrame.Parent = row
		Theme.corner(iconFrame, nil, 10)
		Theme.stroke(iconFrame, 2.2, Theme.Stroke)

		local art = PixelIcons.Create(ICON_IDS[upgrade.Id] or "up")
		if art then
			art.AnchorPoint = Vector2.new(0.5, 0.5)
			art.Position = UDim2.fromScale(0.5, 0.5)
			art.Size = UDim2.fromScale(0.7, 0.7)
			art.ZIndex = 4
			art.Parent = iconFrame
		end

		local titleLbl = Components.Label({
			Text = T(upgrade.NameKey),
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(0.34, 0.34),
			Position = UDim2.fromScale(0.155, 0.08),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 23,
			Stroke = false,
			Parent = row,
		})
		titleLbl.ZIndex = 3

		local levelPill = Instance.new("Frame")
		levelPill.Name = "LevelPill"
		levelPill.BackgroundColor3 = Theme.PanelDeep
		levelPill.BorderSizePixel = 0
		levelPill.Position = UDim2.fromScale(0.535, 0.1)
		levelPill.Size = UDim2.fromScale(0.18, 0.28)
		levelPill.ZIndex = 3
		levelPill.Parent = row
		Theme.corner(levelPill, nil, 6)

		local level = Components.Label({
			Text = "",
			Font = Theme.TitleFont,
			Color = Theme.Text,
			Size = UDim2.fromScale(0.9, 0.82),
			Position = UDim2.fromScale(0.05, 0.09),
			MaxSize = 14,
			Stroke = false,
			Parent = levelPill,
		})
		level.ZIndex = 4

		local bar = Components.ProgressBar(Theme.Success)
		bar.Frame.Position = UDim2.fromScale(0.155, 0.45)
		bar.Frame.Size = UDim2.fromScale(0.56, 0.18)
		bar.Frame.ZIndex = 3
		bar.Frame.Parent = row

		local effect = Components.Label({
			Text = "",
			Color = Theme.InkMuted,
			Size = UDim2.fromScale(0.56, 0.27),
			Position = UDim2.fromScale(0.155, 0.67),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 15,
			Stroke = false,
			Parent = row,
		})
		effect.ZIndex = 3

		local button = Components.Button("", Theme.Coins, function()
			Components.Invoke("BuyUpgrade", upgrade.Id)
		end)
		button.Size = UDim2.fromScale(0.245, 0.68)
		button.Position = UDim2.fromScale(0.735, 0.16)
		button.ZIndex = 3
		button.Parent = row

		rows[upgrade.Id] = { level = level, effect = effect, bar = bar, button = button }
	end

	local function refresh()
		local data = DataController:Get()
		if not data then
			return
		end
		headerCoins.Text = Format.short(data.Coins or 0)
		for _, upgrade in Upgrades.List do
			local row = rows[upgrade.Id]
			local current = data.Upgrades[upgrade.Id] or 0
			local maxed = current >= upgrade.MaxLevel
			row.level.Text = T("Upgrades_Level", { current, upgrade.MaxLevel })
			row.bar:Set(if upgrade.MaxLevel > 0 then current / upgrade.MaxLevel else 0, "")
			if maxed then
				row.effect.Text = T("UpgradeEffectMax_" .. upgrade.Id, { effectValue(upgrade.Id, current) })
				row.button.Text = T("Upgrades_Max")
				Components.SetButtonColor(row.button, Theme.Success)
			else
				row.effect.Text = T(
					upgrade.EffectKey,
					{ effectValue(upgrade.Id, current), effectValue(upgrade.Id, current + 1) }
				)
				local cost = Upgrades.cost(upgrade.Id, current)
				row.button.Text = T("Upgrades_Buy", { Format.short(cost) })
				Components.SetButtonColor(
					row.button,
					if data.Coins >= cost then Theme.Coins else Theme.Disabled
				)
			end
		end
	end

	track(DataController:OnChanged("Coins", refresh))
	track(DataController:OnChanged("Upgrades", refresh))
	track(DataController.PassesChanged:Connect(refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return UpgradesWindow
