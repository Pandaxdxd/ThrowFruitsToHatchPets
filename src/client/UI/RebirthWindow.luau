--!strict
-- Rebirth no estilo Dark Pixel-Voxel: banner superior com progresso segmentado,
-- cards lado a lado de Reseta vs. Mantém, prévia do bônus e botão Renascer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local RebirthWindow = {}

function RebirthWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Rebirth_Title"), Color3.fromHex("#E63570"), "rebirth")
	local content = window.Content

	-- Banner superior com emblema pixel, contagem, custo e barra segmentada
	local hero = Components.Card(Theme.PanelDeep, Theme.Accent)
	hero.Name = "RebirthHero"
	hero.Size = UDim2.fromScale(1, 0.33)
	hero.Parent = content

	local emblemBox = Instance.new("Frame")
	emblemBox.Name = "Emblem"
	emblemBox.BackgroundColor3 = Theme.Panel
	emblemBox.BorderSizePixel = 0
	emblemBox.Position = UDim2.fromScale(0.03, 0.12)
	emblemBox.Size = UDim2.fromScale(0.5, 0.5)
	emblemBox.SizeConstraint = Enum.SizeConstraint.RelativeYY
	emblemBox.ZIndex = 3
	emblemBox.Parent = hero
	Theme.pixelCorner(emblemBox, 2)
	Theme.stroke(emblemBox, 2.5, Theme.Accent)

	local emblemArt = PixelIcons.Create("rebirth")
	if emblemArt then
		emblemArt.AnchorPoint = Vector2.new(0.5, 0.5)
		emblemArt.Position = UDim2.fromScale(0.5, 0.5)
		emblemArt.Size = UDim2.fromScale(0.74, 0.74)
		emblemArt.ZIndex = 4
		emblemArt.Parent = emblemBox
	end

	local countLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Accent,
		Size = UDim2.fromScale(0.76, 0.28),
		Position = UDim2.fromScale(0.18, 0.1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 30,
		Parent = hero,
	})
	countLabel.ZIndex = 3

	local costLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.76, 0.24),
		Position = UDim2.fromScale(0.18, 0.39),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 24,
		Parent = hero,
	})
	costLabel.ZIndex = 3

	local progress = Components.ProgressBar(Theme.Coins, 12)
	progress.Frame.Size = UDim2.fromScale(0.94, 0.22)
	progress.Frame.Position = UDim2.fromScale(0.03, 0.71)
	progress.Frame.ZIndex = 3
	progress.Frame.Parent = hero

	-- Cards lado a lado: O que reseta (esquerda) vs O que mantém (direita)
	local resetsCard = Components.Card(Color3.fromHex("#2B1726"), Theme.Error)
	resetsCard.Name = "ResetsCard"
	resetsCard.Size = UDim2.fromScale(0.49, 0.31)
	resetsCard.Position = UDim2.fromScale(0, 0.36)
	resetsCard.Parent = content
	local resetsLbl = Components.Label({
		Text = T("Rebirth_Resets"),
		Font = Theme.TextFont,
		Color = Color3.fromHex("#FCA5A5"),
		Size = UDim2.fromScale(0.88, 0.84),
		Position = UDim2.fromScale(0.07, 0.08),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 19,
		Parent = resetsCard,
	})
	resetsLbl.ZIndex = 3

	local keepsCard = Components.Card(Color3.fromHex("#152B23"), Theme.Success)
	keepsCard.Name = "KeepsCard"
	keepsCard.Size = UDim2.fromScale(0.49, 0.31)
	keepsCard.Position = UDim2.fromScale(0.51, 0.36)
	keepsCard.Parent = content
	local keepsLbl = Components.Label({
		Text = T("Rebirth_Keeps"),
		Font = Theme.TextFont,
		Color = Color3.fromHex("#86EFAC"),
		Size = UDim2.fromScale(0.88, 0.84),
		Position = UDim2.fromScale(0.07, 0.08),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 19,
		Parent = keepsCard,
	})
	keepsLbl.ZIndex = 3

	-- Faixa de bônus de renda
	local bonusPill = Instance.new("Frame")
	bonusPill.Name = "BonusPill"
	bonusPill.BackgroundColor3 = Theme.PanelDeep
	bonusPill.BorderSizePixel = 0
	bonusPill.Position = UDim2.fromScale(0.1, 0.7)
	bonusPill.Size = UDim2.fromScale(0.8, 0.11)
	bonusPill.Parent = content
	Theme.pixelCorner(bonusPill, 2)
	Theme.stroke(bonusPill, 2, Theme.Success)

	local bonusLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Color3.fromHex("#4ADE80"),
		Size = UDim2.fromScale(0.94, 0.84),
		Position = UDim2.fromScale(0.03, 0.08),
		MaxSize = 25,
		Parent = bonusPill,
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
	button.Size = UDim2.fromScale(0.44, 0.145)
	button.Position = UDim2.fromScale(0.28, 0.84)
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
