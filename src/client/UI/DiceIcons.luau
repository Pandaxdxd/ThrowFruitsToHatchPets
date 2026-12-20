--!strict
-- Ícones de dados da sorte no estilo "Componentes da Doca" (Figma):
-- blocos arredondados limpos com contorno azul-tinta, pips nítidos e cores vivas por tipo de dado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dice = require(Shared.Dice)

local Theme = require(script.Parent.Theme)

local DiceIcons = {}

local PIPS: { [number]: { { number } } } = {
	[1] = { { 0.5, 0.5 } },
	[2] = { { 0.28, 0.28 }, { 0.72, 0.72 } },
	[3] = { { 0.28, 0.28 }, { 0.5, 0.5 }, { 0.72, 0.72 } },
	[4] = { { 0.28, 0.28 }, { 0.72, 0.28 }, { 0.28, 0.72 }, { 0.72, 0.72 } },
	[5] = { { 0.28, 0.28 }, { 0.72, 0.28 }, { 0.5, 0.5 }, { 0.28, 0.72 }, { 0.72, 0.72 } },
	[6] = {
		{ 0.28, 0.24 },
		{ 0.72, 0.24 },
		{ 0.28, 0.5 },
		{ 0.72, 0.5 },
		{ 0.28, 0.76 },
		{ 0.72, 0.76 },
	},
}

-- Cor das bolinhas de cada dado (Shared.Dice): branca no comum (preto), marrom no dourado, azul-escura no
-- diamante e amarela no cósmico; sem ela os pontinhos sumiam no dado preto.
local function pipColor(die: Dice.Die): Color3
	return die.Pip
end

function DiceIcons.SetFace(dieFrame: Frame, value: number)
	local pips = dieFrame:FindFirstChild("Pips")
	if not pips then
		return
	end
	pips:ClearAllChildren()
	local die = Dice.get(tostring(dieFrame:GetAttribute("DieId"))) or Dice.ById.common
	local color = pipColor(die)
	for _, pos in PIPS[math.clamp(value, 1, 6)] do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(pos[1], pos[2])
		dot.Size = UDim2.fromScale(0.2, 0.2)
		dot.BackgroundColor3 = color
		dot.BorderSizePixel = 0
		dot.ZIndex = 4
		dot.Parent = pips
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = dot
	end
end

function DiceIcons.Create(dieId: string, face: number?): Frame
	local die = Dice.get(dieId) or Dice.ById.common
	local frame = Instance.new("Frame")
	frame.Name = "Die_" .. die.Id
	frame:SetAttribute("DieId", die.Id)
	frame.BackgroundColor3 = die.Color
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.SizeConstraint = Enum.SizeConstraint.RelativeYY
	Theme.corner(frame, nil, 7)
	Theme.stroke(frame, 2, Theme.Ink)
	Theme.gradient(frame, Theme.lighten(die.Color, 0.14), Theme.darken(die.Color, 0.08))
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = frame

	local pips = Instance.new("Frame")
	pips.Name = "Pips"
	pips.BackgroundTransparency = 1
	pips.Size = UDim2.fromScale(1, 1)
	pips.ZIndex = 3
	pips.Parent = frame

	DiceIcons.SetFace(frame, face or 6)
	return frame
end

function DiceIcons.Row(dieIds: { string }): Frame
	local row = Instance.new("Frame")
	row.Name = "DiceRow"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0.05, 0)
	layout.Parent = row
	for i, id in dieIds do
		local die = DiceIcons.Create(id, if #dieIds == 1 then 6 else ((i + 3) % 6) + 1)
		die.LayoutOrder = i
		die.Parent = row
	end
	return row
end

return DiceIcons
