--!strict
-- Configurações no estilo do Figma ("Componentes da Doca"):
-- cabeçalho creme, cartões pergaminho creme com texto azul-tinta e botões pastéis táteis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local SettingsWindow = {}

local ROW_ACCENTS: { [number]: Color3 } = {
	[1] = Theme.Secondary,
	[2] = Theme.Lime,
	[3] = Theme.Lavender,
	[4] = Theme.Accent,
	[5] = Theme.Coins,
}

-- Tudo começa ligado, menos o modo desempenho
local function isOn(settings: any, key: string): boolean
	if key == "Performance" then
		return settings[key] == true
	end
	return settings[key] ~= false
end

function SettingsWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window =
		Components.Window(T("Settings_Title"), Color3.fromHex("#B4C8D0"), "gear", T("Settings_Eyebrow"))
	local content = window.Content

	local function row(order: number, labelText: string): Frame
		local card = Components.Card(Theme.Cream, ROW_ACCENTS[order] or Theme.Secondary)
		card.Name = "SettingRow_" .. order
		card.Size = UDim2.fromScale(1, 0.18)
		card.Position = UDim2.fromScale(0, (order - 1) * 0.204)
		card.ClipsDescendants = true
		card.Parent = content
		local label = Components.Label({
			Text = labelText,
			Font = Theme.TitleFont,
			Color = Theme.Ink,
			Size = UDim2.fromScale(0.36, 0.7),
			Position = UDim2.fromScale(0.045, 0.15),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 24,
			Stroke = false,
			Parent = card,
		})
		label.ZIndex = 3
		return card
	end

	local toggles: { [string]: TextButton } = {}
	for order, key in { "Music", "SFX", "Animations", "Performance" } do
		local card = row(order, T("Settings_" .. key))
		local button = Components.Button("", Theme.Success, function()
			local settings = DataController:Get("Settings") or {}
			Components.Invoke("SetSetting", key, not isOn(settings, key))
		end)
		button.Size = UDim2.fromScale(0.29, 0.68)
		button.Position = UDim2.fromScale(0.68, 0.16)
		button.ZIndex = 3
		button.Parent = card
		toggles[key] = button
	end

	local languageCard = row(5, T("Settings_Language"))
	local languageButtons: { [string]: TextButton } = {}
	local options = {
		{ id = "auto", key = "Lang_auto" },
		{ id = "pt-br", key = "Lang_pt" },
		{ id = "en-us", key = "Lang_en" },
	}
	for i, option in options do
		local button = Components.Button(T(option.key), Theme.Disabled, function()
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
			local on = isOn(settings, key)
			button.Text = if on then T("Settings_On") else T("Settings_Off")
			Components.SetButtonColor(button, if on then Theme.Success else Theme.Error)
		end
		for id, button in languageButtons do
			Components.SetButtonColor(
				button,
				if (settings.Language or "auto") == id then Theme.Secondary else Theme.Disabled
			)
		end
	end

	track(DataController:OnChanged("Settings", refresh))
	window.OnOpen = refresh
	refresh()
	return window
end

return SettingsWindow
