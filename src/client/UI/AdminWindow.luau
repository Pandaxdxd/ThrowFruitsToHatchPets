--!strict
-- Painel de admin no estilo do Figma ("Componentes da Doca"):
-- cartão creme de moedas com campo oceânico e grade 2 colunas de ações pastéis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)

local AdminWindow = {}

local ACTIONS = {
	{ id = "unlockAll", key = "Admin_UnlockAll", color = "#F28E82" },
	{ id = "allBaits", key = "Admin_AllBaits", color = "#F5C77E" },
	{ id = "maxRods", key = "Admin_MaxRods", color = "#6FE0D3" },
	{ id = "maxUpgrades", key = "Admin_MaxUpgrades", color = "#8EDDF7" },
	{ id = "allPets", key = "Admin_AllPets", color = "#C4A5F2" },
	{ id = "autoFish", key = "Admin_AutoFish", color = "#84DF9B" },
	{ id = "event", key = "Admin_Event", color = "#F9CF5D" },
	{ id = "reset", key = "Admin_Reset", color = "#A8BFC8" },
}

function AdminWindow.Create(_track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Admin_Title"), Color3.fromHex("#D1B6F5"), "admin", T("Admin_Eyebrow"))
	local content = window.Content

	-- Cartão creme de moedas
	local coinCard = Components.Card(Theme.Cream)
	coinCard.Name = "CoinGrantCard"
	coinCard.Size = UDim2.fromScale(1, 0.19)
	coinCard.Parent = content

	local coinArt = PixelIcons.Create("coin")
	if coinArt then
		coinArt.AnchorPoint = Vector2.new(0, 0.5)
		coinArt.Position = UDim2.fromScale(0.028, 0.5)
		coinArt.Size = UDim2.fromScale(0.58, 0.58)
		coinArt.ZIndex = 3
		coinArt.Parent = coinCard
	end

	local box = Instance.new("TextBox")
	box.Name = "CoinsBox"
	box.Size = UDim2.fromScale(0.49, 0.64)
	box.Position = UDim2.fromScale(0.105, 0.18)
	box.BackgroundColor3 = Theme.PanelDeep
	box.BorderSizePixel = 0
	box.TextColor3 = Theme.Coins
	box.PlaceholderColor3 = Theme.SubText
	box.PlaceholderText = T("Admin_CoinsPlaceholder")
	box.Text = "1000000000"
	box.Font = Theme.TitleFont
	box.TextScaled = true
	box.ClearTextOnFocus = false
	box.ZIndex = 3
	box.Parent = coinCard
	Theme.corner(box, nil, 9)
	Theme.stroke(box, 2.2, Theme.Stroke)

	local coinButton = Components.Button(T("Admin_GiveCoins"), Theme.Success, function()
		local amount = tonumber((string.gsub(box.Text, "[^%d]", "")))
		if amount then
			Components.Invoke("AdminAction", "coins", amount)
		end
	end)
	coinButton.Size = UDim2.fromScale(0.355, 0.64)
	coinButton.Position = UDim2.fromScale(0.62, 0.18)
	coinButton.ZIndex = 3
	coinButton.Parent = coinCard

	-- Grade de ações
	local grid = Instance.new("Frame")
	grid.Name = "ActionGrid"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromScale(0, 0.225)
	grid.Size = UDim2.fromScale(1, 0.775)
	grid.Parent = content

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(0.485, 0.21)
	layout.CellPadding = UDim2.fromScale(0.03, 0.035)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	for order, action in ACTIONS do
		local button = Components.Button(T(action.key), Color3.fromHex(action.color), function()
			if action.id == "reset" then
				Components.ConfirmDialog(T("Admin_ResetConfirm"), function()
					Components.Invoke("AdminAction", action.id)
				end)
			else
				Components.Invoke("AdminAction", action.id)
			end
		end)
		button.LayoutOrder = order
		button.Parent = grid
	end
	return window
end

return AdminWindow
