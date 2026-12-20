--!strict
-- Paleta, fontes e helpers visuais no estilo Dark Pixel-Voxel:
-- fundo azul-obsidiana escuro de alto contraste, cantos secos pixelados, chanfros 3D internos
-- e contorno escuro grosso (sem pinos LEGO externos).

local TweenService = game:GetService("TweenService")

local Theme = {
	TitleFont = Enum.Font.FredokaOne,
	TextFont = Enum.Font.GothamBold,

	Background = Color3.fromHex("#171C2E"),
	BackgroundTransparency = 0.04,
	Panel = Color3.fromHex("#232A45"),
	PanelLight = Color3.fromHex("#313B5E"),
	PanelDeep = Color3.fromHex("#101424"),
	Accent = Color3.fromHex("#E63570"),
	Secondary = Color3.fromHex("#2185E8"),
	Success = Color3.fromHex("#2FA84F"),
	Error = Color3.fromHex("#DF3838"),
	Coins = Color3.fromHex("#FFD54F"),
	Text = Color3.fromHex("#FFFFFF"),
	SubText = Color3.fromHex("#B6C2E2"),
	Stroke = Color3.fromHex("#0A0C14"),
	Disabled = Color3.fromHex("#4D5675"),
}

function Theme.lighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

function Theme.darken(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

-- Cantos secos pixelados (mantém assinatura antiga scale/offset, mas clampados para blocos nítidos)
function Theme.corner(parent: Instance, scale: number?, offset: number?): UICorner
	local corner = Instance.new("UICorner")
	if offset ~= nil and offset > 0 then
		corner.CornerRadius = UDim.new(0, math.min(offset, 6))
	elseif scale ~= nil and scale >= 0.45 then
		corner.CornerRadius = UDim.new(0, 4)
	else
		corner.CornerRadius = UDim.new(0, 3)
	end
	corner.Parent = parent
	return corner
end

function Theme.pixelCorner(parent: Instance, px: number?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, px or 2)
	corner.Parent = parent
	return corner
end

function Theme.stroke(parent: Instance, thickness: number?, color: Color3?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness or 3
	stroke.Color = color or Theme.Stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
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
	local value = UDim.new(scale or 0.025, 0)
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

-- Chanfro pixelado interno (faixa clara no topo + sombra sólida embaixo) que dá relevo 3D de bloco
function Theme.pixelBevel(parent: GuiObject, baseColor: Color3, bottomPx: number?)
	local top = parent:FindFirstChild("PixelTopBevel") :: Frame?
	if not top then
		top = Instance.new("Frame")
		top.Name = "PixelTopBevel"
		top.BorderSizePixel = 0
		top.Size = UDim2.new(1, 0, 0, 3)
		top.Position = UDim2.new(0, 0, 0, 0)
		top.BackgroundTransparency = 0.25
		top.ZIndex = parent.ZIndex + 1
		top.Parent = parent
	end
	if top then
		top.BackgroundColor3 = Theme.lighten(baseColor, 0.42)
	end

	local bot = parent:FindFirstChild("PixelBotBevel") :: Frame?
	if not bot then
		bot = Instance.new("Frame")
		bot.Name = "PixelBotBevel"
		bot.BorderSizePixel = 0
		bot.AnchorPoint = Vector2.new(0, 1)
		bot.Size = UDim2.new(1, 0, 0, bottomPx or 4)
		bot.Position = UDim2.fromScale(0, 1)
		bot.BackgroundTransparency = 0.15
		bot.ZIndex = parent.ZIndex + 1
		bot.Parent = parent
	end
	if bot then
		bot.BackgroundColor3 = Theme.darken(baseColor, 0.42)
	end
end

-- Pequenos rebites pixelados internos nos cantos de barras de título
function Theme.pixelRivets(parent: GuiObject)
	local specs = {
		{ x = 0, offX = 6, y = 0, offY = 6 },
		{ x = 0, offX = 6, y = 1, offY = -11 },
	}
	for i, sp in specs do
		local dot = Instance.new("Frame")
		dot.Name = "PixelRivet_" .. i
		dot.BorderSizePixel = 0
		dot.Size = UDim2.fromOffset(5, 5)
		dot.Position = UDim2.new(sp.x, sp.offX, sp.y, sp.offY)
		dot.BackgroundColor3 = if i == 1 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
		dot.BackgroundTransparency = if i == 1 then 0.52 else 0.65
		dot.ZIndex = parent.ZIndex + 2
		dot.Parent = parent
	end
end

-- Textura sutil quadriculada dentro do fundo escuro das janelas
function Theme.pixelBackdropGrid(parent: GuiObject)
	local holder = Instance.new("Frame")
	holder.Name = "PixelBackdrop"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ClipsDescendants = true
	holder.ZIndex = 0
	holder.Parent = parent

	for row = 0, 5 do
		for col = 0, 7 do
			if (row + col) % 2 == 0 then
				local cell = Instance.new("Frame")
				cell.BorderSizePixel = 0
				cell.BackgroundColor3 = Color3.new(1, 1, 1)
				cell.BackgroundTransparency = 0.965
				cell.Position = UDim2.fromScale(col / 8, row / 6)
				cell.Size = UDim2.fromScale(1 / 8, 1 / 6)
				cell.ZIndex = 0
				cell.Parent = holder
			end
		end
	end
end

-- Animação tátil de clique em bloco pixelado
function Theme.press(target: GuiObject)
	local scale = target:FindFirstChild("PressScale") :: UIScale?
	if not scale then
		local created = Instance.new("UIScale")
		created.Name = "PressScale"
		created.Parent = target
		scale = created
	end
	local s = scale :: UIScale
	local down = TweenService:Create(s, TweenInfo.new(0.05, Enum.EasingStyle.Quad), { Scale = 0.93 })
	down:Play()
	down.Completed:Once(function()
		TweenService:Create(s, TweenInfo.new(0.11, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
end

return Theme
