--!strict
-- Paleta, fontes e utilitários do sistema visual do Figma ("Componentes da Doca"):
-- corpo oceânico azul-petróleo escuro (#153341), cartões e cabeçalhos em pergaminho creme (#F8E0AF),
-- contornos nítidos azul-tinta (#0E202B), botões pastéis táteis (dourado, água-marinha, menta, coral)
-- e texto escuro de alto contraste sobre botões claros (e branco sobre fundos escuros).

local TweenService = game:GetService("TweenService")

local Theme = {
	TitleFont = Enum.Font.FredokaOne,
	TextFont = Enum.Font.GothamBold,

	-- Superfícies oceânicas escuras (janelas e pílulas do HUD)
	Background = Color3.fromHex("#153341"),
	BackgroundTransparency = 0.02,
	Panel = Color3.fromHex("#1C3F4F"),
	PanelLight = Color3.fromHex("#265163"),
	PanelDeep = Color3.fromHex("#0F242E"),

	-- Superfícies pergaminho / areia quente (cabeçalhos e cartões do Figma)
	Cream = Color3.fromHex("#F8E0AF"),
	CreamLight = Color3.fromHex("#FDECC4"),
	CreamDark = Color3.fromHex("#EBD09B"),
	CreamBorder = Color3.fromHex("#C8A76E"),

	-- Tinta escura e contornos
	Ink = Color3.fromHex("#0E202B"),
	InkMuted = Color3.fromHex("#475E6B"),
	Stroke = Color3.fromHex("#0E202B"),

	-- Paleta de ações e categorias do kit visual do Figma
	Accent = Color3.fromHex("#F5C77E"), -- Pêssego / dourado quente
	Secondary = Color3.fromHex("#6FE0D3"), -- Água-marinha (EQUIPAR)
	Success = Color3.fromHex("#84DF9B"), -- Verde menta (Equipada / sucesso)
	Error = Color3.fromHex("#F28E82"), -- Coral salmão (Fechar X / erro)
	Coins = Color3.fromHex("#F9CF5D"), -- Ouro vibrante (PESCAR AQUI / Comprar)
	EventPurple = Color3.fromHex("#63489F"), -- Roxo do Evento Celestial
	Lime = Color3.fromHex("#A6E896"), -- Verde lima pastel (Upgrades)
	Lavender = Color3.fromHex("#C4A5F2"), -- Lavanda pastel (Índice / Admin)
	Sky = Color3.fromHex("#8EDDF7"), -- Azul céu pastel (Rebirth)
	Eyebrow = Color3.fromHex("#7BC9D6"), -- Micro-títulos em caixa alta

	Text = Color3.fromHex("#FFFFFF"),
	SubText = Color3.fromHex("#A3CED9"),
	Disabled = Color3.fromHex("#A8BFC8"), -- Cinza aço (BLOQUEADO / Auto OFF)
}

function Theme.lighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

function Theme.darken(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

-- Retorna true quando a cor é clara o suficiente para texto azul-tinta escuro (#0E202B), igual ao Figma.
function Theme.isLight(color: Color3): boolean
	return (0.299 * color.R + 0.587 * color.G + 0.114 * color.B) > 0.48
end

-- Cantos arredondados suaves estilo Figma (10-16 px em painéis, 8-12 px em botões e cartões)
function Theme.corner(parent: Instance, scale: number?, offset: number?): UICorner
	local corner = Instance.new("UICorner")
	if offset ~= nil and offset > 0 then
		corner.CornerRadius = UDim.new(0, offset)
	elseif scale ~= nil and scale >= 0.45 then
		corner.CornerRadius = UDim.new(0.5, 0)
	elseif scale ~= nil and scale > 0 then
		corner.CornerRadius = UDim.new(0, math.clamp(math.floor(scale * 56 + 0.5), 6, 18))
	else
		corner.CornerRadius = UDim.new(0, 10)
	end
	corner.Parent = parent
	return corner
end

function Theme.pixelCorner(parent: Instance, px: number?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, math.max(px or 8, 6))
	corner.Parent = parent
	return corner
end

function Theme.stroke(parent: Instance, thickness: number?, color: Color3?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness or 2.5
	stroke.Color = color or Theme.Stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = parent
	return stroke
end

function Theme.textStroke(parent: Instance, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness or 1.8
	stroke.Color = Theme.Stroke
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = parent
	return stroke
end

function Theme.padding(parent: Instance, scale: number?): UIPadding
	local padding = Instance.new("UIPadding")
	local value = UDim.new(scale or 0.024, 0)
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

-- Chanfro inferior suave 2.5D (dá volume tátil aos botões e cabeçalhos igual ao Figma)
function Theme.pixelBevel(parent: GuiObject, baseColor: Color3, bottomPx: number?)
	local bot = parent:FindFirstChild("BottomLip") :: Frame?
	if not bot then
		bot = Instance.new("Frame")
		bot.Name = "BottomLip"
		bot.BorderSizePixel = 0
		bot.AnchorPoint = Vector2.new(0, 1)
		bot.Size = UDim2.new(1, 0, 0, bottomPx or 4)
		bot.Position = UDim2.fromScale(0, 1)
		bot.BackgroundTransparency = 0.25
		bot.ZIndex = parent.ZIndex + 1
		bot.Parent = parent
	end
	if bot then
		bot.BackgroundColor3 = Theme.darken(baseColor, 0.34)
	end
end

-- Mantidos como no-op compatíveis caso algum módulo antigo chame
function Theme.pixelRivets(_parent: GuiObject) end
function Theme.pixelBackdropGrid(_parent: GuiObject) end

-- Animação tátil de clique
function Theme.press(target: GuiObject)
	local scale = target:FindFirstChild("PressScale") :: UIScale?
	if not scale then
		local created = Instance.new("UIScale")
		created.Name = "PressScale"
		created.Parent = target
		scale = created
	end
	local s = scale :: UIScale
	local down = TweenService:Create(s, TweenInfo.new(0.05, Enum.EasingStyle.Quad), { Scale = 0.94 })
	down:Play()
	down.Completed:Once(function()
		TweenService:Create(s, TweenInfo.new(0.11, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
end

return Theme
