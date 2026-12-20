--!strict
-- Ícone de Dado da Sorte no estilo Dark Pixel-Voxel: cubinho quadrado com contorno escuro,
-- chanfro pixelado e bolinhas quadradas nítidas (1..6) ou número central.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dice = require(Shared.Dice)

local DiceIcons = {}

local LAYOUTS: { [number]: { Vector2 } } = {
	[1] = { Vector2.new(0.5, 0.5) },
	[2] = { Vector2.new(0.28, 0.28), Vector2.new(0.72, 0.72) },
	[3] = { Vector2.new(0.28, 0.28), Vector2.new(0.5, 0.5), Vector2.new(0.72, 0.72) },
	[4] = {
		Vector2.new(0.28, 0.28),
		Vector2.new(0.72, 0.28),
		Vector2.new(0.28, 0.72),
		Vector2.new(0.72, 0.72),
	},
	[5] = {
		Vector2.new(0.28, 0.28),
		Vector2.new(0.72, 0.28),
		Vector2.new(0.5, 0.5),
		Vector2.new(0.28, 0.72),
		Vector2.new(0.72, 0.72),
	},
	[6] = {
		Vector2.new(0.28, 0.24),
		Vector2.new(0.72, 0.24),
		Vector2.new(0.28, 0.5),
		Vector2.new(0.72, 0.5),
		Vector2.new(0.28, 0.76),
		Vector2.new(0.72, 0.76),
	},
}

local function pip(parent: Instance, position: Vector2, color: Color3)
	local dot = Instance.new("Frame")
	dot.Name = "Pip"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(position.X, position.Y)
	dot.Size = UDim2.fromScale(0.2, 0.2)
	dot.BackgroundColor3 = color
	dot.BorderSizePixel = 0
	dot.ZIndex = 3
	dot.Parent = parent
end

function DiceIcons.SetFace(icon: Frame, face: number?)
	local tier = Dice.get(tostring(icon:GetAttribute("Tier"))) or Dice.List[1]
	for _, child in icon:GetChildren() do
		if child.Name == "Pip" or child.Name == "Number" then
			child:Destroy()
		end
	end
	local n = face or 1
	local layout = LAYOUTS[n]
	if layout then
		for _, position in layout do
			pip(icon, position, tier.Pip)
		end
	else
		local text = Instance.new("TextLabel")
		text.Name = "Number"
		text.BackgroundTransparency = 1
		text.Size = UDim2.fromScale(0.86, 0.86)
		text.Position = UDim2.fromScale(0.07, 0.07)
		text.Font = Enum.Font.FredokaOne
		text.TextScaled = true
		text.TextColor3 = tier.Pip
		text.Text = tostring(n)
		text.ZIndex = 3
		text.Parent = icon
	end
end

function DiceIcons.Create(tierId: string, face: number?): Frame
	local tier = Dice.get(tierId) or Dice.List[1]
	local icon = Instance.new("Frame")
	icon.Name = "DiceIcon"
	icon:SetAttribute("Tier", tier.Id)
	icon.BackgroundColor3 = tier.Color
	icon.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 2)
	c.Parent = icon
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromHex("#0A0C14")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Miter
	s.Parent = icon
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = icon

	-- Sombra pixelada embaixo + luz no topo do dado
	local bot = Instance.new("Frame")
	bot.Name = "Shade"
	bot.BorderSizePixel = 0
	bot.AnchorPoint = Vector2.new(0, 1)
	bot.Position = UDim2.fromScale(0, 1)
	bot.Size = UDim2.new(1, 0, 0, 2)
	bot.BackgroundColor3 = tier.Color:Lerp(Color3.new(0, 0, 0), 0.35)
	bot.ZIndex = 2
	bot.Parent = icon

	if tier.Shine then
		local shine = Instance.new("Frame")
		shine.Name = "Shine"
		shine.BorderSizePixel = 0
		shine.Position = UDim2.new(0, 0, 0, 0)
		shine.Size = UDim2.new(1, 0, 0, 3)
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BackgroundTransparency = 0.45
		shine.ZIndex = 2
		shine.Parent = icon
	end
	DiceIcons.SetFace(icon, face)
	return icon
end

function DiceIcons.Row(tierIds: { string }): Frame
	local row = Instance.new("Frame")
	row.Name = "DiceRow"
	row.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 5)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = row
	for i, tierId in tierIds do
		local icon = DiceIcons.Create(tierId, nil)
		icon.LayoutOrder = i
		icon.Size = UDim2.fromScale(1, 1)
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon.Parent = row
	end
	return row
end

return DiceIcons
