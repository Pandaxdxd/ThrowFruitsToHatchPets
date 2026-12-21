--!strict
-- Gera os ovos: usa o modelo LEGO/voxel do frontend (Shared.Models.Eggs.<zona>) quando existe; senão monta
-- o ovo antigo em camadas. Põe na casca ("Shell") a luz, as partículas e o BillboardGui com a barra.

local Format = require(script.Parent.Parent.Util.Format)
local Zones = require(script.Parent.Parent.Zones)

local EggFactory = {}

local BASE_SIZE = 8
local STRETCH_Y = 1.3

local function decoPart(shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	if shape then
		part.Shape = shape
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- Ovos em estilo voxel (pixel art 3D), como os animais: camadas empilhadas de blocos formam a silhueta
-- em degraus, com o padrão de cada área (pintas, listras, rachaduras de lava, faixas neon, estrelas).
local LAYERS = 10
local CELLS = 8 -- blocos na largura

type Layer = { y: number, width: number, height: number }

local function snap(value: number, unit: number): number
	return math.max(unit, math.floor(value / unit + 0.5) * unit)
end

local function eggLayers(s: number): { Layer }
	local unit = BASE_SIZE * s / CELLS
	local h = BASE_SIZE * STRETCH_Y * s
	local lh = h / LAYERS
	local list = {}
	for i = 0, LAYERS - 1 do
		local y = -h / 2 + (i + 0.5) * lh
		local t = y / (h / 2)
		-- base mais larga que o topo (formato de ovo)
		local r = BASE_SIZE / 2 * s * math.sqrt(math.max(0, 1 - t * t)) * (1 - 0.12 * t)
		table.insert(list, { y = y, width = snap(r * 2 + unit * 0.4, unit), height = lh })
	end
	return list
end

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, neon: boolean?)
	local part = decoPart()
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	if neon then
		part.Material = Enum.Material.Neon
	end
	part.Parent = parent
	return part
end

-- Uma camada em degrau: três caixas sobrepostas formam um "octógono" de blocos.
local function layerBlocks(parent: Instance, layer: Layer, unit: number, color: Color3, neon: boolean?)
	local w = layer.width
	local narrow = snap(w * 0.6, unit)
	local mid = snap(w * 0.84, unit)
	local cf = CFrame.new(0, layer.y, 0)
	block(parent, "Layer", Vector3.new(w, layer.height, narrow), cf, color, neon)
	block(parent, "Layer", Vector3.new(narrow, layer.height, w), cf, color, neon)
	if mid > narrow and mid < w then
		block(parent, "Layer", Vector3.new(mid, layer.height, mid), cf, color, neon)
	end
end

local AXES = {
	Vector3.new(1, 0, 0),
	Vector3.new(-1, 0, 0),
	Vector3.new(0, 0, 1),
	Vector3.new(0, 0, -1),
}

-- Bloquinho saindo da superfície de uma camada (pintas, rachaduras, estrelas).
local function surfaceBlock(
	parent: Instance,
	layer: Layer,
	unit: number,
	rng: Random,
	color: Color3,
	neon: boolean?,
	tall: number?
)
	local axis = AXES[rng:NextInteger(1, 4)]
	local side = Vector3.new(axis.Z, 0, axis.X)
	local span = math.max(0, math.floor((snap(layer.width * 0.6, unit) / unit - 1) / 2))
	local lateral = rng:NextInteger(-span, span) * unit
	local depth = unit * 0.35
	local position = axis * (layer.width / 2 + depth / 2 - 0.02) + side * lateral + Vector3.new(0, layer.y, 0)
	local size = if math.abs(axis.X) > 0
		then Vector3.new(depth, layer.height * (tall or 1), unit)
		else Vector3.new(unit, layer.height * (tall or 1), depth)
	return block(parent, "Deco", size, CFrame.new(position), color, neon)
end

function EggFactory.radius(scale: number): number
	return BASE_SIZE / 2 * STRETCH_Y * scale
end

-- Distância do centro do ovo até o chão.
function EggFactory.groundOffset(scale: number): number
	return BASE_SIZE / 2 * STRETCH_Y * scale
end

-- top = altura do topo do modelo acima do centro (enfeites dos ovos novos passam da casca)
local function buildBillboard(shell: BasePart, scale: number, isEvent: boolean, top: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Info"
	gui.Size = UDim2.new(7 * math.min(scale, 1.6), 0, 2.6 * math.min(scale, 1.6), 0)
	gui.StudsOffsetWorldSpace =
		Vector3.new(0, math.max(EggFactory.radius(scale), top) + 2.2 * math.min(scale, 1.6), 0)
	gui.MaxDistance = if isEvent then 900 else 600
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Parent = shell

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "EggName"
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.fromScale(1, 0.45)
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.Text = ""
	nameLabel.Parent = gui

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.fromScale(0.5, 0.52)
	bar.Size = UDim2.fromScale(0.95, 0.4)
	bar.BackgroundColor3 = Color3.fromRGB(30, 27, 46)
	bar.BorderSizePixel = 0
	bar.Parent = gui
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0.5, 0)
	barCorner.Parent = bar
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = bar

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromHex("#5CD65C")
	fill.BorderSizePixel = 0
	fill.Parent = bar
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.5, 0)
	fillCorner.Parent = fill

	local count = Instance.new("TextLabel")
	count.Name = "Count"
	count.BackgroundTransparency = 1
	count.Size = UDim2.fromScale(1, 1)
	count.Font = Enum.Font.GothamBold
	count.TextScaled = true
	count.TextColor3 = Color3.new(1, 1, 1)
	count.TextStrokeTransparency = 0.3
	count.Text = "0 / 0"
	count.ZIndex = 2
	count.Parent = bar

	if not isEvent then
		-- Ovos normais são pescados: em vez da barra, mostra a dificuldade em estrelas
		bar.Visible = false
		local zoneId = shell.Parent and shell.Parent.Name or ""
		local zone = Zones.get((string.gsub(zoneId, "^Egg_", "")))
		local stars = if zone then zone.Order else 1
		local starLabel = Instance.new("TextLabel")
		starLabel.Name = "Stars"
		starLabel.BackgroundTransparency = 1
		starLabel.AnchorPoint = Vector2.new(0.5, 0)
		starLabel.Position = UDim2.fromScale(0.5, 0.5)
		starLabel.Size = UDim2.fromScale(0.8, 0.38)
		starLabel.Font = Enum.Font.GothamBold
		starLabel.TextScaled = true
		starLabel.TextColor3 = Color3.fromHex("#FFD54F")
		starLabel.TextStrokeTransparency = 0.3
		starLabel.Text = "★ " .. stars
		starLabel.Parent = gui
	end

	if isEvent then
		-- Ranking ao vivo (top 3) e cronômetro acima do nome
		local top = Instance.new("BillboardGui")
		top.Name = "Top"
		top.Size = UDim2.new(10, 0, 4.5, 0)
		top.StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + Vector3.new(0, 4.2, 0)
		top.MaxDistance = 400
		top.LightInfluence = 0
		top.Parent = shell

		local list = Instance.new("TextLabel")
		list.Name = "List"
		list.BackgroundColor3 = Color3.fromRGB(30, 27, 46)
		list.BackgroundTransparency = 0.25
		list.Size = UDim2.fromScale(1, 1)
		list.Font = Enum.Font.GothamBold
		list.TextScaled = true
		list.TextColor3 = Color3.fromHex("#FFD54F")
		list.Text = ""
		list.Parent = top
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.15, 0)
		corner.Parent = list
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0.06, 0)
		padding.PaddingBottom = UDim.new(0.06, 0)
		padding.PaddingLeft = UDim.new(0.04, 0)
		padding.PaddingRight = UDim.new(0.04, 0)
		padding.Parent = list
	end

	return gui
end

-- Ovo antigo, montado em camadas (reserva quando o frontend não tem o modelo da zona).
local function buildLegacy(zone: Zones.Zone, s: number): Model
	local unit = BASE_SIZE * s / CELLS
	local h = BASE_SIZE * STRETCH_Y * s

	local model = Instance.new("Model")

	-- Casca invisível: caixa de colisão/consulta, ponto do BillboardGui, luz e partículas
	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE * s, h, BASE_SIZE * s)
	shell.Color = zone.EggColor
	shell.Transparency = 1
	shell.Anchored = true
	shell.CanCollide = false
	shell.CanQuery = true
	shell.CanTouch = false
	shell.CFrame = CFrame.new()
	shell.Parent = model

	local rng = Random.new(#zone.Id * 7919)
	local layers = eggLayers(s)
	local pattern = zone.EggPattern
	local base, accent = zone.EggColor, zone.EggAccent

	-- Corpo em camadas
	for i, layer in layers do
		local color = base
		local neon = false
		if pattern == "stripes" and (i == 3 or i == 6 or i == 9) then
			color = accent
		elseif pattern == "holo" then
			color = if i % 3 == 0 then accent else base
			neon = i % 3 == 0
		elseif pattern == "celestial" and (i == 4 or i == 7) then
			color = accent
			neon = true
		elseif pattern == "cracks" then
			color = if i <= 2 then base:Lerp(Color3.new(0, 0, 0), 0.35) else base
		end
		layerBlocks(model, layer, unit, color, neon)
	end

	-- Detalhes na superfície
	if pattern == "spots" then
		for _ = 1, 14 do
			surfaceBlock(model, layers[rng:NextInteger(2, LAYERS - 1)], unit, rng, accent)
		end
	elseif pattern == "stripes" then
		for _ = 1, 8 do
			surfaceBlock(
				model,
				layers[rng:NextInteger(2, LAYERS - 2)],
				unit,
				rng,
				accent:Lerp(base, 0.5),
				false,
				2
			)
		end
	elseif pattern == "cracks" then
		for _ = 1, 16 do
			surfaceBlock(
				model,
				layers[rng:NextInteger(2, LAYERS - 1)],
				unit,
				rng,
				accent,
				true,
				rng:NextNumber(1, 2.2)
			)
		end
	elseif pattern == "holo" then
		for _ = 1, 10 do
			surfaceBlock(model, layers[rng:NextInteger(2, LAYERS - 1)], unit, rng, Color3.new(1, 1, 1), true)
		end
	elseif pattern == "celestial" then
		for _ = 1, 14 do
			surfaceBlock(model, layers[rng:NextInteger(2, LAYERS - 1)], unit, rng, accent, true)
		end
	end

	-- Enfeite no topo de cada área
	local top = layers[LAYERS]
	local topY = top.y + top.height / 2
	local function topBlock(offset: Vector3, size: Vector3, color: Color3, neon: boolean?)
		block(model, "Topper", size * unit, CFrame.new(Vector3.new(0, topY, 0) + offset * unit), color, neon)
	end
	if pattern == "spots" then -- florzinha de cerejeira
		for _, d in
			{ Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
		do
			topBlock(d + Vector3.new(0, 0.5, 0), Vector3.new(1, 0.6, 1), Color3.fromHex("#FFC1DD"))
		end
		topBlock(Vector3.new(0, 0.6, 0), Vector3.new(1, 0.8, 1), Color3.fromHex("#FFD54F"))
	elseif pattern == "stripes" then -- broto de bambu
		topBlock(Vector3.new(0, 0.8, 0), Vector3.new(0.6, 1.6, 0.6), Color3.fromHex("#7CB342"))
		topBlock(Vector3.new(0.8, 1.4, 0), Vector3.new(1.2, 0.4, 0.6), Color3.fromHex("#9CCC65"))
	elseif pattern == "cracks" then -- brasa
		topBlock(Vector3.new(0, 0.4, 0), Vector3.new(1.4, 0.8, 1.4), Color3.fromHex("#FF6D00"), true)
	elseif pattern == "holo" then -- antena neon
		topBlock(Vector3.new(0, 1, 0), Vector3.new(0.4, 2, 0.4), Color3.fromHex("#B0BEC5"))
		topBlock(Vector3.new(0, 2.2, 0), Vector3.new(0.8, 0.8, 0.8), accent, true)
	elseif pattern == "celestial" then -- coroa dourada
		for _, d in
			{ Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
		do
			topBlock(d + Vector3.new(0, 0.7, 0), Vector3.new(0.6, 1.4, 0.6), accent, true)
		end
	end

	model.PrimaryPart = shell
	return model
end

-- Modelo novo do frontend (Shared.Models.Eggs.<zona>), ou nil se não existir / falhar.
local function buildFromModule(zone: Zones.Zone, s: number): Model?
	local folder = script.Parent.Parent:FindFirstChild("Models")
	local eggs = folder and folder:FindFirstChild("Eggs")
	local moduleScript = eggs and eggs:FindFirstChild(zone.Id)
	if not (moduleScript and moduleScript:IsA("ModuleScript")) then
		return nil
	end
	local ok, result = pcall(function()
		return (require(moduleScript) :: any).build({ Scale = s })
	end)
	if not ok or typeof(result) ~= "Instance" or not result:IsA("Model") then
		warn("[EggFactory] modelo do ovo falhou:", zone.Id, result)
		return nil
	end
	local model = result :: Model
	local shell = model:FindFirstChild("Shell")
	if not (shell and shell:IsA("BasePart")) then
		model:Destroy()
		return nil
	end
	model.PrimaryPart = shell
	-- Ancorado como o ovo antigo: o servidor, a cinemática e os ViewportFrames só movem por PivotTo
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	shell.Transparency = 1
	shell.CanQuery = true
	shell.Color = zone.EggColor
	model:PivotTo(CFrame.new())
	return model
end

-- Luz e partículas da casca (iguais para o ovo novo e o antigo).
local function addShellEffects(shell: BasePart, zone: Zones.Zone, s: number)
	local pattern = zone.EggPattern
	local light: PointLight? = nil
	if pattern == "cracks" then
		light = Instance.new("PointLight")
		light.Color = zone.EggAccent
		light.Range = 10 * s
		light.Brightness = 1.5
	elseif pattern == "holo" then
		light = Instance.new("PointLight")
		light.Color = zone.EggColor
		light.Range = 14 * s
		light.Brightness = 2
	elseif pattern == "celestial" then
		light = Instance.new("PointLight")
		light.Color = zone.EggAccent
		light.Range = 30
		light.Brightness = 3
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "Sparkle"
		sparkle.Color = ColorSequence.new(Color3.new(1, 1, 1), zone.EggAccent)
		sparkle.LightEmission = 1
		sparkle.Size = NumberSequence.new(0.8, 0)
		sparkle.Lifetime = NumberRange.new(1, 2)
		sparkle.Rate = 20
		sparkle.Speed = NumberRange.new(2, 5)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Parent = shell
	end
	if light then
		light.Parent = shell
	end

	-- Emissor de explosão usado na chocagem
	local burst = Instance.new("ParticleEmitter")
	burst.Name = "Burst"
	burst.Enabled = false
	burst.Color = ColorSequence.new(zone.EggColor, zone.EggAccent)
	burst.LightEmission = 0.6
	burst.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2 * s),
		NumberSequenceKeypoint.new(1, 0),
	})
	burst.Lifetime = NumberRange.new(0.6, 1.2)
	burst.Speed = NumberRange.new(15 * s, 30 * s)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Drag = 3
	burst.Parent = shell
end

-- Cria o modelo do ovo de uma zona. withGui = false para ViewportFrame.
function EggFactory.create(zoneId: string, scale: number?, withGui: boolean?): Model
	local zone = Zones.get(zoneId) or Zones.List[1]
	local s = scale or 1
	local isEvent = zone.Id == Zones.Event.Id

	local model = buildFromModule(zone, s) or buildLegacy(zone, s)
	model.Name = "Egg_" .. zone.Id -- antes do BillboardGui (ele lê a zona pelo nome)
	local shell = model.PrimaryPart :: BasePart
	addShellEffects(shell, zone, s)
	if withGui ~= false then
		local box, size = model:GetBoundingBox()
		buildBillboard(shell, s, isEvent, box.Y + size.Y / 2 - shell.Position.Y)
	end
	return model
end

function EggFactory.setProgress(model: Model, current: number, required: number)
	local shell = model.PrimaryPart
	if not shell then
		return
	end
	local gui = shell:FindFirstChild("Info")
	if not gui then
		return
	end
	local bar = gui:FindFirstChild("Bar")
	local fill = bar and bar:FindFirstChild("Fill") :: Frame?
	local count = bar and bar:FindFirstChild("Count") :: TextLabel?
	local alpha = if required > 0 then math.clamp(current / required, 0, 1) else 0
	if fill then
		fill.Size = UDim2.fromScale(alpha, 1)
	end
	if count then
		count.Text = Format.short(math.floor(current)) .. " / " .. Format.short(required)
	end
end

function EggFactory.setName(model: Model, text: string)
	local shell = model.PrimaryPart
	local gui = shell and shell:FindFirstChild("Info")
	local label = gui and gui:FindFirstChild("EggName") :: TextLabel?
	if label then
		label.Text = text
	end
end

function EggFactory.setTopList(model: Model, text: string)
	local shell = model.PrimaryPart
	local top = shell and shell:FindFirstChild("Top")
	local label = top and top:FindFirstChild("List") :: TextLabel?
	if label then
		label.Text = text
	end
end

return EggFactory
