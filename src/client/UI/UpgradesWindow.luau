--!strict
-- Upgrades: nível atual/máx., efeito atual → próximo, custo e botão Comprar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)
local Upgrades = require(Shared.Upgrades)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local UpgradesWindow = {}

local EMOJIS = {
	Luck = "🍀",
	TeamSlots = "🏡",
	Backpack = "🎒",
	ReelSpeed = "⚡",
	CatchZone = "🎯",
}

local function passes(): { [string]: boolean }
	return {
		ExtraSlots = DataController:HasPass("ExtraSlots"),
		BigBackpack = DataController:HasPass("BigBackpack"),
	}
end

-- Valor do efeito no nível informado (texto).
local function effectValue(upgradeId: string, level: number): string
	local data = DataController:Get() or {}
	if upgradeId == "Luck" then
		return Format.percent(Upgrades.LuckPerLevel * level)
	elseif upgradeId == "TeamSlots" then
		local copy = { Upgrades = table.clone(data.Upgrades or {}) }
		copy.Upgrades.TeamSlots = level
		return tostring(Formulas.teamSlots(copy, passes()))
	elseif upgradeId == "ReelSpeed" then
		return Format.percent(Upgrades.ReelSpeedPerLevel * level)
	elseif upgradeId == "CatchZone" then
		return Format.percent(Upgrades.CatchZonePerLevel * level)
	elseif upgradeId == "Backpack" then
		local copy = { Upgrades = table.clone(data.Upgrades or {}) }
		copy.Upgrades.Backpack = level
		return tostring(Formulas.inventorySize(copy, passes()))
	end
	return ""
end

function UpgradesWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Upgrades_Title"), Color3.fromHex("#3FA9F5"))
	local scroll = Components.Scroll(window.Content)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = scroll
	Components.FitCanvas(scroll, layout)

	type Row = { level: TextLabel, effect: TextLabel, button: TextButton }
	local rows: { [string]: Row } = {}

	for _, upgrade in Upgrades.List do
		local row = Components.Card(Theme.Panel)
		row.LayoutOrder = upgrade.Order
		row.Size = UDim2.new(1, -12, 0, 0)
		row.Parent = scroll
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 6.5
		-- altura vem da largura (com FitWithinMaxSize e altura 0 a linha ficava invisível)
		aspect.AspectType = Enum.AspectType.ScaleWithParentSize
		aspect.DominantAxis = Enum.DominantAxis.Width
		aspect.Parent = row

		Components.Label({
			Text = EMOJIS[upgrade.Id] or "⬆️",
			Size = UDim2.fromScale(0.75, 0.75),
			Position = UDim2.fromScale(0.015, 0.125),
			MaxSize = 48,
			Stroke = false,
			Parent = row,
		}).SizeConstraint =
			Enum.SizeConstraint.RelativeYY
		Components.Label({
			Text = T(upgrade.NameKey),
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.36, 0.4),
			Position = UDim2.fromScale(0.13, 0.08),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 26,
			Parent = row,
		})
		local level = Components.Label({
			Text = "",
			Color = Theme.Secondary,
			Size = UDim2.fromScale(0.2, 0.4),
			Position = UDim2.fromScale(0.5, 0.08),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 20,
			Parent = row,
		})
		local effect = Components.Label({
			Text = "",
			Color = Theme.SubText,
			Size = UDim2.fromScale(0.56, 0.36),
			Position = UDim2.fromScale(0.13, 0.54),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 18,
			Parent = row,
		})
		local button = Components.Button("", Theme.Success, function()
			Components.Invoke("BuyUpgrade", upgrade.Id)
		end)
		button.Size = UDim2.fromScale(0.25, 0.7)
		button.Position = UDim2.fromScale(0.73, 0.15)
		button.Parent = row
		rows[upgrade.Id] = { level = level, effect = effect, button = button }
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
