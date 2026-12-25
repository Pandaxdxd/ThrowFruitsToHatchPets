--!strict
-- Índice no estilo do Figma ("Componentes da Doca"):
-- cabeçalho creme com badge lavanda, abas temáticas pastéis por área, faixa de progresso creme,
-- cartões de pets em creme/menta-claro com 3D ou silhueta + cadeado pixel e rodapé de bônus.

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
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local IndexWindow = {}

function IndexWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Index_Title"), Theme.Lavender, "book", T("Index_Eyebrow"))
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
	tabs.ScrollBarImageColor3 = Theme.Cream
	tabs.Parent = content

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0.002, 0)
	tabLayout.Parent = tabs

	-- Faixa creme de progresso da zona atual
	local progBarBox = Components.Card(Theme.Cream)
	progBarBox.Name = "ProgressStrip"
	progBarBox.Position = UDim2.fromScale(0, 0.13)
	progBarBox.Size = UDim2.fromScale(1, 0.088)
	progBarBox.Parent = content

	local progress = Components.ProgressBar(Theme.Success)
	progress.Frame.Size = UDim2.fromScale(0.47, 0.66)
	progress.Frame.Position = UDim2.fromScale(0.018, 0.17)
	progress.Frame.ZIndex = 3
	progress.Frame.Parent = progBarBox

	local bonusLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.48, 0.76),
		Position = UDim2.fromScale(0.505, 0.12),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 17,
		Stroke = false,
		Parent = progBarBox,
	})
	bonusLabel.ZIndex = 3

	-- Grade de personagens
	local scroll = Components.Scroll(content, UDim2.fromScale(1, 0.685), UDim2.fromScale(0, 0.235))
	Components.ResponsiveGrid(scroll, 6, 1.35, 7)

	-- Rodapé oceânico com bônus acumulado
	local footerBox = Instance.new("Frame")
	footerBox.Name = "TotalFooter"
	footerBox.BackgroundColor3 = Theme.PanelDeep
	footerBox.BorderSizePixel = 0
	footerBox.Position = UDim2.fromScale(0, 0.935)
	footerBox.Size = UDim2.fromScale(1, 0.065)
	footerBox.Parent = content
	Theme.corner(footerBox, nil, 9)
	Theme.stroke(footerBox, 2, Theme.Stroke)

	local totalLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Coins,
		Size = UDim2.fromScale(0.96, 0.84),
		Position = UDim2.fromScale(0.02, 0.08),
		MaxSize = 16,
		Stroke = false,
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
			local activeColor = if z then z.ThemeColor:Lerp(Color3.new(1, 1, 1), 0.28) else Theme.Coins
			Components.SetButtonColor(button, if zoneId == currentZone then activeColor else Theme.Panel)
		end

		local maxZone = Formulas.maxZoneOrder(DataController:Get("UnlockedZones"))
		-- Os seis da ilha e, no fim, o Secreto e o Divino (não contam no progresso nem no bônus)
		local slots: { { def: Characters.CharacterDef?, rarityId: string, special: boolean } } = {}
		for _, def in Characters.ByZone[currentZone] or {} do
			table.insert(slots, { def = def, rarityId = def.Rarity, special = false })
		end
		for _, rarityId in { "Secret", "Divine" } do
			table.insert(
				slots,
				{ def = Characters.special(currentZone, rarityId), rarityId = rarityId, special = true }
			)
		end
		for order, slot in slots do
			local def = slot.def
			local discovered = def ~= nil and index[def.Id] == true
			local rarity = Rarities.get(slot.rarityId)
			local cardColor = if slot.special
				then Theme.Cream:Lerp(rarity.Color, 0.32)
				elseif discovered then Theme.Cream:Lerp(rarity.Color, 0.14)
				else Color3.fromHex("#DCEAD6")

			local card = Components.Card(cardColor)
			card.Name = if def then def.Id else slot.rarityId
			card.LayoutOrder = order
			card.ClipsDescendants = true
			card.Parent = scroll

			local stroke = card:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = if slot.special
					then rarity.Color
					elseif discovered then Theme.Stroke
					else Color3.fromHex("#5A7269")
			end

			local holder = Instance.new("Frame")
			holder.Name = "Portrait"
			holder.BackgroundColor3 = if slot.special and not discovered
				then Theme.Cream:Lerp(rarity.Color, 0.5)
				elseif discovered then Theme.Panel
				else Color3.fromHex("#C8DBC4")
			holder.BackgroundTransparency = if discovered then 0.05 else 0.35
			holder.BorderSizePixel = 0
			holder.Position = UDim2.fromScale(0.06, 0.07)
			holder.Size = UDim2.fromScale(0.88, 0.54)
			holder.ZIndex = 3
			holder.Parent = card
			Theme.corner(holder, nil, 8)
			Theme.stroke(holder, 1.6, Theme.Stroke)

			if def then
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
			else
				local unknown = Components.Label({
					Text = "?",
					Font = Theme.TitleFont,
					Color = Theme.Ink,
					Size = UDim2.fromScale(0.8, 0.8),
					Position = UDim2.fromScale(0.1, 0.1),
					MaxSize = 60,
					Stroke = false,
					Parent = holder,
				})
				unknown.ZIndex = 4
			end
			if not discovered then
				local lockIco = PixelIcons.Create("lock")
				if lockIco then
					lockIco.AnchorPoint = Vector2.new(1, 0)
					lockIco.Position = UDim2.fromScale(0.95, 0.06)
					lockIco.Size = UDim2.fromScale(0.28, 0.28)
					lockIco.ZIndex = 5
					lockIco.Parent = holder
				end
			end

			local petName = Components.Label({
				Text = if def and discovered then def.Name else T("Index_Unknown"),
				Font = Theme.TitleFont,
				Color = Theme.Ink,
				Size = UDim2.fromScale(0.9, 0.17),
				Position = UDim2.fromScale(0.05, 0.63),
				MaxSize = 15,
				Stroke = false,
				Parent = card,
			})
			petName.ZIndex = 3

			local rarityPill = Instance.new("Frame")
			rarityPill.BackgroundColor3 = rarity.Color
			rarityPill.BorderSizePixel = 0
			rarityPill.Position = UDim2.fromScale(0.07, 0.815)
			rarityPill.Size = UDim2.fromScale(0.86, 0.145)
			rarityPill.ZIndex = 3
			rarityPill.Parent = card
			Theme.corner(rarityPill, nil, 5)
			Theme.stroke(rarityPill, 1.3, Theme.Stroke)

			local subLbl = Components.Label({
				Text = if slot.special and not discovered
					then T("Index_Odds", {
						T(rarity.NameKey),
						Format.short(Config.SpecialOdds[slot.rarityId].Odds),
					})
					else T(rarity.NameKey) .. (if def and discovered
						then " • " .. Format.short(Formulas.characterIncome(def.Id, maxZone)) .. "/s"
						else ""),
				Color = if Theme.isLight(rarity.Color) then Theme.Ink else Theme.Text,
				Size = UDim2.fromScale(0.92, 0.84),
				Position = UDim2.fromScale(0.04, 0.08),
				MaxSize = 11,
				Stroke = false,
				Parent = rarityPill,
			})
			subLbl.ZIndex = 4
		end

		local found, total = Formulas.indexProgress(index, currentZone)
		progress.Fill.BackgroundColor3 = Theme.Success
		progress:Set(if total > 0 then found / total else 0, T("Index_Progress", { found, total }))
		bonusLabel.Text = if total > 0 and found >= total then T("Index_BonusActive") else T("Index_Bonus")
		bonusLabel.TextColor3 = if total > 0 and found >= total
			then Color3.fromHex("#166534")
			else Theme.InkMuted
		local completed = Formulas.completedIndexZones(index)
		totalLabel.Text = T("Index_TotalBonus", { Format.percent(Config.IndexZoneBonus * completed) })
	end

	for order, zoneId in zoneIds do
		local zone = Zones.get(zoneId)
		local button = Components.Button(if zone then T(zone.NameKey) else zoneId, Theme.Panel, function()
			currentZone = zoneId
			render()
		end)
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
