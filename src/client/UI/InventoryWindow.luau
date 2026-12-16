--!strict
-- Inventário: grade de cards, contador, equipe, "Equipar melhores", venda em massa e painel lateral com 3D.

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
local Theme = require(script.Parent.Theme)
local DataController = require(script.Parent.Parent.Controllers.DataController)

local InventoryWindow = {}

local function passes(): { [string]: boolean }
	return {
		ExtraSlots = DataController:HasPass("ExtraSlots"),
		BigBackpack = DataController:HasPass("BigBackpack"),
	}
end

function InventoryWindow.Create(track: (any) -> ()): Components.Window
	local T = Localization.T
	local window = Components.Window(T("Inventory_Title"), Color3.fromHex("#A64DFF"))
	local content = window.Content

	-- Barra superior
	local top = Instance.new("Frame")
	top.BackgroundTransparency = 1
	top.Size = UDim2.fromScale(1, 0.12)
	top.Parent = content
	local countLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.18, 1),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 24,
		Parent = top,
	})
	local teamLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Secondary,
		Size = UDim2.fromScale(0.22, 1),
		Position = UDim2.fromScale(0.18, 0),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 24,
		Parent = top,
	})
	local equipBest = Components.Button(T("Inventory_EquipBest"), Theme.Secondary, function()
		Components.Invoke("EquipBest")
	end)
	equipBest.Size = UDim2.fromScale(0.27, 0.85)
	equipBest.Position = UDim2.fromScale(0.41, 0.075)
	equipBest.Parent = top
	local sellLow = Components.Button(T("Inventory_SellLow"), Theme.Error, function()
		Components.ConfirmDialog(T("Inventory_ConfirmSellLow"), function()
			Components.Invoke("SellBulk", 2)
		end)
	end)
	sellLow.Size = UDim2.fromScale(0.31, 0.85)
	sellLow.Position = UDim2.fromScale(0.69, 0.075)
	sellLow.Parent = top

	-- Grade de cards
	local scroll = Components.Scroll(content, UDim2.fromScale(0.64, 0.86), UDim2.fromScale(0, 0.14))
	Components.ResponsiveGrid(scroll, 4, 1.15)
	local emptyLabel = Components.Label({
		Text = T("Inventory_Empty"),
		Color = Theme.SubText,
		Size = UDim2.fromScale(0.6, 0.2),
		Position = UDim2.fromScale(0.02, 0.4),
		MaxSize = 24,
		Parent = content,
	})

	-- Painel lateral
	local panel = Components.Card(Theme.Panel)
	panel.Size = UDim2.fromScale(0.34, 0.86)
	panel.Position = UDim2.fromScale(0.66, 0.14)
	panel.Parent = content
	local viewportHolder = Instance.new("Frame")
	viewportHolder.BackgroundTransparency = 1
	viewportHolder.Size = UDim2.fromScale(1, 0.42)
	viewportHolder.Parent = panel
	local hint = Components.Label({
		Text = T("Inventory_SelectHint"),
		Color = Theme.SubText,
		Size = UDim2.fromScale(0.9, 0.2),
		Position = UDim2.fromScale(0.05, 0.4),
		MaxSize = 22,
		Parent = panel,
	})
	local nameLabel = Components.Label({
		Text = "",
		Font = Theme.TitleFont,
		Size = UDim2.fromScale(0.92, 0.1),
		Position = UDim2.fromScale(0.04, 0.42),
		MaxSize = 26,
		Parent = panel,
	})
	local detailLabel = Components.Label({
		Text = "",
		Color = Theme.SubText,
		Size = UDim2.fromScale(0.92, 0.07),
		Position = UDim2.fromScale(0.04, 0.52),
		MaxSize = 20,
		Parent = panel,
	})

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
	equipButton.Size = UDim2.fromScale(0.9, 0.11)
	equipButton.Position = UDim2.fromScale(0.05, 0.61)
	equipButton.Parent = panel
	local sellButton = Components.Button("", Theme.Error, function()
		local uid = selectedUid
		if uid then
			if Components.Invoke("Sell", uid) then
				selectedUid = nil
			end
		end
	end)
	sellButton.Size = UDim2.fromScale(0.9, 0.11)
	sellButton.Position = UDim2.fromScale(0.05, 0.735)
	sellButton.Parent = panel
	local lockButton = Components.Button("", Theme.PanelLight, function()
		if selectedUid then
			Components.Invoke("ToggleLock", selectedUid)
		end
	end)
	lockButton.Size = UDim2.fromScale(0.9, 0.11)
	lockButton.Position = UDim2.fromScale(0.05, 0.86)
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
			return
		end
		local def = Characters.get(entry.id)
		if not def then
			return
		end
		local rarity = Rarities.get(def.Rarity)
		local maxZone = Formulas.maxZoneOrder(data.UnlockedZones)
		local income = Formulas.characterIncome(def.Id, maxZone)
		nameLabel.Text = def.Name
		nameLabel.TextColor3 = rarity.Color
		detailLabel.Text = T(rarity.NameKey)
			.. " • "
			.. T("Inventory_Income", { Format.short(income) })
			.. " 💰"
		local isEquipped = table.find(data.Equipped, entry.uid) ~= nil
		equipButton.Text = if isEquipped then T("Inventory_Unequip") else T("Inventory_Equip")
		Components.SetButtonColor(equipButton, if isEquipped then Theme.PanelLight else Theme.Success)
		sellButton.Text = T("Inventory_Sell", { Format.short(Formulas.sellValue(def.Id, maxZone)) })
		Components.SetButtonColor(sellButton, if entry.locked then Theme.Disabled else Theme.Error)
		lockButton.Text = if entry.locked then T("Inventory_Unlock") else T("Inventory_Lock")
		local model = CharacterFactory.create(def.Id, { showName = false })
		local viewport = Components.ModelViewport(model, 0.7)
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
				local card = Instance.new("TextButton")
				card.Name = entry.uid
				card.LayoutOrder = index
				card.AutoButtonColor = false
				card.Text = ""
				card.BackgroundColor3 = Theme.darken(rarity.Color, 0.45)
				card.Parent = scroll
				Theme.corner(card, 0.14)
				local stroke = Theme.stroke(card, 3, rarity.Color)
				stroke.Color = if entry.uid == selectedUid then Color3.new(1, 1, 1) else rarity.Color
				Theme.gradient(card, Theme.darken(rarity.Color, 0.25), Theme.darken(rarity.Color, 0.6))
				Components.Label({
					Text = def.Name,
					Font = Theme.TitleFont,
					Size = UDim2.fromScale(0.92, 0.42),
					Position = UDim2.fromScale(0.04, 0.2),
					MaxSize = 18,
					Parent = card,
				})
				Components.Label({
					Text = T("Inventory_Income", { Format.short(Formulas.characterIncome(def.Id, maxZone)) }),
					Color = Theme.Coins,
					Size = UDim2.fromScale(0.92, 0.2),
					Position = UDim2.fromScale(0.04, 0.68),
					MaxSize = 16,
					Parent = card,
				})
				Components.Label({
					Text = T(rarity.NameKey),
					Color = rarity.Color,
					Size = UDim2.fromScale(0.6, 0.16),
					Position = UDim2.fromScale(0.04, 0.03),
					XAlign = Enum.TextXAlignment.Left,
					MaxSize = 12,
					Parent = card,
				})
				local icons = ""
				if table.find(data.Equipped, entry.uid) then
					icons ..= "✅"
				end
				if entry.locked then
					icons ..= "🔒"
				end
				Components.Label({
					Text = icons,
					Size = UDim2.fromScale(0.4, 0.18),
					Position = UDim2.fromScale(0.58, 0.02),
					XAlign = Enum.TextXAlignment.Right,
					MaxSize = 16,
					Stroke = false,
					Parent = card,
				})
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
