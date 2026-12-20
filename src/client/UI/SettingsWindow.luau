--!strict
-- Configurações no estilo Dark Pixel-Voxel: música, efeitos, animações e seleção de idioma.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local SettingsWindow = {}

local ROW_ACCENTS: { [number]: Color3 } = {
	[1] = Color3.fromHex("#38BDF8"),
	[2] = Color3.fromHex("#2FA84F"),
	[3] = Color3.fromHex("#A855F7"),
	[4] = Color3.fromHex("#FFD54F"),
}

function SettingsWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Settings_Title"), Color3.fromHex("#3B82F6"), "gear")
	local content = window.Content

	local function row(order: number, labelText: string): Frame
		local card = Components.Card(Theme.Panel, ROW_ACCENTS[order] or Theme.Secondary)
		card.Name = "SettingRow_" .. order
		card.Size = UDim2.fromScale(1, 0.22)
		card.Position = UDim2.fromScale(0, (order - 1) * 0.255)
		card.Parent = content
		local label = Components.Label({
			Text = labelText,
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.36, 0.7),
			Position = UDim2.fromScale(0.04, 0.15),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 26,
			Parent = card,
		})
		label.ZIndex = 3
		return card
	end

	local toggles: { [string]: TextButton } = {}
	for order, key in { "Music", "SFX", "Animations" } do
		local card = row(order, T("Settings_" .. key))
		local button = Components.Button("", Theme.Success, function()
			local settings = DataController:Get("Settings") or {}
			Components.Invoke("SetSetting", key, not (settings[key] ~= false))
		end)
		button.Size = UDim2.fromScale(0.29, 0.68)
		button.Position = UDim2.fromScale(0.68, 0.16)
		button.ZIndex = 3
		button.Parent = card
		toggles[key] = button
	end

	local languageCard = row(4, T("Settings_Language"))
	local languageButtons: { [string]: TextButton } = {}
	local options = {
		{ id = "auto", key = "Lang_auto" },
		{ id = "pt-br", key = "Lang_pt" },
		{ id = "en-us", key = "Lang_en" },
	}
	for i, option in options do
		local button = Components.Button(T(option.key), Theme.PanelLight, function()
			Components.Invoke("SetSetting", "Language", option.id)
		end)
		button.Size = UDim2.fromScale(0.185, 0.68)
		button.Position = UDim2.fromScale(0.39 + (i - 1) * 0.2, 0.16)
		button.ZIndex = 3
		button.Parent = languageCard
		languageButtons[option.id] = button
	end

	local function refresh()
		local settings = DataController:Get("Settings") or {}
		for key, button in toggles do
			local on = settings[key] ~= false
			button.Text = if on then T("Settings_On") else T("Settings_Off")
			Components.SetButtonColor(button, if on then Theme.Success else Theme.Error)
		end
		for id, button in languageButtons do
			Components.SetButtonColor(
				button,
				if (settings.Language or "auto") == id then Theme.Accent else Theme.PanelLight
			)
		end
	end

	track(DataController:OnChanged("Settings", refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return SettingsWindow
