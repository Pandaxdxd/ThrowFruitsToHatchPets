--!strict
-- Upgrades no estilo Dark Pixel-Voxel: ícones pixel-art, barra segmentada de nível,
-- efeito atual → próximo e botão tátil Comprar / MÁX.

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
	Luck = Color3.fromHex("#2FA84F"),
	TeamSlots = Color3.fromHex("#2185E8"),
	Backpack = Color3.fromHex("#F59E0B"),
	TrainBoost = Color3.fromHex("#38BDF8"),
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

function UpgradesWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Upgrades_Title"), Color3.fromHex("#2563EB"), "up")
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
		local row = Components.Card(Theme.Panel, accent)
		row.Name = "Upgrade_" .. upgrade.Id
		row.LayoutOrder = upgrade.Order
		row.Size = UDim2.new(1, -12, 0, 0)
		row.Parent = scroll

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 5.4
		aspect.AspectType = Enum.AspectType.ScaleWithParentSize
		aspect.DominantAxis = Enum.DominantAxis.Width
		aspect.Parent = row

		-- Moldura escura quadrada para o ícone pixel-art
		local iconFrame = Instance.new("Frame")
		iconFrame.Name = "IconFrame"
		iconFrame.BackgroundColor3 = Theme.PanelDeep
		iconFrame.BorderSizePixel = 0
		iconFrame.AnchorPoint = Vector2.new(0, 0.5)
		iconFrame.Position = UDim2.fromScale(0.025, 0.5)
		iconFrame.Size = UDim2.fromScale(0.74, 0.74)
		iconFrame.SizeConstraint = Enum.SizeConstraint.RelativeYY
		iconFrame.ZIndex = 3
		iconFrame.Parent = row
		Theme.pixelCorner(iconFrame, 2)
		Theme.stroke(iconFrame, 2, accent)

		local art = PixelIcons.Create(ICON_IDS[upgrade.Id] or "up")
		if art then
			art.AnchorPoint = Vector2.new(0.5, 0.5)
			art.Position = UDim2.fromScale(0.5, 0.5)
			art.Size = UDim2.fromScale(0.72, 0.72)
			art.ZIndex = 4
			art.Parent = iconFrame
		end

		local titleLbl = Components.Label({
			Text = T(upgrade.NameKey),
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.34, 0.34),
			Position = UDim2.fromScale(0.155, 0.08),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 24,
			Parent = row,
		})
		titleLbl.ZIndex = 3

		local level = Components.Label({
			Text = "",
			Font = Theme.TitleFont,
			Color = accent,
			Size = UDim2.fromScale(0.22, 0.32),
			Position = UDim2.fromScale(0.495, 0.09),
			XAlign = Enum.TextXAlignment.Right,
			MaxSize = 18,
			Parent = row,
		})
		level.ZIndex = 3

		local bar = Components.ProgressBar(accent, math.min(upgrade.MaxLevel, 10))
		bar.Frame.Position = UDim2.fromScale(0.155, 0.44)
		bar.Frame.Size = UDim2.fromScale(0.56, 0.19)
		bar.Frame.ZIndex = 3
		bar.Frame.Parent = row

		local effect = Components.Label({
			Text = "",
			Color = Theme.SubText,
			Size = UDim2.fromScale(0.56, 0.28),
			Position = UDim2.fromScale(0.155, 0.66),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 16,
			Parent = row,
		})
		effect.ZIndex = 3

		local button = Components.Button("", Theme.Success, function()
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
		for _, upgrade in Upgrades.List do
			local row = rows[upgrade.Id]
			local current = data.Upgrades[upgrade.Id] or 0
			local maxed = current >= upgrade.MaxLevel
			row.level.Text = T("Upgrades_Level", { current, upgrade.MaxLevel })
			row.bar:Set(if upgrade.MaxLevel > 0 then current / upgrade.MaxLevel else 0, "")
			if maxed then
				row.effect.Text = T("UpgradeEffectMax_" .. upgrade.Id, { effectValue(upgrade.Id, current) })
				row.button.Text = T("Upgrades_Max")
				Components.SetButtonColor(row.button, Theme.Disabled)
			else
				row.effect.Text = T(
					upgrade.EffectKey,
					{ effectValue(upgrade.Id, current), effectValue(upgrade.Id, current + 1) }
				)
				local cost = Upgrades.cost(upgrade.Id, current)
				row.button.Text = T("Upgrades_Buy", { Format.short(cost) })
				Components.SetButtonColor(
					row.button,
					if data.Coins >= cost then Theme.Success else Theme.Disabled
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
