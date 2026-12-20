--!strict
-- Índice no estilo Dark Pixel-Voxel: abas temáticas por zona + evento,
-- barra segmentada de descoberta, personagens 3D descobertos e silhuetas "???".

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
	local window = Components.Window(T("Index_Title"), Color3.fromHex("#D97706"), "book")
	local content = window.Content

	local zoneIds = Formulas.indexZoneIds()
	local tabCount = #zoneIds

	-- Abas horizontais roláveis por zona
	local tabs = Instance.new("ScrollingFrame")
	tabs.Name = "ZoneTabs"
	tabs.BackgroundTransparency = 1
	tabs.BorderSizePixel = 0
	tabs.Size = UDim2.fromScale(1, 0.115)
	tabs.CanvasSize = UDim2.fromScale(tabCount / 5, 0)
	tabs.ScrollingDirection = Enum.ScrollingDirection.X
	tabs.ScrollBarThickness = 5
	tabs.ScrollBarImageColor3 = Theme.Coins
	tabs.Parent = content

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0.002, 0)
	tabLayout.Parent = tabs

	-- Faixa de progresso da zona atual
	local progBarBox = Instance.new("Frame")
	progBarBox.Name = "ProgressStrip"
	progBarBox.BackgroundColor3 = Theme.PanelDeep
	progBarBox.BorderSizePixel = 0
	progBarBox.Position = UDim2.fromScale(0, 0.13)
	progBarBox.Size = UDim2.fromScale(1, 0.085)
	progBarBox.Parent = content
	Theme.pixelCorner(progBarBox, 2)
	Theme.stroke(progBarBox, 2, Theme.PanelLight)

	local progress = Components.ProgressBar(Theme.Coins, 10)
	progress.Frame.Size = UDim2.fromScale(0.48, 0.72)
	progress.Frame.Position = UDim2.fromScale(0.015, 0.14)
	progress.Frame.Parent = progBarBox

	local bonusLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Success,
		Size = UDim2.fromScale(0.48, 0.78),
		Position = UDim2.fromScale(0.51, 0.11),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 18,
		Parent = progBarBox,
	})

	-- Grade de personagens
	local scroll = Components.Scroll(content, UDim2.fromScale(1, 0.69), UDim2.fromScale(0, 0.23))
	Components.ResponsiveGrid(scroll, 6, 1.36, 7)

	-- Rodapé com bônus acumulado
	local footerBox = Instance.new("Frame")
	footerBox.Name = "TotalFooter"
	footerBox.BackgroundColor3 = Theme.PanelDeep
	footerBox.BorderSizePixel = 0
	footerBox.Position = UDim2.fromScale(0, 0.935)
	footerBox.Size = UDim2.fromScale(1, 0.065)
	footerBox.Parent = content
	Theme.pixelCorner(footerBox, 2)
	Theme.stroke(footerBox, 2, Theme.Coins)

	local totalLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.96, 0.86),
		Position = UDim2.fromScale(0.02, 0.07),
		MaxSize = 17,
		Parent = footerBox,
	})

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
			local z = Zones.get(zoneId)
			local activeColor = if z then z.ThemeColor else Theme.Accent
			Components.SetButtonColor(button, if zoneId == currentZone then activeColor else Theme.PanelLight)
		end

		local maxZone = Formulas.maxZoneOrder(DataController:Get("UnlockedZones"))
		for order, def in Characters.ByZone[currentZone] or {} do
			local discovered = index[def.Id] == true
			local rarity = Rarities.get(def.Rarity)
			local cardColor = if discovered then Theme.Panel:Lerp(rarity.Color, 0.16) else Theme.PanelDeep

			local card = Components.Card(cardColor)
			card.Name = def.Id
			card.LayoutOrder = order
			card.Parent = scroll

			local stroke = card:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if discovered then rarity.Color else Theme.PanelLight
			end

			if discovered then
				local topStrip = Instance.new("Frame")
				topStrip.Name = "RarityStrip"
				topStrip.BorderSizePixel = 0
				topStrip.Size = UDim2.new(1, 0, 0, 4)
				topStrip.BackgroundColor3 = rarity.Color
				topStrip.ZIndex = 3
				topStrip.Parent = card
			end

			local holder = Instance.new("Frame")
			holder.Name = "Portrait"
			holder.BackgroundColor3 = Theme.PanelDeep
			holder.BackgroundTransparency = if discovered then 0.35 else 0
			holder.BorderSizePixel = 0
			holder.Position = UDim2.fromScale(0.06, 0.08)
			holder.Size = UDim2.fromScale(0.88, 0.54)
			holder.ZIndex = 2
			holder.Parent = card
			Theme.pixelCorner(holder, 2)

			local model = CharacterFactory.create(
				def.Id,
				{ showName = false, silhouette = not discovered, noEffects = not discovered }
			)
			local viewport = Components.ModelViewport(model, 0.72)
			viewport.ZIndex = 3
			viewport.Parent = holder
			if not discovered then
				viewport.Ambient = Color3.new(0, 0, 0)
				viewport.LightColor = Color3.new(0, 0, 0)
			end

			local petName = Components.Label({
				Text = if discovered then def.Name else T("Index_Unknown"),
				Font = Theme.TitleFont,
				Color = if discovered then rarity.Color else Theme.SubText,
				Size = UDim2.fromScale(0.92, 0.18),
				Position = UDim2.fromScale(0.04, 0.64),
				MaxSize = 15,
				Parent = card,
			})
			petName.ZIndex = 3

			local subLbl = Components.Label({
				Text = T(rarity.NameKey) .. (if discovered
					then " • " .. Format.short(Formulas.characterIncome(def.Id, maxZone)) .. "/s"
					else ""),
				Color = if discovered then Theme.Coins else rarity.Color,
				Size = UDim2.fromScale(0.92, 0.13),
				Position = UDim2.fromScale(0.04, 0.83),
				MaxSize = 12,
				Parent = card,
			})
			subLbl.ZIndex = 3
		end

		local found, total = Formulas.indexProgress(index, currentZone)
		local zoneObj = Zones.get(currentZone)
		progress.Fill.BackgroundColor3 = if zoneObj then zoneObj.ThemeColor else Theme.Coins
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
		button.Size = UDim2.fromScale(0.96 / tabCount, 0.84)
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
