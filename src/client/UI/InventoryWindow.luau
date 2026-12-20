--!strict
-- Inventário no estilo Dark Pixel-Voxel: grade de cards com faixa de raridade, contador,
-- equipe do cercado, "Melhores no cercado", venda em massa e painel lateral 3D giratório.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterFactory = require(Shared.Factories.CharacterFactory)
local Characters = require(Shared.Characters)
local Format = require(Shared.Util.Format)
local Formulas = require(Shared.Formulas)
local Localization = require(Shared.Localization)
local Rarities = require(Shared.Rarities)

local Components = require(script.Parent.Components)
local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local InventoryWindow = {}

local function passes(): { [string]: boolean }
	return {
		ExtraSlots = DataController:HasPass("ExtraSlots"),
		BigBackpack = DataController:HasPass("BigBackpack"),
	}
end

local function makeStatBox(parent: Instance, pos: UDim2, size: UDim2, borderCol: Color3): TextLabel
	local box = Instance.new("Frame")
	box.BackgroundColor3 = Theme.PanelDeep
	box.BorderSizePixel = 0
	box.Position = pos
	box.Size = size
	box.Parent = parent
	Theme.pixelCorner(box, 2)
	Theme.stroke(box, 2, borderCol)
	return Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.92, 0.84),
		Position = UDim2.fromScale(0.04, 0.08),
		MaxSize = 21,
		Parent = box,
	})
end

function InventoryWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Inventory_Title"), Color3.fromHex("#8B5CF6"), "bag")
	local content = window.Content

	-- Barra superior com contadores em blocos escuros + ações rápidas
	local top = Instance.new("Frame")
	top.Name = "TopBar"
	top.BackgroundTransparency = 1
	top.Size = UDim2.fromScale(1, 0.115)
	top.Parent = content

	local countLabel =
		makeStatBox(top, UDim2.fromScale(0, 0.08), UDim2.fromScale(0.175, 0.84), Color3.fromHex("#8B5CF6"))
	local teamLabel =
		makeStatBox(top, UDim2.fromScale(0.185, 0.08), UDim2.fromScale(0.215, 0.84), Theme.Secondary)
	teamLabel.TextColor3 = Color3.fromHex("#7DD3FC")

	local equipBest = Components.Button(T("Inventory_EquipBest"), Theme.Secondary, function()
		Components.Invoke("EquipBest")
	end)
	equipBest.Size = UDim2.fromScale(0.275, 0.84)
	equipBest.Position = UDim2.fromScale(0.41, 0.08)
	equipBest.Parent = top

	local sellLow = Components.Button(T("Inventory_SellLow"), Theme.Error, function()
		Components.ConfirmDialog(T("Inventory_ConfirmSellLow"), function()
			Components.Invoke("SellBulk", 2)
		end)
	end)
	sellLow.Size = UDim2.fromScale(0.305, 0.84)
	sellLow.Position = UDim2.fromScale(0.695, 0.08)
	sellLow.Parent = top

	-- Grade de cards (esquerda)
	local scroll = Components.Scroll(content, UDim2.fromScale(0.64, 0.86), UDim2.fromScale(0, 0.14))
	Components.ResponsiveGrid(scroll, 4, 1.16, 8)
	local emptyLabel = Components.Label({
		Text = T("Inventory_Empty"),
		Color = Theme.SubText,
		Size = UDim2.fromScale(0.6, 0.2),
		Position = UDim2.fromScale(0.02, 0.4),
		MaxSize = 22,
		Parent = content,
	})

	-- Painel lateral de inspeção 3D (direita)
	local panel = Components.Card(Theme.Panel, Color3.fromHex("#8B5CF6"))
	panel.Name = "Inspector"
	panel.Size = UDim2.fromScale(0.34, 0.86)
	panel.Position = UDim2.fromScale(0.66, 0.14)
	panel.Parent = content

	local showcaseBox = Instance.new("Frame")
	showcaseBox.Name = "ShowcaseBox"
	showcaseBox.BackgroundColor3 = Theme.PanelDeep
	showcaseBox.BorderSizePixel = 0
	showcaseBox.Position = UDim2.fromScale(0.06, 0.04)
	showcaseBox.Size = UDim2.fromScale(0.88, 0.39)
	showcaseBox.ZIndex = 2
	showcaseBox.Parent = panel
	Theme.pixelCorner(showcaseBox, 2)
	local showcaseStroke = Theme.stroke(showcaseBox, 2.5, Theme.PanelLight)

	local viewportHolder = Instance.new("Frame")
	viewportHolder.Name = "ViewportHolder"
	viewportHolder.BackgroundTransparency = 1
	viewportHolder.Size = UDim2.fromScale(1, 1)
	viewportHolder.ZIndex = 3
	viewportHolder.Parent = showcaseBox

	local hint = Components.Label({
		Text = T("Inventory_SelectHint"),
		Color = Theme.SubText,
		Size = UDim2.fromScale(0.86, 0.22),
		Position = UDim2.fromScale(0.07, 0.44),
		MaxSize = 20,
		Parent = panel,
	})
	hint.ZIndex = 3

	local nameLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.9, 0.095),
		Position = UDim2.fromScale(0.05, 0.445),
		MaxSize = 24,
		Parent = panel,
	})
	nameLabel.ZIndex = 3

	local detailLabel = Components.Label({
		Text = "",
		Color = Theme.SubText,
		Size = UDim2.fromScale(0.9, 0.065),
		Position = UDim2.fromScale(0.05, 0.54),
		MaxSize = 18,
		Parent = panel,
	})
	detailLabel.ZIndex = 3

	local selectedUid: string? = nil
	local spinModel: Model? = nil

	local equipButton = Components.Button("", Theme.Success, function()
		local uid = selectedUid
		if not uid then
			return
		end
		local equipped = DataController:Get("Equipped") or {}
		if table.find(equipped, uid) then
			Components.Invoke("Unequip", uid)
		else
			Components.Invoke("Equip", uid)
		end
	end)
	equipButton.Size = UDim2.fromScale(0.88, 0.105)
	equipButton.Position = UDim2.fromScale(0.06, 0.625)
	equipButton.ZIndex = 3
	equipButton.Parent = panel

	local sellButton = Components.Button("", Theme.Error, function()
		local uid = selectedUid
		if uid then
			if Components.Invoke("Sell", uid) then
				selectedUid = nil
			end
		end
	end)
	sellButton.Size = UDim2.fromScale(0.88, 0.105)
	sellButton.Position = UDim2.fromScale(0.06, 0.745)
	sellButton.ZIndex = 3
	sellButton.Parent = panel

	local lockButton = Components.Button("", Theme.PanelLight, function()
		if selectedUid then
			Components.Invoke("ToggleLock", selectedUid)
		end
	end)
	lockButton.Size = UDim2.fromScale(0.88, 0.105)
	lockButton.Position = UDim2.fromScale(0.06, 0.865)
	lockButton.ZIndex = 3
	lockButton.Parent = panel

	local cardsByUid: { [string]: Frame } = {}

	local function refreshPanel()
		local data = DataController:Get()
		local entry = if data and selectedUid then Formulas.findInventoryEntry(data, selectedUid) else nil
		viewportHolder:ClearAllChildren()
		spinModel = nil
		local hasEntry = entry ~= nil
		hint.Visible = not hasEntry
		for _, object in { nameLabel, detailLabel, equipButton, sellButton, lockButton } :: { GuiObject } do
			object.Visible = hasEntry
		end
		if not entry or not data then
			selectedUid = nil
			showcaseStroke.Color = Theme.PanelLight
			return
		end
		local def = Characters.get(entry.id)
		if not def then
			return
		end
		local rarity = Rarities.get(def.Rarity)
		local maxZone = Formulas.maxZoneOrder(data.UnlockedZones)
		local income = Formulas.characterIncome(def.Id, maxZone)
		showcaseStroke.Color = rarity.Color
		nameLabel.Text = def.Name
		nameLabel.TextColor3 = rarity.Color
		detailLabel.Text = T(rarity.NameKey) .. " • " .. T("Inventory_Income", { Format.short(income) })
		local isEquipped = table.find(data.Equipped, entry.uid) ~= nil
		equipButton.Text = if isEquipped then T("Inventory_Unequip") else T("Inventory_Equip")
		Components.SetButtonColor(equipButton, if isEquipped then Theme.PanelLight else Theme.Success)
		sellButton.Text = T("Inventory_Sell", { Format.short(Formulas.sellValue(def.Id, maxZone)) })
		Components.SetButtonColor(sellButton, if entry.locked then Theme.Disabled else Theme.Error)
		lockButton.Text = if entry.locked then T("Inventory_Unlock") else T("Inventory_Lock")
		local model = CharacterFactory.create(def.Id, { showName = false })
		local viewport = Components.ModelViewport(model, 0.72)
		viewport.Parent = viewportHolder
		spinModel = model
	end

	local function refreshGrid()
		local data = DataController:Get()
		if not data then
			return
		end
		for _, card in cardsByUid do
			card:Destroy()
		end
		cardsByUid = {}
		local maxZone = Formulas.maxZoneOrder(data.UnlockedZones)
		local list = table.clone(data.Inventory)
		table.sort(list, function(a, b)
			local da, db = Characters.get(a.id), Characters.get(b.id)
			local ra = if da then Rarities.order(da.Rarity) else 0
			local rb = if db then Rarities.order(db.Rarity) else 0
			if ra ~= rb then
				return ra > rb
			end
			local ia, ib = Formulas.characterIncome(a.id, maxZone), Formulas.characterIncome(b.id, maxZone)
			if ia ~= ib then
				return ia > ib
			end
			return a.uid < b.uid
		end)
		for index, entry in list do
			local def = Characters.get(entry.id)
			if def then
				local rarity = Rarities.get(def.Rarity)
				local isSelected = entry.uid == selectedUid
				local cardBase = Theme.Panel:Lerp(rarity.Color, 0.18)

				local card = Instance.new("TextButton")
				card.Name = entry.uid
				card.LayoutOrder = index
				card.AutoButtonColor = false
				card.BorderSizePixel = 0
				card.Text = ""
				card.BackgroundColor3 = cardBase
				card.Parent = scroll
				Theme.pixelCorner(card, 2)
				Theme.stroke(
					card,
					if isSelected then 3.2 else 2.4,
					if isSelected then Color3.new(1, 1, 1) else rarity.Color
				)
				Theme.pixelBevel(card, cardBase, 3)

				-- Faixa superior colorida de raridade
				local topStrip = Instance.new("Frame")
				topStrip.Name = "RarityTop"
				topStrip.BorderSizePixel = 0
				topStrip.Size = UDim2.new(1, 0, 0, 4)
				topStrip.BackgroundColor3 = rarity.Color
				topStrip.ZIndex = 3
				topStrip.Parent = card

				local rarityLbl = Components.Label({
					Text = T(rarity.NameKey),
					Color = rarity.Color,
					Size = UDim2.fromScale(0.62, 0.16),
					Position = UDim2.fromScale(0.05, 0.07),
					XAlign = Enum.TextXAlignment.Left,
					MaxSize = 12,
					Parent = card,
				})
				rarityLbl.ZIndex = 3

				-- equipado / travado em ícones pixel art no canto do card
				local status = Instance.new("Frame")
				status.Name = "Status"
				status.BackgroundTransparency = 1
				status.Size = UDim2.fromScale(0.36, 0.18)
				status.Position = UDim2.fromScale(0.6, 0.05)
				status.ZIndex = 3
				status.Parent = card
				local statusLayout = Instance.new("UIListLayout")
				statusLayout.FillDirection = Enum.FillDirection.Horizontal
				statusLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
				statusLayout.Padding = UDim.new(0.04, 0)
				statusLayout.Parent = status
				for _, iconId in
					{
						if table.find(data.Equipped, entry.uid) then "check" else nil,
						if entry.locked then "lock" else nil,
					}
				do
					local icon = PixelIcons.Create(iconId)
					if icon then
						icon.Size = UDim2.fromScale(1, 1)
						icon.ZIndex = 4
						icon.Parent = status
					end
				end

				local petName = Components.Label({
					Text = def.Name,
					Font = Theme.TitleFont,
					Size = UDim2.fromScale(0.9, 0.38),
					Position = UDim2.fromScale(0.05, 0.25),
					MaxSize = 17,
					Parent = card,
				})
				petName.ZIndex = 3

				local incPill = Instance.new("Frame")
				incPill.Name = "IncomePill"
				incPill.BackgroundColor3 = Theme.PanelDeep
				incPill.BorderSizePixel = 0
				incPill.Position = UDim2.fromScale(0.08, 0.7)
				incPill.Size = UDim2.fromScale(0.84, 0.22)
				incPill.ZIndex = 3
				incPill.Parent = card
				Theme.pixelCorner(incPill, 2)

				local incLbl = Components.Label({
					Text = T("Inventory_Income", { Format.short(Formulas.characterIncome(def.Id, maxZone)) }),
					Font = Theme.TitleFont,
					Color = Theme.Coins,
					Size = UDim2.fromScale(0.92, 0.88),
					Position = UDim2.fromScale(0.04, 0.06),
					MaxSize = 15,
					Parent = incPill,
				})
				incLbl.ZIndex = 4

				card.Activated:Connect(function()
					Theme.press(card)
					selectedUid = entry.uid
					refreshGrid()
					refreshPanel()
				end)
				cardsByUid[entry.uid] = card :: any
			end
		end
		emptyLabel.Visible = #list == 0
		local capacity = Formulas.inventorySize(data, passes())
		local slots = Formulas.teamSlots(data, passes())
		countLabel.Text = T("Inventory_Count", { #data.Inventory, capacity })
		teamLabel.Text = T("Inventory_Team", { #data.Equipped, slots })
	end

	local function refreshAll()
		refreshGrid()
		refreshPanel()
	end

	track(DataController:OnChanged("Inventory", function()
		if window.IsOpen then
			refreshAll()
		end
	end))
	track(DataController:OnChanged("Equipped", function()
		if window.IsOpen then
			refreshAll()
		end
	end))
	track(DataController:OnChanged("Upgrades", function()
		if window.IsOpen then
			refreshGrid()
		end
	end))
	track(DataController.PassesChanged:Connect(function()
		if window.IsOpen then
			refreshGrid()
		end
	end))
	track(RunService.RenderStepped:Connect(function(dt)
		if spinModel and window.IsOpen then
			spinModel:PivotTo(spinModel:GetPivot() * CFrame.Angles(0, dt * 1.2, 0))
		end
	end))
	window.OnOpen = refreshAll
	return window
end

return InventoryWindow
