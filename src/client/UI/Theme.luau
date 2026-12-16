--!strict
-- Cores, fontes e helpers visuais do estilo "simulator" (botões grandes, contorno grosso).

local TweenService = game:GetService("TweenService")

local Theme = {
	TitleFont = Enum.Font.FredokaOne,
	TextFont = Enum.Font.GothamBold,

	Background = Color3.fromHex("#1E1B2E"),
	BackgroundTransparency = 0.1,
	Panel = Color3.fromHex("#2A2640"),
	PanelLight = Color3.fromHex("#3A3555"),
	Accent = Color3.fromHex("#FF6FB5"),
	Secondary = Color3.fromHex("#6FD3FF"),
	Success = Color3.fromHex("#5CD65C"),
	Error = Color3.fromHex("#FF4D4D"),
	Coins = Color3.fromHex("#FFD54F"),
	Text = Color3.fromHex("#FFFFFF"),
	SubText = Color3.fromHex("#C9C3E6"),
	Stroke = Color3.fromHex("#120F1D"),
	Disabled = Color3.fromHex("#6B6680"),
}

function Theme.corner(parent: Instance, scale: number?, offset: number?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(scale or 0.2, offset or 0)
	corner.Parent = parent
	return corner
end

function Theme.stroke(parent: Instance, thickness: number?, color: Color3?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness or 3
	stroke.Color = color or Theme.Stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

function Theme.textStroke(parent: Instance, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness or 2
	stroke.Color = Theme.Stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = parent
	return stroke
end

function Theme.padding(parent: Instance, scale: number?): UIPadding
	local padding = Instance.new("UIPadding")
	local value = UDim.new(scale or 0.03, 0)
	padding.PaddingTop = value
	padding.PaddingBottom = value
	padding.PaddingLeft = value
	padding.PaddingRight = value
	padding.Parent = parent
	return padding
end

function Theme.gradient(parent: Instance, top: Color3, bottom: Color3): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Rotation = 90
	gradient.Parent = parent
	return gradient
end

function Theme.lighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

function Theme.darken(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

-- Animação de clique: escala 1 → 0.92 → 1
function Theme.press(target: GuiObject)
	local scale = target:FindFirstChild("PressScale") :: UIScale?
	if not scale then
		local created = Instance.new("UIScale")
		created.Name = "PressScale"
		created.Parent = target
		scale = created
	end
	local s = scale :: UIScale
	local down = TweenService:Create(s, TweenInfo.new(0.06, Enum.EasingStyle.Quad), { Scale = 0.92 })
	down:Play()
	down.Completed:Once(function()
		TweenService:Create(s, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
end

return Theme
