--!strict
-- Rebirth: custo, o que reseta, o que mantém e bônus atual → novo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local RebirthWindow = {}

function RebirthWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Rebirth_Title"), Color3.fromHex("#FF3B6B"))
	local content = window.Content

	local countLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Accent,
		Size = UDim2.fromScale(1, 0.12),
		MaxSize = 34,
		Parent = content,
	})
	local costLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(1, 0.1),
		Position = UDim2.fromScale(0, 0.13),
		MaxSize = 30,
		Parent = content,
	})
	local progress = Components.ProgressBar(Theme.Coins)
	progress.Frame.Size = UDim2.fromScale(0.7, 0.07)
	progress.Frame.Position = UDim2.fromScale(0.15, 0.25)
	progress.Frame.Parent = content

	local resetsCard = Components.Card(Theme.Panel)
	resetsCard.Size = UDim2.fromScale(1, 0.15)
	resetsCard.Position = UDim2.fromScale(0, 0.36)
	resetsCard.Parent = content
	Components.Label({
		Text = T("Rebirth_Resets"),
		Color = Color3.fromHex("#FF8A8A"),
		Size = UDim2.fromScale(0.95, 0.85),
		Position = UDim2.fromScale(0.025, 0.075),
		MaxSize = 22,
		Parent = resetsCard,
	})
	local keepsCard = Components.Card(Theme.Panel)
	keepsCard.Size = UDim2.fromScale(1, 0.15)
	keepsCard.Position = UDim2.fromScale(0, 0.53)
	keepsCard.Parent = content
	Components.Label({
		Text = T("Rebirth_Keeps"),
		Color = Color3.fromHex("#9CF59C"),
		Size = UDim2.fromScale(0.95, 0.85),
		Position = UDim2.fromScale(0.025, 0.075),
		MaxSize = 22,
		Parent = keepsCard,
	})
	local bonusLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Success,
		Size = UDim2.fromScale(1, 0.1),
		Position = UDim2.fromScale(0, 0.7),
		MaxSize = 30,
		Parent = content,
	})

	local button = Components.Button(T("Rebirth_Button"), Theme.Accent, function()
		local data = DataController:Get()
		if not data then
			return
		end
		Components.ConfirmDialog(T("Rebirth_Confirm"), function()
			Components.Invoke("Rebirth")
		end)
	end)
	button.Size = UDim2.fromScale(0.4, 0.15)
	button.Position = UDim2.fromScale(0.3, 0.83)
	button.Parent = content

	local function refresh()
		local data = DataController:Get()
		if not data then
			return
		end
		local cost = Formulas.rebirthCost(data.Rebirths)
		countLabel.Text = T("Rebirth_Count", { data.Rebirths })
		costLabel.Text = T("Rebirth_Cost", { Format.short(cost) })
		progress:Set(data.Coins / cost, Format.short(data.Coins) .. " / " .. Format.short(cost))
		bonusLabel.Text = T("Rebirth_Bonus", {
			Format.percent(Config.RebirthIncomeBonus * data.Rebirths),
			Format.percent(Config.RebirthIncomeBonus * (data.Rebirths + 1)),
		})
		Components.SetButtonColor(button, if data.Coins >= cost then Theme.Accent else Theme.Disabled)
	end

	track(DataController:OnChanged("Coins", function()
		if window.IsOpen then
			refresh()
		end
	end))
	track(DataController:OnChanged("Rebirths", refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return RebirthWindow
