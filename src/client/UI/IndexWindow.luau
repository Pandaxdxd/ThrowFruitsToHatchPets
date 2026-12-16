--!strict
-- Índice: abas por zona + evento, personagens descobertos em 3D e silhuetas "???" para os não descobertos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Factories.CharacterFactory)
local Characters = require(Shared.Characters)
local Config = require(Shared.Config)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)
local Zones = require(Shared.Zones)

local Components = require(script.Parent.Components)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local IndexWindow = {}

function IndexWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Index_Title"), Color3.fromHex("#FFB300"))
	local content = window.Content

	-- Abas roláveis na horizontal (15 zonas não cabem lado a lado): cada aba ocupa 1/5 da largura
	local tabCount = #Formulas.indexZoneIds()
	local tabs = Instance.new("ScrollingFrame")
	tabs.BackgroundTransparency = 1
	tabs.BorderSizePixel = 0
	tabs.Size = UDim2.fromScale(1, 0.11)
	tabs.CanvasSize = UDim2.fromScale(tabCount / 5, 0)
	tabs.ScrollingDirection = Enum.ScrollingDirection.X
	tabs.ScrollBarThickness = 5
	tabs.ScrollBarImageColor3 = Theme.Accent
	tabs.Parent = content
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0.002, 0)
	tabLayout.Parent = tabs

	local progress = Components.ProgressBar(Theme.Coins)
	progress.Frame.Size = UDim2.fromScale(0.5, 0.07)
	progress.Frame.Position = UDim2.fromScale(0, 0.13)
	progress.Frame.Parent = content
	local bonusLabel = Components.Label({
		Text = "",
		Color = Theme.Success,
		Size = UDim2.fromScale(0.48, 0.07),
		Position = UDim2.fromScale(0.52, 0.13),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 20,
		Parent = content,
	})
	local totalLabel = Components.Label({
		Text = "",
		Color = Theme.SubText,
		Size = UDim2.fromScale(1, 0.06),
		Position = UDim2.fromScale(0, 0.94),
		MaxSize = 18,
		Parent = content,
	})

	local scroll = Components.Scroll(content, UDim2.fromScale(1, 0.71), UDim2.fromScale(0, 0.22))
	Components.ResponsiveGrid(scroll, 6, 1.35)

	local zoneIds = Formulas.indexZoneIds()
	local currentZone = zoneIds[1]
	local tabButtons: { [string]: TextButton } = {}

	local function render()
		local index = DataController:Get("Index") or {}
		for _, child in scroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for zoneId, button in tabButtons do
			Components.SetButtonColor(
				button,
				if zoneId == currentZone then Theme.Accent else Theme.PanelLight
			)
		end
		local maxZone = Formulas.maxZoneOrder(DataController:Get("UnlockedZones"))
		for order, def in Characters.ByZone[currentZone] or {} do
			local discovered = index[def.Id] == true
			local rarity = Rarities.get(def.Rarity)
			local card = Components.Card(if discovered then Theme.darken(rarity.Color, 0.55) else Theme.Panel)
			card.LayoutOrder = order
			card.Parent = scroll
			local stroke = card:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if discovered then rarity.Color else Theme.Stroke
			end
			local holder = Instance.new("Frame")
			holder.BackgroundTransparency = 1
			holder.Size = UDim2.fromScale(1, 0.62)
			holder.Parent = card
			local model = CharacterFactory.create(
				def.Id,
				{ showName = false, silhouette = not discovered, noEffects = not discovered }
			)
			local viewport = Components.ModelViewport(model, 0.7)
			viewport.Parent = holder
			if not discovered then
				viewport.Ambient = Color3.new(0, 0, 0)
				viewport.LightColor = Color3.new(0, 0, 0)
			end
			Components.Label({
				Text = if discovered then def.Name else T("Index_Unknown"),
				Font = Theme.TitleFont,
				Color = if discovered then rarity.Color else Theme.SubText,
				Size = UDim2.fromScale(0.94, 0.2),
				Position = UDim2.fromScale(0.03, 0.62),
				MaxSize = 16,
				Parent = card,
			})
			Components.Label({
				Text = T(rarity.NameKey) .. (if discovered
					then " • " .. Format.short(Formulas.characterIncome(def.Id, maxZone)) .. "/s"
					else ""),
				Color = rarity.Color,
				Size = UDim2.fromScale(0.94, 0.14),
				Position = UDim2.fromScale(0.03, 0.83),
				MaxSize = 13,
				Parent = card,
			})
		end
		local found, total = Formulas.indexProgress(index, currentZone)
		progress:Set(if total > 0 then found / total else 0, T("Index_Progress", { found, total }))
		bonusLabel.Text = if total > 0 and found >= total then T("Index_BonusActive") else T("Index_Bonus")
		bonusLabel.TextColor3 = if total > 0 and found >= total then Theme.Success else Theme.SubText
		local completed = Formulas.completedIndexZones(index)
		totalLabel.Text = T("Index_TotalBonus", { Format.percent(Config.IndexZoneBonus * completed) })
	end

	for order, zoneId in zoneIds do
		local zone = Zones.get(zoneId)
		local button = Components.Button(
			if zone then T(zone.NameKey) else zoneId,
			Theme.PanelLight,
			function()
				currentZone = zoneId
				render()
			end
		)
		button.LayoutOrder = order
		button.Size = UDim2.fromScale(0.96 / tabCount, 0.88)
		button.Parent = tabs
		tabButtons[zoneId] = button
	end

	track(DataController:OnChanged("Index", function()
		if window.IsOpen then
			render()
		end
	end))
	window.OnOpen = render
	return window
end

return IndexWindow
