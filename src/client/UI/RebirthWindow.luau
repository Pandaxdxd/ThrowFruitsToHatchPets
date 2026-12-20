--!strict
-- Rebirth no estilo do Figma ("Componentes da Doca"):
-- cabeçalho creme com badge azul-céu, cartão hero creme com barra de progresso,
-- cartões lado a lado pastel coral (Reseta) e menta (Mantém), faixa de bônus e botão Renascer.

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
	local window = Components.Window(T("Rebirth_Title"), Theme.Sky, "rebirth", T("Rebirth_Eyebrow"))
	local content = window.Content

	-- Cartão hero creme com emblema pastel, contagem, custo e barra de progresso
	local hero = Components.Card(Theme.Cream)
	hero.Name = "RebirthHero"
	hero.Size = UDim2.fromScale(1, 0.34)
	hero.Parent = content

	local emblemBox = Instance.new("Frame")
	emblemBox.Name = "Emblem"
	emblemBox.BackgroundColor3 = Theme.Sky
	emblemBox.BorderSizePixel = 0
	emblemBox.Position = UDim2.fromScale(0.03, 0.11)
	emblemBox.Size = UDim2.fromScale(0.5, 0.5)
	emblemBox.SizeConstraint = Enum.SizeConstraint.RelativeYY
	emblemBox.ZIndex = 3
	emblemBox.Parent = hero
	Theme.corner(emblemBox, nil, 11)
	Theme.stroke(emblemBox, 2.2, Theme.Stroke)

	local emblemArt = PixelIcons.Create("rebirth")
	if emblemArt then
		emblemArt.AnchorPoint = Vector2.new(0.5, 0.5)
		emblemArt.Position = UDim2.fromScale(0.5, 0.5)
		emblemArt.Size = UDim2.fromScale(0.72, 0.72)
		emblemArt.ZIndex = 4
		emblemArt.Parent = emblemBox
	end

	local countLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.76, 0.28),
		Position = UDim2.fromScale(0.175, 0.09),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 28,
		Stroke = false,
		Parent = hero,
	})
	countLabel.ZIndex = 3

	local costLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.76, 0.23),
		Position = UDim2.fromScale(0.175, 0.38),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 21,
		Stroke = false,
		Parent = hero,
	})
	costLabel.ZIndex = 3

	local progress = Components.ProgressBar(Theme.Coins)
	progress.Frame.Size = UDim2.fromScale(0.94, 0.22)
	progress.Frame.Position = UDim2.fromScale(0.03, 0.71)
	progress.Frame.ZIndex = 3
	progress.Frame.Parent = hero

	-- Cartões lado a lado pastel: Reseta (coral suave) vs Mantém (menta suave)
	local resetsCard = Components.Card(Color3.fromHex("#FCDAD4"), Theme.Error)
	resetsCard.Name = "ResetsCard"
	resetsCard.Size = UDim2.fromScale(0.49, 0.3)
	resetsCard.Position = UDim2.fromScale(0, 0.365)
	resetsCard.ClipsDescendants = true
	resetsCard.Parent = content
	local resetsLbl = Components.Label({
		Text = T("Rebirth_Resets"),
		Font = Theme.TextFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.86, 0.84),
		Position = UDim2.fromScale(0.08, 0.08),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 18,
		Stroke = false,
		Parent = resetsCard,
	})
	resetsLbl.ZIndex = 3

	local keepsCard = Components.Card(Color3.fromHex("#D9F6E2"), Theme.Success)
	keepsCard.Name = "KeepsCard"
	keepsCard.Size = UDim2.fromScale(0.49, 0.3)
	keepsCard.Position = UDim2.fromScale(0.51, 0.365)
	keepsCard.ClipsDescendants = true
	keepsCard.Parent = content
	local keepsLbl = Components.Label({
		Text = T("Rebirth_Keeps"),
		Font = Theme.TextFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.86, 0.84),
		Position = UDim2.fromScale(0.08, 0.08),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 18,
		Stroke = false,
		Parent = keepsCard,
	})
	keepsLbl.ZIndex = 3

	-- Pílula oceânica de bônus de renda
	local bonusPill = Instance.new("Frame")
	bonusPill.Name = "BonusPill"
	bonusPill.BackgroundColor3 = Theme.PanelDeep
	bonusPill.BorderSizePixel = 0
	bonusPill.Position = UDim2.fromScale(0.08, 0.695)
	bonusPill.Size = UDim2.fromScale(0.84, 0.115)
	bonusPill.Parent = content
	Theme.corner(bonusPill, nil, 10)
	Theme.stroke(bonusPill, 2.2, Theme.Stroke)

	local bonusLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Success,
		Size = UDim2.fromScale(0.94, 0.82),
		Position = UDim2.fromScale(0.03, 0.09),
		MaxSize = 23,
		Stroke = false,
		Parent = bonusPill,
	})

	local button = Components.Button(T("Rebirth_Button"), Theme.Coins, function()
		local data = DataController:Get()
		if not data then
			return
		end
		Components.ConfirmDialog(T("Rebirth_Confirm"), function()
			Components.Invoke("Rebirth")
		end)
	end)
	button.Size = UDim2.fromScale(0.46, 0.145)
	button.Position = UDim2.fromScale(0.27, 0.84)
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
		Components.SetButtonColor(button, if data.Coins >= cost then Theme.Coins else Theme.Disabled)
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
