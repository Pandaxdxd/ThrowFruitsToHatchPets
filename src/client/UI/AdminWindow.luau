--!strict
-- Painel de admin: botões que chamam o remote AdminAction. O servidor confere a permissão em cada clique;
-- esta janela só aparece para quem tem o atributo IsAdmin.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)

local AdminWindow = {}

local ACTIONS = {
	{ id = "unlockAll", key = "Admin_UnlockAll", color = "#E53935" },
	{ id = "allBaits", key = "Admin_AllBaits", color = "#FB8C00" },
	{ id = "maxRods", key = "Admin_MaxRods", color = "#1E88E5" },
	{ id = "maxUpgrades", key = "Admin_MaxUpgrades", color = "#3FA9F5" },
	{ id = "allPets", key = "Admin_AllPets", color = "#A64DFF" },
	{ id = "autoFish", key = "Admin_AutoFish", color = "#00BFA5" },
	{ id = "event", key = "Admin_Event", color = "#FFB300" },
	{ id = "reset", key = "Admin_Reset", color = "#6B6680" },
}

function AdminWindow.Create(_track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Admin_Title"), Color3.fromHex("#E53935"))
	local content = window.Content

	-- Moedas: campo + botão
	local coinCard = Components.Card(Theme.Panel)
	coinCard.Size = UDim2.fromScale(1, 0.18)
	coinCard.Parent = content
	local box = Instance.new("TextBox")
	box.Name = "CoinsBox"
	box.Size = UDim2.fromScale(0.55, 0.64)
	box.Position = UDim2.fromScale(0.03, 0.18)
	box.BackgroundColor3 = Theme.Background
	box.TextColor3 = Theme.Text
	box.PlaceholderText = T("Admin_CoinsPlaceholder")
	box.Text = "1000000000"
	box.Font = Theme.TextFont
	box.TextScaled = true
	box.ClearTextOnFocus = false
	box.Parent = coinCard
	Theme.corner(box, 0.2)
	local coinButton = Components.Button(T("Admin_GiveCoins"), Theme.Success, function()
		local amount = tonumber((string.gsub(box.Text, "[^%d]", "")))
		if amount then
			Components.Invoke("AdminAction", "coins", amount)
		end
	end)
	coinButton.Size = UDim2.fromScale(0.36, 0.64)
	coinButton.Position = UDim2.fromScale(0.61, 0.18)
	coinButton.Parent = coinCard

	-- Grade de ações
	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromScale(0, 0.22)
	grid.Size = UDim2.fromScale(1, 0.78)
	grid.Parent = content
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(0.485, 0.2)
	layout.CellPadding = UDim2.fromScale(0.03, 0.03)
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
