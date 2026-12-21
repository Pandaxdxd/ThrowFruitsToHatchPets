--!strict
-- Componentes reutilizáveis do sistema visual do Figma ("Componentes da Doca"):
-- janelas azul-petróleo profundo com faixa de título em pergaminho creme (#F8E0AF),
-- badge de ícone pixel-art à esquerda, botão X coral, botões táteis pastéis com texto azul-tinta
-- automático por contraste, barras de progresso arredondadas e retratos 3D (Varas, Frutas e Pets).
-- Mantém 100% de compatibilidade com todos os nomes e assinaturas usadas pelos controllers e janelas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared.Localization)
local Remotes = require(Shared.Remotes)

local PixelIcons = require(script.Parent.PixelIcons)
local Theme = require(script.Parent.Theme)
local NotificationController = require(script.Parent.Parent.Controllers.NotificationController)
local SoundController = require(script.Parent.Parent.Controllers.SoundController)

local Components = {}

function Components.Invoke(name: string, ...: any): boolean
	local remote = Remotes.Functions[name]
	if not remote then
		return false
	end
	local args = table.pack(...)
	local ok, result = pcall(function()
		return remote:InvokeServer(table.unpack(args, 1, args.n))
	end)
	if not ok or type(result) ~= "table" then
		NotificationController:ShowKey("Err_Generic", nil, "error")
		return false
	end
	if not result.ok then
		NotificationController:ShowKey(result.err or "Err_Generic", nil, "error")
		return false
	end
	SoundController:Play("Purchase")
	return true
end

function Components.ResponsiveGrid(
	scroll: ScrollingFrame,
	columns: number,
	aspect: number,
	padding: number?
): UIGridLayout
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	local pad = padding or 8
	grid.CellPadding = UDim2.fromOffset(pad, pad)
	grid.Parent = scroll
	local function update()
		local width = scroll.AbsoluteSize.X - scroll.ScrollBarThickness - pad
		local cell = math.max(40, math.floor(width / columns - pad))
		grid.CellSize = UDim2.fromOffset(cell, math.floor(cell * aspect))
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
	return grid
end

export type Window = {
	Frame: CanvasGroup,
	Content: Frame,
	TitleLabel: TextLabel,
	TitleBar: Frame,
	EyebrowLabel: TextLabel,
	IsOpen: boolean,
	OnOpen: (() -> ())?,
	Open: (self: Window) -> (),
	Close: (self: Window, instant: boolean?) -> (),
	Toggle: (self: Window) -> (),
}

export type ProgressBar = {
	Frame: Frame,
	Fill: Frame,
	Label: TextLabel,
	Set: (self: ProgressBar, alpha: number, text: string?) -> (),
}

local root: ScreenGui? = nil
local openWindow: Window? = nil

function Components.SetRoot(gui: ScreenGui)
	root = gui
	openWindow = nil
end

function Components.GetRoot(): ScreenGui?
	return root
end

function Components.GetOpenWindow(): Window?
	return openWindow
end

function Components.CloseAll()
	if openWindow then
		openWindow:Close()
	end
end

local function maxText(label: TextLabel | TextButton, size: number)
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = size
	constraint.MinTextSize = 8
	constraint.Parent = label
end

export type LabelProps = {
	Text: string?,
	Size: UDim2?,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	Font: Enum.Font?,
	Color: Color3?,
	XAlign: Enum.TextXAlignment?,
	YAlign: Enum.TextYAlignment?,
	LayoutOrder: number?,
	MaxSize: number?,
	Stroke: boolean?,
	RichText: boolean?,
	Wrapped: boolean?,
	Name: string?,
	Parent: Instance?,
}

function Components.Label(props: LabelProps): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = props.Name or "Label"
	label.BackgroundTransparency = 1
	label.Size = props.Size or UDim2.fromScale(1, 1)
	label.Position = props.Position or UDim2.new()
	label.AnchorPoint = props.AnchorPoint or Vector2.zero
	label.Font = props.Font or Theme.TextFont
	label.TextColor3 = props.Color or Theme.Text
	label.TextScaled = true
	label.TextWrapped = props.Wrapped ~= false
	label.RichText = props.RichText == true
	label.TextXAlignment = props.XAlign or Enum.TextXAlignment.Center
	label.TextYAlignment = props.YAlign or Enum.TextYAlignment.Center
	label.LayoutOrder = props.LayoutOrder or 0
	label.Text = props.Text or ""
	maxText(label, props.MaxSize or 28)
	if props.Stroke == true then
		Theme.textStroke(label, 1.6)
	end
	label.Parent = props.Parent
	return label
end

local function applyButtonContrast(button: TextButton, bg: Color3)
	local light = Theme.isLight(bg)
	button.TextColor3 = if light then Theme.Ink else Theme.Text
	local textStroke = button:FindFirstChild("TextOutline") :: UIStroke?
	if textStroke then
		textStroke.Enabled = not light
	end
end

-- Botão estilo Figma: arredondado, contorno azul-tinta nítido, gradiente leve, chanfro inferior
-- e texto automaticamente azul-tinta (#0E202B) em cores claras/pastéis ou branco em cores escuras!
function Components.Button(text: string, color: Color3?, onClick: (() -> ())?): TextButton
	local base = color or Theme.Coins
	local button = Instance.new("TextButton")
	button.Name = "Button"
	button.AutoButtonColor = false
	button.BackgroundColor3 = base
	button.BorderSizePixel = 0
	button.Size = UDim2.fromScale(1, 1)
	button.Font = Theme.TitleFont
	button.TextScaled = true
	button.Text = text
	Theme.corner(button, nil, 9)
	Theme.stroke(button, 2.4, Theme.Stroke)
	Theme.gradient(button, Theme.lighten(base, 0.08), Theme.darken(base, 0.08))
	Theme.pixelBevel(button, base, 3)

	local textStroke = Instance.new("UIStroke")
	textStroke.Name = "TextOutline"
	textStroke.Thickness = 1.6
	textStroke.Color = Theme.Stroke
	textStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	textStroke.Parent = button
	applyButtonContrast(button, base)

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.18, 0)
	padding.PaddingLeft = UDim.new(0.08, 0)
	padding.PaddingRight = UDim.new(0.08, 0)
	padding.Parent = button
	maxText(button, 22)

	button.Activated:Connect(function()
		Theme.press(button)
		if onClick then
			onClick()
		end
	end)
	return button
end

function Components.SetButtonColor(button: TextButton, color: Color3)
	button.BackgroundColor3 = color
	local gradient = button:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = ColorSequence.new(Theme.lighten(color, 0.08), Theme.darken(color, 0.08))
	end
	Theme.pixelBevel(button, color, 3)
	applyButtonContrast(button, color)
end

-- Bloco quadrado pastel do MENU DA DOCA (Figma Frame 1/4):
-- fundo pastel arredondado, contorno azul-tinta, ícone pixel art nítido e legenda escura embaixo.
function Components.IconButton(emoji: string, label: string, color: Color3?, onClick: (() -> ())?): TextButton
	local base = color or Theme.Secondary
	local light = Theme.isLight(base)
	local button = Instance.new("TextButton")
	button.Name = "IconButton"
	button.AutoButtonColor = false
	button.BackgroundColor3 = base
	button.BorderSizePixel = 0
	button.Size = UDim2.fromScale(1, 1)
	button.Text = ""
	Theme.corner(button, nil, 11)
	Theme.stroke(button, 2.5, Theme.Stroke)
	Theme.gradient(button, Theme.lighten(base, 0.08), Theme.darken(base, 0.08))
	Theme.pixelBevel(button, base, 4)

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = button

	local pixelArt = PixelIcons.Create(emoji)
	if pixelArt then
		pixelArt.AnchorPoint = Vector2.new(0.5, 0)
		pixelArt.Position = UDim2.fromScale(0.5, 0.08)
		pixelArt.Size = UDim2.fromScale(0.56, 0.56)
		pixelArt.ZIndex = 3
		pixelArt.Parent = button
	else
		local ico = Components.Label({
			Name = "Emoji",
			Text = emoji,
			Size = UDim2.fromScale(1, 0.54),
			Position = UDim2.fromScale(0, 0.08),
			MaxSize = 44,
			Stroke = false,
			Parent = button,
		})
		ico.ZIndex = 3
	end

	local caption = Components.Label({
		Name = "Caption",
		Text = label,
		Color = if light then Theme.Ink else Theme.Text,
		Size = UDim2.fromScale(0.92, 0.28),
		Position = UDim2.fromScale(0.04, 0.64),
		Font = Theme.TitleFont,
		MaxSize = 15,
		Stroke = not light,
		Parent = button,
	})
	caption.ZIndex = 3

	button.Activated:Connect(function()
		Theme.press(button)
		if onClick then
			onClick()
		end
	end)
	return button
end

-- Barra de progresso arredondada estilo Figma (trilho oceânico escuro + preenchimento menta/temático)
function Components.ProgressBar(color: Color3?, _segmentCount: number?): ProgressBar
	local fillCol = color or Theme.Success

	local frame = Instance.new("Frame")
	frame.Name = "ProgressBar"
	frame.BackgroundColor3 = Theme.PanelDeep
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ClipsDescendants = true
	Theme.corner(frame, nil, 7)
	Theme.stroke(frame, 2, Theme.Stroke)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = fillCol
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 2
	fill.Parent = frame
	Theme.corner(fill, nil, 6)

	local label = Components.Label({
		Name = "Text",
		Text = "",
		Font = Theme.TitleFont,
		Color = Theme.Text,
		MaxSize = 16,
		Stroke = true,
		Parent = frame,
	})
	label.ZIndex = 4

	local bar = { Frame = frame, Fill = fill, Label = label } :: any
	function bar.Set(self: ProgressBar, alpha: number, text: string?)
		local a = math.clamp(alpha, 0, 1)
		self.Fill.Size = UDim2.fromScale(if a > 0.001 then math.max(a, 0.04) else 0, 1)
		if text ~= nil then
			self.Label.Text = text
		end
	end
	return bar
end

function Components.Card(color: Color3?, accentStripe: Color3?): Frame
	local base = color or Theme.Cream
	local card = Instance.new("Frame")
	card.Name = "Card"
	card.BackgroundColor3 = base
	card.BorderSizePixel = 0
	card.Size = UDim2.fromScale(1, 1)
	Theme.corner(card, nil, 12)
	Theme.stroke(card, 2.4, Theme.Stroke)
	Theme.pixelBevel(card, base, 3)

	if accentStripe then
		local stripe = Instance.new("Frame")
		stripe.Name = "AccentStripe"
		stripe.BorderSizePixel = 0
		stripe.Position = UDim2.fromOffset(0, 0)
		stripe.Size = UDim2.new(0, 5, 1, 0)
		stripe.BackgroundColor3 = accentStripe
		stripe.ZIndex = 2
		stripe.Parent = card
	end
	return card
end

function Components.Scroll(parent: Instance, size: UDim2?, position: UDim2?): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = size or UDim2.fromScale(1, 1)
	scroll.Position = position or UDim2.new()
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 7
	scroll.ScrollBarImageColor3 = Theme.Cream
	scroll.Parent = parent
	return scroll
end

function Components.FitCanvas(scroll: ScrollingFrame, layout: UIGridStyleLayout)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
	local function fit()
		scroll.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 14)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()
end

local function animateOpen(frame: CanvasGroup)
	local scale = frame:FindFirstChild("OpenScale") :: UIScale
	frame.Visible = true
	scale.Scale = 0.86
	frame.GroupTransparency = 1
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(frame, TweenInfo.new(0.12), { GroupTransparency = 0 }):Play()
end

local function animateClose(frame: CanvasGroup, instant: boolean?)
	local scale = frame:FindFirstChild("OpenScale") :: UIScale
	if instant then
		frame.Visible = false
		return
	end
	TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 0.88 }):Play()
	local fade = TweenService:Create(frame, TweenInfo.new(0.12), { GroupTransparency = 1 })
	fade:Play()
	fade.Completed:Once(function()
		if frame.GroupTransparency >= 0.99 then
			frame.Visible = false
		end
	end)
end

-- Janela padrão Figma ("Componentes da Doca"):
-- corpo azul-petróleo profundo (#153341), faixa superior em pergaminho creme (#F8E0AF),
-- badge colorido com ícone pixel art à esquerda, micro-título + título em azul-tinta escuro e botão X coral.
function Components.Window(
	title: string,
	accent: Color3?,
	headerIconId: string?,
	eyebrowText: string?
): Window
	assert(root, "Components.SetRoot não foi chamado")
	local badgeColor = accent or Theme.Secondary

	local frame = Instance.new("CanvasGroup")
	frame.Name = "Window"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.49)
	frame.Size = UDim2.fromScale(0.76, 0.78)
	frame.BackgroundColor3 = Theme.Background
	frame.BackgroundTransparency = Theme.BackgroundTransparency
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Active = true
	frame.ZIndex = 10
	frame.Parent = root
	Theme.corner(frame, nil, 16)
	Theme.stroke(frame, 3.2, Theme.Stroke)

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.MaxSize = Vector2.new(1020, 660)
	sizeConstraint.Parent = frame
	local scale = Instance.new("UIScale")
	scale.Name = "OpenScale"
	scale.Parent = frame

	-- Faixa de cabeçalho em pergaminho creme (#F8E0AF) igual aos Frames 2/4 e 3/4 do Figma!
	local titleBar = Instance.new("Frame")
	titleBar.Name = "TitleBar"
	titleBar.BackgroundColor3 = Theme.Cream
	titleBar.BorderSizePixel = 0
	titleBar.Size = UDim2.fromScale(1, 0.135)
	titleBar.ZIndex = 3
	titleBar.Parent = frame
	Theme.gradient(titleBar, Theme.CreamLight, Theme.Cream)
	Theme.pixelBevel(titleBar, Theme.Cream, 4)

	local divider = Instance.new("Frame")
	divider.Name = "TitleDivider"
	divider.BorderSizePixel = 0
	divider.AnchorPoint = Vector2.new(0, 1)
	divider.Position = UDim2.fromScale(0, 1)
	divider.Size = UDim2.new(1, 0, 0, 3)
	divider.BackgroundColor3 = Theme.Stroke
	divider.ZIndex = 5
	divider.Parent = titleBar

	-- Badge colorido quadrado do ícone à esquerda
	local titleOffsetX = 0.03
	if headerIconId then
		local badge = Instance.new("Frame")
		badge.Name = "HeaderIconBadge"
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.fromScale(0.02, 0.48)
		badge.Size = UDim2.fromScale(0.68, 0.68)
		badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
		badge.BackgroundColor3 = badgeColor
		badge.BorderSizePixel = 0
		badge.ZIndex = 5
		badge.Parent = titleBar
		Theme.corner(badge, nil, 9)
		Theme.stroke(badge, 2.2, Theme.Stroke)

		local ico = PixelIcons.Create(headerIconId)
		if ico then
			ico.AnchorPoint = Vector2.new(0.5, 0.5)
			ico.Position = UDim2.fromScale(0.5, 0.5)
			ico.Size = UDim2.fromScale(0.74, 0.74)
			ico.ZIndex = 6
			ico.Parent = badge
		end
		titleOffsetX = 0.095
	end

	local eyebrowLabel = Components.Label({
		Name = "Eyebrow",
		Text = eyebrowText or "",
		Font = Theme.TextFont,
		Color = Theme.InkMuted,
		Size = UDim2.fromScale(0.58, 0.24),
		Position = UDim2.fromScale(titleOffsetX, 0.12),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 13,
		Stroke = false,
		Parent = titleBar,
	})
	eyebrowLabel.ZIndex = 5

	local hasEyebrow = eyebrowText ~= nil and eyebrowText ~= ""
	local titleLabel = Components.Label({
		Name = "Title",
		Text = title,
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.58, if hasEyebrow then 0.56 else 0.74),
		Position = UDim2.fromScale(titleOffsetX, if hasEyebrow then 0.34 else 0.13),
		XAlign = Enum.TextXAlignment.Left,
		MaxSize = 34,
		Stroke = false,
		Parent = titleBar,
	})
	titleLabel.ZIndex = 5

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromScale(0, 0.135)
	content.Size = UDim2.fromScale(1, 0.865)
	content.ZIndex = 3
	content.Parent = frame
	Theme.padding(content, 0.022)

	local window = {
		Frame = frame,
		Content = content,
		TitleLabel = titleLabel,
		TitleBar = titleBar,
		EyebrowLabel = eyebrowLabel,
		IsOpen = false,
		OnOpen = nil,
	} :: any

	function window.Open(self: Window)
		if openWindow and openWindow ~= self then
			openWindow:Close(true)
		end
		openWindow = self
		self.IsOpen = true
		if self.OnOpen then
			task.spawn(self.OnOpen)
		end
		animateOpen(self.Frame)
	end

	function window.Close(self: Window, instant: boolean?)
		if openWindow == self then
			openWindow = nil
		end
		self.IsOpen = false
		animateClose(self.Frame, instant)
	end

	function window.Toggle(self: Window)
		if self.IsOpen then
			self:Close()
		else
			self:Open()
		end
	end

	-- Botão X quadrado coral (igual ao Figma)
	local close = Components.Button("X", Theme.Error, function()
		window:Close()
	end)
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.fromScale(0.982, 0.48)
	close.Size = UDim2.fromScale(0.62, 0.62)
	close.SizeConstraint = Enum.SizeConstraint.RelativeYY
	close.ZIndex = 6
	close.Parent = titleBar

	return window :: Window
end

function Components.ConfirmDialog(text: string, onYes: () -> ())
	if not root then
		return
	end
	local overlay = Instance.new("TextButton")
	overlay.Name = "ConfirmOverlay"
	overlay.Text = ""
	overlay.AutoButtonColor = false
	overlay.BackgroundColor3 = Theme.PanelDeep
	overlay.BackgroundTransparency = 0.35
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 50
	overlay.Parent = root

	local box = Components.Card(Theme.Cream)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(0.42, 0.3)
	box.ZIndex = 51
	box.Parent = overlay
	local constraint = Instance.new("UISizeConstraint")
	constraint.MinSize = Vector2.new(280, 165)
	constraint.Parent = box

	local label = Components.Label({
		Text = text,
		Font = Theme.TitleFont,
		Color = Theme.Ink,
		Size = UDim2.fromScale(0.88, 0.48),
		Position = UDim2.fromScale(0.06, 0.08),
		MaxSize = 22,
		Stroke = false,
		Parent = box,
	})
	label.ZIndex = 52

	local function close()
		overlay:Destroy()
	end
	local yes = Components.Button(Localization.T("Confirm_Yes"), Theme.Success, function()
		close()
		onYes()
	end)
	yes.Size = UDim2.fromScale(0.41, 0.26)
	yes.Position = UDim2.fromScale(0.06, 0.64)
	yes.ZIndex = 52
	yes.Parent = box
	local no = Components.Button(Localization.T("Confirm_No"), Theme.Error, close)
	no.Size = UDim2.fromScale(0.41, 0.26)
	no.Position = UDim2.fromScale(0.53, 0.64)
	no.ZIndex = 52
	no.Parent = box
	overlay.Activated:Connect(close)
end

function Components.Tooltip(target: GuiObject, text: string)
	local tip: TextLabel? = nil
	target.MouseEnter:Connect(function()
		if tip or not root then
			return
		end
		local label = Components.Label({
			Name = "Tooltip",
			Text = text,
			Color = Theme.Text,
			Size = UDim2.fromOffset(220, 38),
			MaxSize = 16,
			Stroke = false,
			Parent = root,
		})
		label.BackgroundTransparency = 0.04
		label.BackgroundColor3 = Theme.Background
		label.ZIndex = 60
		Theme.corner(label, nil, 8)
		Theme.stroke(label, 2, Theme.Coins)
		local location = UserInputService:GetMouseLocation()
		label.Position = UDim2.fromOffset(location.X + 16, location.Y - 40)
		tip = label
	end)
	target.MouseLeave:Connect(function()
		if tip then
			tip:Destroy()
			tip = nil
		end
	end)
	target.Destroying:Connect(function()
		if tip then
			tip:Destroy()
			tip = nil
		end
	end)
end

-- ViewportFrame com câmera enquadrando o modelo (frente do modelo = -Z).
function Components.ModelViewport(model: Model, zoom: number?): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Viewport"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(220, 226, 238)
	viewport.LightColor = Color3.fromRGB(255, 252, 245)
	viewport.LightDirection = Vector3.new(-0.4, -1, 0.6)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 38
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	model:PivotTo(CFrame.new())
	model.Parent = viewport
	Components.FitCamera(viewport, model, zoom)
	return viewport
end

function Components.FitCamera(viewport: ViewportFrame, model: Model, zoom: number?)
	local camera = viewport.CurrentCamera
	if not camera then
		return
	end
	local cf, size = model:GetBoundingBox()
	local radius = size.Magnitude / 2
	local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * (zoom or 1)
	local center = cf.Position
	camera.CFrame = CFrame.lookAt(center + Vector3.new(distance * 0.25, distance * 0.15, -distance), center)
end

local function buildSharedModel(category: string, id: string, params: { [string]: any }?): Model?
	local models = Shared:FindFirstChild("Models")
	local folder = models and models:FindFirstChild(category)
	local module = folder and folder:FindFirstChild(id)
	if not module or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, model = pcall(function()
		return (require(module) :: any).build(params)
	end)
	if not ok or typeof(model) ~= "Instance" or not model:IsA("Model") then
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	return model
end

-- Retrato 3D de estúdio de uma Vara (diagonal elegante usando Models/Rods/<rodId>)
function Components.RodViewport(rodId: string, zoom: number?): (ViewportFrame?, Model?)
	local model = buildSharedModel("Rods", rodId, { IncludeDropLine = true })
	if not model then
		return nil, nil
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "RodViewport"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(224, 230, 242)
	viewport.LightColor = Color3.fromRGB(255, 250, 240)
	viewport.LightDirection = Vector3.new(-0.5, -0.9, 0.7)

	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	model:PivotTo(CFrame.Angles(0, math.rad(24), math.rad(-42)))
	model.Parent = viewport

	local cf, size = model:GetBoundingBox()
	local maxExtent = math.max(size.X, size.Y, size.Z * 0.7)
	local dist = (maxExtent * 0.54) / math.tan(math.rad(camera.FieldOfView * 0.5)) * (zoom or 1.08)
	local center = cf.Position
	camera.CFrame = CFrame.lookAt(center + Vector3.new(0, dist * 0.08, dist), center)
	return viewport, model
end

-- Retrato 3D de estúdio de uma Fruta (ângulo 3/4 usando Models/Fruits/<fruitId>)
function Components.FruitViewport(fruitId: string, zoom: number?): (ViewportFrame?, Model?)
	local model = buildSharedModel("Fruits", fruitId)
	if not model then
		return nil, nil
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "FruitViewport"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(226, 232, 244)
	viewport.LightColor = Color3.fromRGB(255, 252, 242)
	viewport.LightDirection = Vector3.new(-0.45, -1, 0.65)

	local camera = Instance.new("Camera")
	camera.FieldOfView = 36
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	model:PivotTo(CFrame.Angles(math.rad(10), math.rad(35), 0))
	model.Parent = viewport

	local cf, size = model:GetBoundingBox()
	local radius = size.Magnitude * 0.5
	local dist = (radius / math.tan(math.rad(camera.FieldOfView * 0.5))) * (zoom or 0.92)
	local center = cf.Position
	camera.CFrame = CFrame.lookAt(center + Vector3.new(dist * 0.18, dist * 0.24, dist), center)
	return viewport, model
end

return Components
