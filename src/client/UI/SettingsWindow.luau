--!strict
-- Configurações: música, efeitos, animações (preparação da vara e Sementes da Sorte) e idioma.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared.Localization)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local SettingsWindow = {}

function SettingsWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Settings_Title"), Color3.fromHex("#6FD3FF"))
	local content = window.Content

	local function row(order: number, labelText: string): Frame
		local card = Components.Card(Theme.Panel)
		card.Size = UDim2.fromScale(1, 0.22)
		card.Position = UDim2.fromScale(0, (order - 1) * 0.26)
		card.Parent = content
		Components.Label({
			Text = labelText,
			Font = Theme.TitleFont,
			Size = UDim2.fromScale(0.35, 0.7),
			Position = UDim2.fromScale(0.03, 0.15),
			XAlign = Enum.TextXAlignment.Left,
			MaxSize = 28,
			Parent = card,
		})
		return card
	end

	local toggles: { [string]: TextButton } = {}
	for order, key in { "Music", "SFX", "Animations" } do
		local card = row(order, T("Settings_" .. key))
		local button = Components.Button("", Theme.Success, function()
			local settings = DataController:Get("Settings") or {}
			Components.Invoke("SetSetting", key, not (settings[key] ~= false))
		end)
		button.Size = UDim2.fromScale(0.3, 0.7)
		button.Position = UDim2.fromScale(0.67, 0.15)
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
		button.Size = UDim2.fromScale(0.19, 0.7)
		button.Position = UDim2.fromScale(0.38 + (i - 1) * 0.205, 0.15)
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
