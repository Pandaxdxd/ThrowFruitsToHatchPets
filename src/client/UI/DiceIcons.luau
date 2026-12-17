--!strict
-- Ícone de Dado da Sorte: cubinho na cor do tier com as bolinhas da face. Faces 1 a 6 desenham as
-- bolinhas; faces maiores mostram o número. face = nil desenha uma bolinha só (dado "parado").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dice = require(Shared.Dice)

local DiceIcons = {}

-- Posições das bolinhas numa grade 3x3 (0..1)
local LAYOUTS: { [number]: { Vector2 } } = {
	[1] = { Vector2.new(0.5, 0.5) },
	[2] = { Vector2.new(0.27, 0.27), Vector2.new(0.73, 0.73) },
	[3] = { Vector2.new(0.27, 0.27), Vector2.new(0.5, 0.5), Vector2.new(0.73, 0.73) },
	[4] = {
		Vector2.new(0.27, 0.27),
		Vector2.new(0.73, 0.27),
		Vector2.new(0.27, 0.73),
		Vector2.new(0.73, 0.73),
	},
	[5] = {
		Vector2.new(0.27, 0.27),
		Vector2.new(0.73, 0.27),
		Vector2.new(0.5, 0.5),
		Vector2.new(0.27, 0.73),
		Vector2.new(0.73, 0.73),
	},
	[6] = {
		Vector2.new(0.27, 0.24),
		Vector2.new(0.73, 0.24),
		Vector2.new(0.27, 0.5),
		Vector2.new(0.73, 0.5),
		Vector2.new(0.27, 0.76),
		Vector2.new(0.73, 0.76),
	},
}

local function pip(parent: Instance, position: Vector2, color: Color3)
	local dot = Instance.new("Frame")
	dot.Name = "Pip"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(position.X, position.Y)
	dot.Size = UDim2.fromScale(0.19, 0.19)
	dot.BackgroundColor3 = color
	dot.BorderSizePixel = 0
	dot.ZIndex = 3
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = dot
	dot.Parent = parent
end

-- Desenha (ou redesenha) a face no ícone.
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

-- Cria o ícone quadrado.
function DiceIcons.Create(tierId: string, face: number?): Frame
	local tier = Dice.get(tierId) or Dice.List[1]
	local icon = Instance.new("Frame")
	icon.Name = "DiceIcon"
	icon:SetAttribute("Tier", tier.Id)
	icon.BackgroundColor3 = tier.Color
	icon.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.2, 0)
	c.Parent = icon
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = tier.Color:Lerp(Color3.new(0, 0, 0), 0.55)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = icon
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = icon
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
	shade.Parent = icon
	if tier.Shine then
		local shine = Instance.new("Frame")
		shine.Name = "Shine"
		shine.AnchorPoint = Vector2.new(0.5, 0.5)
		shine.Position = UDim2.fromScale(0.62, 0.5)
		shine.Size = UDim2.fromScale(0.14, 1.6)
		shine.Rotation = 35
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BackgroundTransparency = 0.55
		shine.BorderSizePixel = 0
		shine.ZIndex = 2
		shine.Parent = icon
		icon.ClipsDescendants = true
	end
	DiceIcons.SetFace(icon, face)
	return icon
end

-- Fileira de dados (ex.: na loja de iscas).
function DiceIcons.Row(tierIds: { string }): Frame
	local row = Instance.new("Frame")
	row.Name = "DiceRow"
	row.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0.02, 0)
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
