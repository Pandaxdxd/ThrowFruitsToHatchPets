--!strict
-- Gera o mapa por código: praça com as lojas (iscas e varas), placar, cercados dos jogadores, praia, docas
-- e o mar gigante dividido em áreas por distância. O jogador não entra no mar (paredes invisíveis).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fruits = require(Shared.Fruits)
local Rods = require(Shared.Rods)
local Training = require(Shared.Training)
local Zones = require(Shared.Zones)

local LagoBuilder = require(script.Parent.Parent.Map.LagoBuilder)
local VilaBuilder = require(script.Parent.Parent.Map.VilaBuilder)

local MapService = {}

local castSpots: { Vector3 } = {}
local leaderboardGui: SurfaceGui? = nil
local penFolders: { Model } = {}
local pondsFolder: Folder? = nil
local pondOrigins: { [number]: CFrame } = {}
local ponds: { [number]: Model } = {}

local GROUND_Y = 0.2 -- topo da grama
local WALL_HEIGHT = 80
local PEN_COUNT = 12
local PEN_SIZE = Vector2.new(46, 36)
local PEN_XS = { -165, -99, -33, 33, 99, 165 }
local PEN_ZS = { 92, 140 }
local ISLAND_HALF = 260 -- meia largura da ilha inicial (paredes invisíveis ficam aqui)
local ISLAND_BACK_Z = 230 -- fundo da ilha (atrás dos cercados)
local WALL_H = 16 -- altura da muralha da ilha
local WALL_T = 4 -- espessura da muralha da ilha

type PartProps = {
	Name: string?,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3?,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	CanCollide: boolean?,
	CanQuery: boolean?,
	Parent: Instance,
	ClassName: string?,
}

-- Vara voxel ancorada para expor na loja (Shared.Models.Rods.<id>), ou nil se não houver modelo.
local function buildRodDisplay(id: string): Model?
	local models = Shared:FindFirstChild("Models")
	local folder = models and models:FindFirstChild("Rods")
	local module = folder and folder:FindFirstChild(id)
	if not module or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, model = pcall(function()
		return (require(module) :: any).build({ IncludeDropLine = false })
	end)
	if not ok or typeof(model) ~= "Instance" or not model:IsA("Model") then
		return nil
	end
	model.Name = "DisplayRod"
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	return model
end

local function make(props: PartProps): BasePart
	local part = Instance.new(props.ClassName or "Part") :: BasePart
	if props.Shape and part:IsA("Part") then
		part.Shape = props.Shape
	end
	part.Name = props.Name or "Part"
	part.Size = props.Size
	part.CFrame = props.CFrame
	part.Color = props.Color or Color3.new(1, 1, 1)
	part.Transparency = props.Transparency or 0
	part.Anchored = true
	part.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	part.CanQuery = if props.CanQuery == nil then true else props.CanQuery
	part.CanTouch = false
	-- Estilo LEGO: todo plástico vira bloco com pinos em cima (os pinos só aparecem no material Plastic).
	-- Outros materiais (Neon, areia, madeira...) ficam lisos.
	local material = props.Material or Enum.Material.Plastic
	if material == Enum.Material.SmoothPlastic then
		material = Enum.Material.Plastic
	end
	part.Material = material
	if material == Enum.Material.Plastic and props.Transparency == nil then
		part.TopSurface = Enum.SurfaceType.Studs
		part.BottomSurface = Enum.SurfaceType.Inlet
	else
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	end
	part.Parent = props.Parent
	return part
end

-- Pinos também nas faces laterais (tijolo de LEGO visto de lado, como nas muralhas).
local function studSides(part: BasePart): BasePart
	part.FrontSurface = Enum.SurfaceType.Studs
	part.BackSurface = Enum.SurfaceType.Studs
	part.LeftSurface = Enum.SurfaceType.Studs
	part.RightSurface = Enum.SurfaceType.Studs
	return part
end

-- Paleta das muralhas (tijolo creme, acabamento amarelo, topo de arbusto, detalhe azul)
local BRICK = Color3.fromHex("#F2EBDC")
local BRICK_DARK = Color3.fromHex("#E2D6BE")
local BRICK_TRIM = Color3.fromHex("#FFD23F")
local BRICK_BLUE = Color3.fromHex("#2F6FE0")
local HEDGE = Color3.fromHex("#4CAF50")
local HEDGE_LIGHT = Color3.fromHex("#7CD957")

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function invisibleWall(parent: Instance, size: Vector3, position: Vector3)
	make({
		Name = "InvisibleWall",
		Size = size,
		CFrame = CFrame.new(position),
		Transparency = 1,
		CanQuery = false,
		Parent = parent,
	})
end

-- Cilindro vertical (o eixo do Cylinder é X; giramos para Y).
local function vCylinder(
	parent: Instance,
	name: string,
	diameter: number,
	height: number,
	bottomCenter: Vector3,
	color: Color3,
	material: Enum.Material?
): BasePart
	return make({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = CFrame.new(bottomCenter + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material,
		Parent = parent,
	})
end

local function surfaceLabel(
	part: BasePart,
	face: Enum.NormalId,
	text: string,
	textColor: Color3,
	name: string?
): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = name or "Sign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.MaxDistance = 1000
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = textColor
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	return label
end

local function pointLight(parent: Instance, color: Color3, range: number, brightness: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Parent = parent
end

---------------------------------------------------------------------
-- Decoração
---------------------------------------------------------------------

-- Tudo em estilo voxel (blocos), combinando com os animais e os ovos.

-- Bloco decorativo (sem colisão por padrão).
local function cube(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): BasePart
	return make({
		Name = name,
		Size = size,
		CFrame = CFrame.new(position),
		Color = color,
		Material = material,
		CanCollide = collide == true,
		CanQuery = false,
		Parent = parent,
	})
end

-- Copa de blocos: cubos sobrepostos em volta de um centro.
local function blockCanopy(parent: Instance, center: Vector3, size: number, colors: { Color3 }, rng: Random)
	cube(
		parent,
		"Canopy",
		Vector3.new(size, size * 0.7, size),
		center,
		colors[1],
		Enum.Material.SmoothPlastic
	)
	for _ = 1, 6 do
		local offset = Vector3.new(
			rng:NextInteger(-1, 1) * size * 0.4,
			rng:NextInteger(-1, 1) * size * 0.3,
			rng:NextInteger(-1, 1) * size * 0.4
		)
		local s = size * rng:NextNumber(0.45, 0.65)
		cube(
			parent,
			"Canopy",
			Vector3.new(s, s * 0.8, s),
			center + offset,
			colors[rng:NextInteger(1, #colors)],
			Enum.Material.SmoothPlastic
		)
	end
end

local CHERRY_COLORS = { Color3.fromHex("#FF8FC0"), Color3.fromHex("#FFB7D5"), Color3.fromHex("#FFD1E4") }

local function cherryTree(parent: Instance, base: Vector3, rng: Random, scale: number?)
	local s = scale or 1
	local height = rng:NextInteger(4, 6) * 2 * s
	cube(
		parent,
		"Trunk",
		Vector3.new(2 * s, height, 2 * s),
		base + Vector3.new(0, height / 2, 0),
		Color3.fromHex("#6D4C41"),
		Enum.Material.SmoothPlastic,
		true
	)
	cube(
		parent,
		"Branch",
		Vector3.new(4 * s, 1.4 * s, 1.4 * s),
		base + Vector3.new(1.5 * s, height * 0.8, 0),
		Color3.fromHex("#6D4C41")
	)
	blockCanopy(parent, base + Vector3.new(0, height + 2 * s, 0), 9 * s, CHERRY_COLORS, rng)
	-- pétalas caindo no chão
	for _ = 1, 4 do
		cube(
			parent,
			"Petal",
			Vector3.new(1, 0.2, 1) * s,
			base + Vector3.new(rng:NextNumber(-6, 6) * s, 0.1, rng:NextNumber(-6, 6) * s),
			CHERRY_COLORS[2]
		)
	end
end

local function palmTree(parent: Instance, base: Vector3, rng: Random)
	local segments = rng:NextInteger(6, 8)
	local lean = if rng:NextNumber() > 0.5 then 1 else -1
	local top = base
	for i = 0, segments - 1 do
		local position = base + Vector3.new(math.floor(i * i / 12) * lean, i * 2.2 + 1.1, 0)
		cube(
			parent,
			"PalmTrunk",
			Vector3.new(1.8, 2.2, 1.8),
			position,
			if i % 2 == 0 then Color3.fromHex("#A1887F") else Color3.fromHex("#8D6E63"),
			Enum.Material.SmoothPlastic,
			true
		)
		top = position + Vector3.new(0, 1.1, 0)
	end
	local leaf = Color3.fromHex("#43A047")
	cube(parent, "PalmCrown", Vector3.new(3, 1.6, 3), top + Vector3.new(0, 0.6, 0), leaf)
	for _, d in { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
		cube(
			parent,
			"PalmLeaf",
			Vector3.new(2.2, 1, 2.2) + d:Abs() * 4,
			top + d * 4,
			leaf:Lerp(Color3.fromHex("#7CB342"), rng:NextNumber())
		)
		cube(
			parent,
			"PalmLeafTip",
			Vector3.new(2, 1, 2),
			top + d * 7.5 + Vector3.new(0, -1, 0),
			Color3.fromHex("#7CB342")
		)
	end
	for i = 1, 2 do
		cube(
			parent,
			"Coconut",
			Vector3.one * 1.1,
			top + Vector3.new(i - 1.5, -1, 1),
			Color3.fromHex("#5D4037")
		)
	end
end

local BAMBOO_GREENS = { Color3.fromHex("#7CB342"), Color3.fromHex("#9CCC65"), Color3.fromHex("#689F38") }

local function bambooStalk(parent: Instance, base: Vector3, rng: Random, height: number)
	local segments = math.floor(height / 3)
	local color = BAMBOO_GREENS[rng:NextInteger(1, #BAMBOO_GREENS)]
	for i = 0, segments - 1 do
		cube(parent, "Bamboo", Vector3.new(1.4, 2.6, 1.4), base + Vector3.new(0, i * 3 + 1.3, 0), color)
		cube(
			parent,
			"BambooNode",
			Vector3.new(1.7, 0.4, 1.7),
			base + Vector3.new(0, i * 3 + 2.8, 0),
			color:Lerp(Color3.new(0, 0, 0), 0.25)
		)
	end
	local top = base + Vector3.new(0, segments * 3, 0)
	cube(
		parent,
		"BambooLeaf",
		Vector3.new(4, 0.6, 1.4),
		top + Vector3.new(2, 0.5, 0),
		Color3.fromHex("#8BC34A")
	)
	cube(
		parent,
		"BambooLeaf",
		Vector3.new(1.4, 0.6, 4),
		top + Vector3.new(0, -1.5, 2),
		Color3.fromHex("#8BC34A")
	)
end

local function lantern(parent: Instance, base: Vector3, color: Color3?)
	cube(
		parent,
		"Post",
		Vector3.new(0.8, 4, 0.8),
		base + Vector3.new(0, 2, 0),
		Color3.fromHex("#3E2723"),
		nil,
		true
	)
	cube(
		parent,
		"LampCap",
		Vector3.new(2.2, 0.5, 2.2),
		base + Vector3.new(0, 6.25, 0),
		Color3.fromHex("#3E2723")
	)
	local lamp = cube(
		parent,
		"Lamp",
		Vector3.new(1.6, 2, 1.6),
		base + Vector3.new(0, 5, 0),
		color or Color3.fromHex("#FF5252"),
		Enum.Material.Neon
	)
	pointLight(lamp, Color3.fromHex("#FFAB91"), 14, 1.5)
end

local function buoy(parent: Instance, position: Vector3, color: Color3)
	cube(parent, "Buoy", Vector3.new(2.4, 2, 2.4), position + Vector3.new(0, 0.2, 0), color)
	cube(
		parent,
		"BuoyBand",
		Vector3.new(2.6, 0.5, 2.6),
		position + Vector3.new(0, 0.6, 0),
		Color3.new(1, 1, 1)
	)
	cube(
		parent,
		"BuoyTop",
		Vector3.new(0.9, 1.6, 0.9),
		position + Vector3.new(0, 2, 0),
		Color3.new(1, 1, 1),
		Enum.Material.Neon
	)
end

-- Nuvem de blocos.
local function cloud(parent: Instance, center: Vector3, rng: Random)
	local white = Color3.fromHex("#FFFFFF")
	cube(parent, "Cloud", Vector3.new(24, 6, 14), center, white)
	for _ = 1, 4 do
		cube(
			parent,
			"Cloud",
			Vector3.new(rng:NextInteger(8, 14), rng:NextInteger(4, 7), rng:NextInteger(8, 12)),
			center + Vector3.new(rng:NextInteger(-12, 12), rng:NextInteger(0, 4), rng:NextInteger(-5, 5)),
			if rng:NextNumber() > 0.5 then white else Color3.fromHex("#F3F6FF")
		)
	end
end

---------------------------------------------------------------------
-- Ilhas temáticas no mar (uma de cada lado da faixa de cada área)
---------------------------------------------------------------------

-- Ilha em degraus: base de areia/pedra e topo colorido, em blocos.
-- Margens do canal: os construtores de ilha rodam em cima da margem, sem a base redonda da ilha.
local BANK_TOP = Zones.WaterLevel + 5 -- topo do patamar das margens (mesma altura das ilhas antigas)
local onBank = false

local function islandBase(
	parent: Instance,
	center: Vector3,
	radius: number,
	top: Color3,
	side: Color3,
	rng: Random
): number
	if onBank then
		return BANK_TOP -- nas margens do canal o chão é a própria margem (sem base de ilha)
	end
	local cell = 6
	local topY = Zones.WaterLevel + 3
	-- Ilhas maiores (cabe a vilinha) com praia em volta do platô
	local n = math.floor(radius * 1.5 / cell)
	for ix = -n, n do
		for iz = -n, n do
			local d = math.sqrt(ix * ix + iz * iz) / n + rng:NextNumber(-0.08, 0.08)
			if d <= 1 then
				local height = if d < 0.72 then 2 else 1
				local x, z = center.X + ix * cell, center.Z + iz * cell
				local y0 = -6
				local y1 = topY + (height - 1) * 2
				cube(
					parent,
					"IslandRock",
					Vector3.new(cell, y1 - y0 - 1, cell),
					Vector3.new(x, (y0 + y1 - 1) / 2, z),
					side
				)
				cube(
					parent,
					"IslandTop",
					Vector3.new(cell, 1, cell),
					Vector3.new(x, y1 - 0.5, z),
					if (ix + iz) % 2 == 0 then top else top:Lerp(Color3.new(1, 1, 1), 0.12)
				)
			end
		end
	end
	return topY + 2
end

---------------------------------------------------------------------
-- Vilinha de cada ilha: casas voxel no estilo da zona, lanternas, cerca, barris e um píer
---------------------------------------------------------------------

type VillageTheme = {
	wall: string,
	roof: string,
	trim: string,
	window: string,
	kind: string?, -- "house" (padrão) | "dome" | "mushroom" | "flat" | "stilts"
}

local VILLAGES: { [string]: VillageTheme } = {
	sakura = { wall = "#FFF3E0", roof = "#E53935", trim = "#6D4C41", window = "#FFE082" },
	bamboo = { wall = "#D7CCC8", roof = "#2E7D32", trim = "#5D4037", window = "#FFF59D" },
	volcano = { wall = "#4E342E", roof = "#212121", trim = "#BF360C", window = "#FF6D00" },
	neon = { wall = "#1F1B33", roof = "#311B92", trim = "#00E5FF", window = "#FF4FD8", kind = "flat" },
	coral = { wall = "#FFE0B2", roof = "#FF6F61", trim = "#FFFFFF", window = "#80DEEA" },
	ice = { wall = "#FFFFFF", roof = "#E1F5FE", trim = "#81D4FA", window = "#FFE082", kind = "dome" },
	desert = { wall = "#F5DEB3", roof = "#E0B26F", trim = "#1E88E5", window = "#FFCA28", kind = "flat" },
	swamp = { wall = "#5D4037", roof = "#827717", trim = "#3E2723", window = "#B2FF59", kind = "stilts" },
	mushroom = { wall = "#FFF3E0", roof = "#E53935", trim = "#FFFFFF", window = "#FFE082", kind = "mushroom" },
	candy = { wall = "#A1662F", roof = "#FF80AB", trim = "#FFFFFF", window = "#FFEB3B" },
	sky = { wall = "#FFFFFF", roof = "#FFC107", trim = "#64B5F6", window = "#FFF59D" },
	abyss = { wall = "#263238", roof = "#1A237E", trim = "#00E5FF", window = "#00E5FF", kind = "dome" },
	crystal = { wall = "#4A3B6B", roof = "#EA80FC", trim = "#B388FF", window = "#EA80FC" },
	cosmic = { wall = "#ECEFF1", roof = "#7C4DFF", trim = "#FFD54F", window = "#00E5FF", kind = "dome" },
}

local function house(parent: Instance, base: Vector3, theme: VillageTheme, facing: Vector3, rng: Random)
	local wall, roof, trim =
		Color3.fromHex(theme.wall), Color3.fromHex(theme.roof), Color3.fromHex(theme.trim)
	local glow = Color3.fromHex(theme.window)
	local kind = theme.kind or "house"
	local w, d, h = 8 + rng:NextInteger(0, 2), 7, 6 + rng:NextInteger(0, 2)
	local front = base + facing * (d / 2 + 0.1)
	if kind == "stilts" then
		for _, o in
			{ Vector3.new(-3, 0, -3), Vector3.new(3, 0, -3), Vector3.new(-3, 0, 3), Vector3.new(3, 0, 3) }
		do
			cube(parent, "Stilt", Vector3.new(1, 4, 1), base + o + Vector3.new(0, 2, 0), trim)
		end
		base += Vector3.new(0, 4, 0)
		front += Vector3.new(0, 4, 0)
	end
	if kind == "dome" then
		for i = 0, 3 do
			local s = 10 - i * 2.2
			cube(
				parent,
				"Dome",
				Vector3.new(s, 2, s),
				base + Vector3.new(0, 1 + i * 2, 0),
				if i % 2 == 0 then wall else roof
			)
		end
		cube(parent, "Door", Vector3.new(2.6, 3.4, 0.4), base + facing * 5 + Vector3.new(0, 1.7, 0), trim)
		local lamp = cube(
			parent,
			"Window",
			Vector3.new(1.2, 1.2, 1.2),
			base + Vector3.new(0, 8.6, 0),
			glow,
			Enum.Material.Neon
		)
		pointLight(lamp, glow, 16, 1.2)
		return
	end
	if kind == "mushroom" then
		cube(parent, "Stem", Vector3.new(6, h, 6), base + Vector3.new(0, h / 2, 0), wall)
		cube(parent, "Cap", Vector3.new(12, 3, 12), base + Vector3.new(0, h + 1.5, 0), roof)
		cube(parent, "Cap", Vector3.new(8, 2, 8), base + Vector3.new(0, h + 4, 0), roof)
		for _, o in { Vector3.new(3, 0, 3), Vector3.new(-4, 0, 1), Vector3.new(1, 0, -4) } do
			cube(parent, "CapDot", Vector3.new(1.4, 0.4, 1.4), base + o + Vector3.new(0, h + 3.1, 0), trim)
		end
		cube(
			parent,
			"Door",
			Vector3.new(2.4, 3.2, 0.4),
			base + facing * 3.1 + Vector3.new(0, 1.6, 0),
			Color3.fromHex("#8D6E63")
		)
		cube(
			parent,
			"Window",
			Vector3.new(1.4, 1.4, 0.3),
			base + facing * 3.1 + Vector3.new(0, 4.5, 0),
			glow,
			Enum.Material.Neon
		)
		return
	end
	-- casa comum: paredes, faixa, porta, janelas acesas, telhado em degraus e chaminé
	local alongX = math.abs(facing.Z) > 0.5
	local size = if alongX then Vector3.new(w, h, d) else Vector3.new(d, h, w)
	cube(parent, "Wall", size, base + Vector3.new(0, h / 2, 0), wall, nil, true)
	cube(parent, "WallBase", size + Vector3.new(0.4, -h + 1, 0.4), base + Vector3.new(0, 0.5, 0), trim)
	local side = if alongX then Vector3.new(1, 0, 0) else Vector3.new(0, 0, 1)
	cube(
		parent,
		"Door",
		(if alongX then Vector3.new(2.2, 3.6, 0.4) else Vector3.new(0.4, 3.6, 2.2)),
		front + Vector3.new(0, 1.8, 0),
		trim
	)
	for _, sgn in { -1, 1 } do
		local win = cube(
			parent,
			"Window",
			(if alongX then Vector3.new(1.6, 1.6, 0.3) else Vector3.new(0.3, 1.6, 1.6)),
			front + side * sgn * (w / 2 - 1.8) + Vector3.new(0, h * 0.6, 0),
			glow,
			Enum.Material.Neon
		)
		if sgn == 1 then
			pointLight(win, glow, 12, 0.8)
		end
	end
	if kind == "flat" then
		cube(parent, "Roof", size + Vector3.new(0.8, -h + 1, 0.8), base + Vector3.new(0, h + 0.5, 0), roof)
		cube(
			parent,
			"RoofTrim",
			size + Vector3.new(1, -h + 0.4, 1),
			base + Vector3.new(0, h + 1.2, 0),
			trim,
			if theme.kind == "flat" and theme.trim == "#00E5FF" then Enum.Material.Neon else nil
		)
		return
	end
	for i = 0, 2 do
		local shrink = i * 2.2
		local roofSize = if alongX
			then Vector3.new(w + 1.4, 1.2, d + 1.4 - shrink)
			else Vector3.new(d + 1.4 - shrink, 1.2, w + 1.4)
		cube(
			parent,
			"Roof",
			roofSize,
			base + Vector3.new(0, h + 0.6 + i * 1.2, 0),
			if i % 2 == 0 then roof else roof:Lerp(Color3.new(0, 0, 0), 0.15)
		)
	end
	cube(
		parent,
		"Chimney",
		Vector3.new(1.4, 3, 1.4),
		base + side * (w / 2 - 2) + Vector3.new(0, h + 3, 0),
		trim
	)
end

local function village(parent: Instance, center: Vector3, zoneId: string, rng: Random)
	local theme = VILLAGES[zoneId]
	if not theme then
		return
	end
	local topY = Zones.WaterLevel + 5
	-- casas viradas para o meio do mar (onde os jogadores pescam)
	local toSea = if center.X > 0 then Vector3.new(-1, 0, 0) else Vector3.new(1, 0, 0)
	local along = Vector3.new(0, 0, 1)
	for i = -1, 1 do
		local base = Vector3.new(center.X, topY, center.Z)
			+ toSea * 16
			+ along * (i * 14)
			- toSea * (if i == 0 then 4 else 0)
		house(parent, base, theme, toSea, rng)
	end
	-- lanternas, cerca e barris na frente das casas
	local trim = Color3.fromHex(theme.trim)
	local glow = Color3.fromHex(theme.window)
	for i = -2, 2 do
		local p = Vector3.new(center.X, topY, center.Z) + toSea * 25 + along * (i * 9)
		cube(parent, "LampPost", Vector3.new(0.8, 5, 0.8), p + Vector3.new(0, 2.5, 0), trim)
		local lamp = cube(
			parent,
			"Lamp",
			Vector3.new(1.4, 1.4, 1.4),
			p + Vector3.new(0, 5.6, 0),
			glow,
			Enum.Material.Neon
		)
		if i % 2 == 0 then
			pointLight(lamp, glow, 14, 1)
		end
		cube(parent, "Fence", Vector3.new(0.6, 1.6, 0.6), p + along * 4.5 + Vector3.new(0, 0.8, 0), trim)
	end
	cube(
		parent,
		"FenceRail",
		Vector3.new(0.4, 0.4, 44),
		Vector3.new(center.X, topY + 1.2, center.Z) + toSea * 25,
		trim
	)
	for _ = 1, 3 do
		local p = Vector3.new(center.X, topY, center.Z) + toSea * 21 + along * rng:NextInteger(-16, 16)
		cube(parent, "Barrel", Vector3.new(1.6, 2, 1.6), p + Vector3.new(0, 1, 0), Color3.fromHex("#8D6E63"))
	end
	-- píer saindo da ilha em direção ao mar aberto
	for k = 0, 6 do
		local p = Vector3.new(center.X, Zones.WaterLevel + 1.6, center.Z) + toSea * (40 + k * 3)
		cube(
			parent,
			"Pier",
			Vector3.new(3, 0.6, 5),
			p,
			if k % 2 == 0 then Color3.fromHex("#A0754F") else Color3.fromHex("#8D6E63")
		)
		if k % 2 == 0 then
			for _, sgn in { -1, 1 } do
				cube(
					parent,
					"PierPost",
					Vector3.new(0.8, 5, 0.8),
					p + along * sgn * 2.2 + Vector3.new(0, -1.5, 0),
					Color3.fromHex("#5D4037")
				)
			end
		end
	end
	local boat = Vector3.new(center.X, Zones.WaterLevel + 0.6, center.Z) + toSea * 52 + along * 6
	cube(parent, "Boat", Vector3.new(4, 1.4, 8), boat, Color3.fromHex(theme.roof))
	cube(
		parent,
		"BoatSeat",
		Vector3.new(3.4, 0.4, 1),
		boat + Vector3.new(0, 0.6, 0),
		Color3.fromHex("#FFFFFF")
	)
end

local function sakuraIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 30, Color3.fromHex("#8BD46E"), Color3.fromHex("#E9D3A0"), rng)
	for _ = 1, 3 do
		cherryTree(
			parent,
			Vector3.new(center.X + rng:NextInteger(-14, 14), topY, center.Z + rng:NextInteger(-14, 14)),
			rng,
			1.3
		)
	end
	-- portal torii vermelho de blocos
	local red = Color3.fromHex("#E53935")
	for _, sx in { -5, 5 } do
		cube(
			parent,
			"Torii",
			Vector3.new(1.6, 12, 1.6),
			Vector3.new(center.X + sx, topY + 6, center.Z - 18),
			red
		)
	end
	cube(parent, "Torii", Vector3.new(16, 1.6, 2), Vector3.new(center.X, topY + 12.4, center.Z - 18), red)
	cube(parent, "Torii", Vector3.new(13, 1, 1.4), Vector3.new(center.X, topY + 9.5, center.Z - 18), red)
	cube(
		parent,
		"Torii",
		Vector3.new(17, 0.8, 2.4),
		Vector3.new(center.X, topY + 13.5, center.Z - 18),
		Color3.fromHex("#212121")
	)
end

local function bambooIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 32, Color3.fromHex("#6FBF4A"), Color3.fromHex("#8D6E63"), rng)
	for _ = 1, 16 do
		bambooStalk(
			parent,
			Vector3.new(center.X + rng:NextInteger(-20, 20), topY, center.Z + rng:NextInteger(-20, 20)),
			rng,
			rng:NextInteger(12, 26)
		)
	end
end

local function volcanoIsland(parent: Instance, center: Vector3, rng: Random)
	islandBase(parent, center, 36, Color3.fromHex("#3E2723"), Color3.fromHex("#212121"), rng)
	local rock = Color3.fromHex("#2B2B2B")
	local y = Zones.WaterLevel + 5
	for i = 0, 6 do
		local w = 56 - i * 7
		cube(
			parent,
			"VolcanoStep",
			Vector3.new(w, 5, w),
			Vector3.new(center.X, y + i * 5 + 2.5, center.Z),
			if i % 2 == 0 then rock else Color3.fromHex("#3A3A3A")
		)
	end
	local craterY = y + 7 * 5
	local lava = cube(
		parent,
		"Lava",
		Vector3.new(10, 1, 10),
		Vector3.new(center.X, craterY + 0.5, center.Z),
		Color3.fromHex("#FF5722"),
		Enum.Material.Neon
	)
	pointLight(lava, Color3.fromHex("#FF6D00"), 40, 3)
	-- rios de lava descendo
	for _, d in { Vector3.new(1, 0, 0), Vector3.new(0, 0, -1) } do
		for i = 1, 6 do
			cube(
				parent,
				"LavaFlow",
				Vector3.new(3, 1.2, 3),
				Vector3.new(center.X, craterY - i * 5 + 1, center.Z) + d * (5 + i * 3.5),
				Color3.fromHex("#FF6D00"),
				Enum.Material.Neon
			)
		end
	end
	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromHex("#424242"), Color3.fromHex("#9E9E9E"))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 22) })
	smoke.Transparency = NumberSequence.new(0.3, 1)
	smoke.Lifetime = NumberRange.new(5, 8)
	smoke.Rate = 4
	smoke.Speed = NumberRange.new(8, 12)
	smoke.SpreadAngle = Vector2.new(12, 12)
	smoke.Parent = lava
	for _ = 1, 4 do
		cube(
			parent,
			"Ember",
			Vector3.one * 1.4,
			Vector3.new(
				center.X + rng:NextInteger(-24, 24),
				Zones.WaterLevel + 6,
				center.Z + rng:NextInteger(-24, 24)
			),
			Color3.fromHex("#FFAB00"),
			Enum.Material.Neon
		)
	end
end

local function neonIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 34, Color3.fromHex("#2A1B4A"), Color3.fromHex("#14102A"), rng)
	local neon = { Color3.fromHex("#00E5FF"), Color3.fromHex("#FF4FD8"), Color3.fromHex("#B388FF") }
	for _ = 1, 6 do
		local height = rng:NextInteger(14, 34)
		local x, z = center.X + rng:NextInteger(-18, 18), center.Z + rng:NextInteger(-18, 18)
		cube(
			parent,
			"Tower",
			Vector3.new(7, height, 7),
			Vector3.new(x, topY + height / 2, z),
			Color3.fromHex("#1F1B33")
		)
		for k = 1, math.floor(height / 6) do
			cube(
				parent,
				"TowerLight",
				Vector3.new(7.4, 0.8, 7.4),
				Vector3.new(x, topY + k * 6, z),
				neon[(k % #neon) + 1],
				Enum.Material.Neon
			)
		end
	end
	for _ = 1, 8 do
		local h = rng:NextInteger(4, 9)
		cube(
			parent,
			"Crystal",
			Vector3.new(2, h, 2),
			Vector3.new(
				center.X + rng:NextInteger(-26, 26),
				topY + h / 2,
				center.Z + rng:NextInteger(-26, 26)
			),
			neon[rng:NextInteger(1, #neon)],
			Enum.Material.Neon
		)
	end
end

local function pick(rng: Random, list: { Color3 }): Color3
	return list[rng:NextInteger(1, #list)]
end

local function around(rng: Random, center: Vector3, r: number): (number, number)
	return center.X + rng:NextInteger(-r, r), center.Z + rng:NextInteger(-r, r)
end

local function coralIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 30, Color3.fromHex("#FFE0B2"), Color3.fromHex("#E8C590"), rng)
	local corals = {
		Color3.fromHex("#FF6F61"),
		Color3.fromHex("#FF8A80"),
		Color3.fromHex("#BA68C8"),
		Color3.fromHex("#FFB74D"),
	}
	for _ = 1, 14 do
		local x, z = around(rng, center, 22)
		local color = pick(rng, corals)
		local h = rng:NextInteger(3, 8)
		cube(parent, "Coral", Vector3.new(1.6, h, 1.6), Vector3.new(x, topY + h / 2, z), color)
		cube(parent, "Coral", Vector3.new(3.2, 1.4, 1.2), Vector3.new(x + 1, topY + h * 0.7, z), color)
		cube(parent, "Coral", Vector3.new(1.2, 1.4, 3.2), Vector3.new(x, topY + h * 0.5, z - 1), color)
	end
	for _ = 1, 3 do
		local x, z = around(rng, center, 18)
		cube(
			parent,
			"Shell",
			Vector3.new(3, 1.6, 2.4),
			Vector3.new(x, topY + 0.8, z),
			Color3.fromHex("#FFF3E0")
		)
		cube(
			parent,
			"Pearl",
			Vector3.one * 1.2,
			Vector3.new(x, topY + 1.8, z),
			Color3.fromHex("#FFFFFF"),
			Enum.Material.Neon
		)
	end
end

local function iceIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 34, Color3.fromHex("#FFFFFF"), Color3.fromHex("#B3E5FC"), rng)
	for i = 0, 5 do
		local w = 30 - i * 5
		cube(
			parent,
			"Iceberg",
			Vector3.new(w, 4, w * 0.8),
			Vector3.new(center.X + 4, topY + i * 4 + 2, center.Z),
			if i % 2 == 0 then Color3.fromHex("#E1F5FE") else Color3.fromHex("#B3E5FC")
		)
	end
	for _ = 1, 6 do
		local x, z = around(rng, center, 26)
		local h = rng:NextInteger(5, 12)
		cube(
			parent,
			"IceSpike",
			Vector3.new(2, h, 2),
			Vector3.new(x, topY + h / 2, z),
			Color3.fromHex("#80DEEA"),
			Enum.Material.Glass
		)
	end
	for _ = 1, 4 do
		local x, z = around(rng, center, 24)
		cube(parent, "Snowman", Vector3.new(4, 4, 4), Vector3.new(x, topY + 2, z), Color3.fromHex("#FFFFFF"))
		cube(
			parent,
			"Snowman",
			Vector3.new(3, 3, 3),
			Vector3.new(x, topY + 5.5, z),
			Color3.fromHex("#FFFFFF")
		)
		cube(
			parent,
			"Carrot",
			Vector3.new(0.5, 0.5, 1.4),
			Vector3.new(x, topY + 5.5, z - 2),
			Color3.fromHex("#FF9800")
		)
	end
end

local function desertIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 36, Color3.fromHex("#FFD27F"), Color3.fromHex("#E0A84E"), rng)
	for i = 0, 7 do
		local w = 26 - i * 3.2
		cube(
			parent,
			"Pyramid",
			Vector3.new(w, 3, w),
			Vector3.new(center.X - 6, topY + i * 3 + 1.5, center.Z - 4),
			if i % 2 == 0 then Color3.fromHex("#E8B96A") else Color3.fromHex("#D9A55A")
		)
	end
	cube(
		parent,
		"PyramidTop",
		Vector3.new(2, 2, 2),
		Vector3.new(center.X - 6, topY + 25, center.Z - 4),
		Color3.fromHex("#FFD54F"),
		Enum.Material.Neon
	)
	cube(
		parent,
		"Oasis",
		Vector3.new(12, 0.6, 10),
		Vector3.new(center.X + 14, topY + 0.3, center.Z + 12),
		Color3.fromHex("#4FC3F7"),
		Enum.Material.Glass
	)
	for _, d in { Vector3.new(-6, 0, -5), Vector3.new(6, 0, 5) } do
		palmTree(parent, Vector3.new(center.X + 14, topY, center.Z + 12) + d, rng)
	end
	for _ = 1, 4 do
		local x, z = around(rng, center, 26)
		local h = rng:NextInteger(4, 8)
		cube(
			parent,
			"Cactus",
			Vector3.new(1.6, h, 1.6),
			Vector3.new(x, topY + h / 2, z),
			Color3.fromHex("#43A047")
		)
		cube(
			parent,
			"CactusArm",
			Vector3.new(3, 1.2, 1.2),
			Vector3.new(x + 1.4, topY + h * 0.6, z),
			Color3.fromHex("#43A047")
		)
	end
end

local function swampIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 32, Color3.fromHex("#4E6B3A"), Color3.fromHex("#3E2723"), rng)
	for _ = 1, 6 do
		local x, z = around(rng, center, 22)
		local h = rng:NextInteger(10, 18)
		cube(
			parent,
			"DeadTree",
			Vector3.new(2, h, 2),
			Vector3.new(x, topY + h / 2, z),
			Color3.fromHex("#4E342E")
		)
		cube(
			parent,
			"DeadBranch",
			Vector3.new(6, 1, 1),
			Vector3.new(x + 2, topY + h * 0.7, z),
			Color3.fromHex("#4E342E")
		)
		cube(
			parent,
			"Moss",
			Vector3.new(1, 3, 1),
			Vector3.new(x + 4, topY + h * 0.7 - 2, z),
			Color3.fromHex("#827717")
		)
	end
	for _ = 1, 10 do
		local x, z = around(rng, center, 26)
		local glow = cube(
			parent,
			"Wisp",
			Vector3.one * 1,
			Vector3.new(x, topY + rng:NextInteger(3, 9), z),
			Color3.fromHex("#B2FF59"),
			Enum.Material.Neon
		)
		if rng:NextNumber() < 0.3 then
			pointLight(glow, Color3.fromHex("#B2FF59"), 10, 1)
		end
	end
	cube(
		parent,
		"Bog",
		Vector3.new(14, 0.6, 10),
		Vector3.new(center.X, topY + 0.3, center.Z + 10),
		Color3.fromHex("#33691E"),
		Enum.Material.Glass
	)
end

local function mushroomIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 32, Color3.fromHex("#7CB342"), Color3.fromHex("#6D4C41"), rng)
	local caps = { Color3.fromHex("#E53935"), Color3.fromHex("#8E24AA"), Color3.fromHex("#FB8C00") }
	for i = 1, 7 do
		local x, z = around(rng, center, 22)
		local h = if i <= 2 then rng:NextInteger(16, 24) else rng:NextInteger(5, 11)
		local w = if i <= 2 then 16 else 7
		local cap = pick(rng, caps)
		cube(
			parent,
			"Stem",
			Vector3.new(w * 0.3, h, w * 0.3),
			Vector3.new(x, topY + h / 2, z),
			Color3.fromHex("#FFF3E0")
		)
		cube(parent, "Cap", Vector3.new(w, w * 0.3, w), Vector3.new(x, topY + h + w * 0.15, z), cap)
		cube(
			parent,
			"CapTop",
			Vector3.new(w * 0.6, w * 0.2, w * 0.6),
			Vector3.new(x, topY + h + w * 0.35, z),
			cap
		)
		for _ = 1, 3 do
			cube(
				parent,
				"Dot",
				Vector3.one * (w * 0.12),
				Vector3.new(
					x + rng:NextNumber(-w, w) * 0.3,
					topY + h + w * 0.32,
					z + rng:NextNumber(-w, w) * 0.3
				),
				Color3.new(1, 1, 1)
			)
		end
	end
end

local function candyIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 32, Color3.fromHex("#F8BBD0"), Color3.fromHex("#FFFFFF"), rng)
	local sweets = {
		Color3.fromHex("#FF4081"),
		Color3.fromHex("#40C4FF"),
		Color3.fromHex("#FFEB3B"),
		Color3.fromHex("#69F0AE"),
	}
	for _ = 1, 6 do
		local x, z = around(rng, center, 22)
		local h = rng:NextInteger(8, 14)
		cube(
			parent,
			"LollipopStick",
			Vector3.new(0.8, h, 0.8),
			Vector3.new(x, topY + h / 2, z),
			Color3.new(1, 1, 1)
		)
		cube(parent, "Lollipop", Vector3.new(6, 6, 1.2), Vector3.new(x, topY + h + 2, z), pick(rng, sweets))
		cube(
			parent,
			"LollipopSwirl",
			Vector3.new(3, 3, 1.4),
			Vector3.new(x, topY + h + 2, z),
			Color3.new(1, 1, 1)
		)
	end
	for _ = 1, 4 do
		local x, z = around(rng, center, 24)
		for k = 0, 5 do
			cube(
				parent,
				"CandyCane",
				Vector3.new(1.4, 2, 1.4),
				Vector3.new(x, topY + k * 2 + 1, z),
				if k % 2 == 0 then Color3.fromHex("#E53935") else Color3.new(1, 1, 1)
			)
		end
	end
	for _ = 1, 6 do
		local x, z = around(rng, center, 26)
		cube(parent, "Gumdrop", Vector3.new(3, 2.4, 3), Vector3.new(x, topY + 1.2, z), pick(rng, sweets))
	end
end

local function skyIsland(parent: Instance, center: Vector3, rng: Random)
	-- Ilhas flutuantes de grama sobre nuvens, com um arco-íris de blocos
	for i = 1, 3 do
		local c = center + Vector3.new(rng:NextInteger(-24, 24), 14 + i * 9, rng:NextInteger(-24, 24))
		cube(parent, "SkyIsland", Vector3.new(16, 3, 14), c, Color3.fromHex("#8BD46E"))
		cube(
			parent,
			"SkyIslandRock",
			Vector3.new(12, 4, 10),
			c + Vector3.new(0, -3.5, 0),
			Color3.fromHex("#A1887F")
		)
		cube(
			parent,
			"SkyIslandRock",
			Vector3.new(6, 4, 5),
			c + Vector3.new(0, -7, 0),
			Color3.fromHex("#8D6E63")
		)
		cloud(parent, c + Vector3.new(0, -12, 0), rng)
		cherryTree(parent, c + Vector3.new(3, 1.5, 0), rng, 0.8)
	end
	local rainbow = { "#E53935", "#FB8C00", "#FDD835", "#43A047", "#1E88E5", "#8E24AA" }
	for band, hex in rainbow do
		local r = 34 - band * 2
		for step = 0, 12 do
			local a = step / 12 * math.pi
			cube(
				parent,
				"Rainbow",
				Vector3.new(4, 2, 2),
				center + Vector3.new(math.cos(a) * r, math.sin(a) * r, -30),
				Color3.fromHex(hex)
			)
		end
	end
end

local function abyssIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 30, Color3.fromHex("#1A237E"), Color3.fromHex("#0D1135"), rng)
	for _ = 1, 8 do
		local x, z = around(rng, center, 22)
		local h = rng:NextInteger(6, 20)
		cube(
			parent,
			"AbyssRock",
			Vector3.new(4, h, 4),
			Vector3.new(x, topY + h / 2, z),
			Color3.fromHex("#151B3B")
		)
		local tip = cube(
			parent,
			"Glow",
			Vector3.new(1.4, 1.4, 1.4),
			Vector3.new(x, topY + h + 0.7, z),
			pick(rng, { Color3.fromHex("#00E5FF"), Color3.fromHex("#E040FB") }),
			Enum.Material.Neon
		)
		if rng:NextNumber() < 0.4 then
			pointLight(tip, tip.Color, 14, 1.5)
		end
	end
	-- Tentáculo gigante saindo da água
	for i = 0, 8 do
		cube(
			parent,
			"Tentacle",
			Vector3.new(4 - i * 0.3, 4, 4 - i * 0.3),
			center + Vector3.new(22 + math.sin(i * 0.5) * 4, i * 3.5, -20),
			if i % 2 == 0 then Color3.fromHex("#4527A0") else Color3.fromHex("#5E35B1")
		)
	end
end

local function crystalIsland(parent: Instance, center: Vector3, rng: Random)
	local topY = islandBase(parent, center, 32, Color3.fromHex("#4A3B6B"), Color3.fromHex("#2E2346"), rng)
	local gems = {
		Color3.fromHex("#EA80FC"),
		Color3.fromHex("#80DEEA"),
		Color3.fromHex("#B388FF"),
		Color3.fromHex("#FF80AB"),
	}
	for i = 1, 12 do
		local x, z = around(rng, center, 24)
		local h = if i <= 3 then rng:NextInteger(16, 28) else rng:NextInteger(5, 12)
		local w = if i <= 3 then 4 else 2
		local color = pick(rng, gems)
		cube(
			parent,
			"Crystal",
			Vector3.new(w, h, w),
			Vector3.new(x, topY + h / 2, z),
			color,
			Enum.Material.Glass
		)
		cube(
			parent,
			"CrystalTip",
			Vector3.new(w * 0.6, w, w * 0.6),
			Vector3.new(x, topY + h + w / 2, z),
			color,
			Enum.Material.Neon
		)
	end
end

local function cosmicIsland(parent: Instance, center: Vector3, rng: Random)
	-- Base de rocha lunar (onde fica a vilinha de cúpulas) + planetas de blocos flutuando e estrelas
	islandBase(parent, center, 30, Color3.fromHex("#B0BEC5"), Color3.fromHex("#455A64"), rng)
	local planets = { { 18, "#7C4DFF" }, { 10, "#FF6D00" }, { 7, "#00BFA5" } }
	for i, planet in planets do
		local size, hex = planet[1], planet[2]
		local c = center + Vector3.new((i - 2) * 30, 20 + i * 6, rng:NextInteger(-10, 10))
		cube(parent, "Planet", Vector3.new(size, size, size), c, Color3.fromHex(hex))
		cube(parent, "Planet", Vector3.new(size * 1.2, size * 0.6, size * 0.6), c, Color3.fromHex(hex))
		cube(parent, "Planet", Vector3.new(size * 0.6, size * 0.6, size * 1.2), c, Color3.fromHex(hex))
		if i == 1 then
			cube(
				parent,
				"Ring",
				Vector3.new(size * 2, 0.6, size * 2),
				c,
				Color3.fromHex("#FFD54F"),
				Enum.Material.Neon
			)
			cube(parent, "RingHole", Vector3.new(size * 1.5, 0.7, size * 1.5), c, Color3.fromHex(hex))
		end
	end
	for _ = 1, 30 do
		local x, z = around(rng, center, 50)
		cube(
			parent,
			"Star",
			Vector3.one * 1.2,
			Vector3.new(x, rng:NextInteger(10, 70), z),
			Color3.new(1, 1, 1),
			Enum.Material.Neon
		)
	end
end

---------------------------------------------------------------------
-- Enfeites espalhados pelo mar de cada zona (deixam cada faixa com a cara da zona)
---------------------------------------------------------------------

local W = Zones.WaterLevel

local function hexes(list: { string }): { Color3 }
	local out = {}
	for _, h in list do
		table.insert(out, Color3.fromHex(h))
	end
	return out
end

local SEA_PROPS: { [string]: { (Instance, Vector3, Random) -> () } } = {
	sakura = {
		function(p, at, rng) -- vitória-régia com flor
			cube(p, "LilyPad", Vector3.new(4, 0.3, 4), at + Vector3.new(0, W, 0), Color3.fromHex("#66BB6A"))
			cube(
				p,
				"Lotus",
				Vector3.new(1.4, 1, 1.4),
				at + Vector3.new(0.5, W + 0.6, 0.5),
				pick(rng, hexes({ "#FF8FC0", "#FFFFFF" }))
			)
		end,
		function(p, at) -- lanterna de papel boiando
			cube(
				p,
				"FloatLantern",
				Vector3.new(1.6, 0.4, 1.6),
				at + Vector3.new(0, W + 0.2, 0),
				Color3.fromHex("#8D6E63")
			)
			local l = cube(
				p,
				"FloatLantern",
				Vector3.new(1.4, 1.8, 1.4),
				at + Vector3.new(0, W + 1.3, 0),
				Color3.fromHex("#FF7043"),
				Enum.Material.Neon
			)
			pointLight(l, Color3.fromHex("#FFAB91"), 10, 0.8)
		end,
		function(p, at, rng) -- pedra com cerejeirinha
			cube(p, "Rock", Vector3.new(6, 3, 5), at + Vector3.new(0, W + 0.5, 0), Color3.fromHex("#9E9E9E"))
			cherryTree(p, at + Vector3.new(0, W + 2, 0), rng, 0.5)
		end,
	},
	bamboo = {
		function(p, at) -- jangada de bambu
			for i = -2, 2 do
				cube(
					p,
					"Raft",
					Vector3.new(1.2, 0.8, 7),
					at + Vector3.new(i * 1.3, W + 0.2, 0),
					Color3.fromHex("#9CCC65")
				)
			end
			cube(
				p,
				"RaftTie",
				Vector3.new(7, 0.3, 0.6),
				at + Vector3.new(0, W + 0.7, 2),
				Color3.fromHex("#5D4037")
			)
		end,
		function(p, at, rng) -- touceira de bambu saindo da água
			for _ = 1, 3 do
				bambooStalk(
					p,
					at + Vector3.new(rng:NextInteger(-3, 3), W - 1, rng:NextInteger(-3, 3)),
					rng,
					rng:NextInteger(8, 16)
				)
			end
		end,
		function(p, at) -- flor de lótus grande
			cube(p, "LilyPad", Vector3.new(5, 0.3, 5), at + Vector3.new(0, W, 0), Color3.fromHex("#43A047"))
			for _, d in
				{ Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
			do
				cube(
					p,
					"Lotus",
					Vector3.new(1.2, 1.4, 1.2),
					at + d + Vector3.new(0, W + 0.9, 0),
					Color3.fromHex("#F8BBD0")
				)
			end
		end,
	},
	volcano = {
		function(p, at, rng) -- rocha de lava com rachaduras
			local s = rng:NextInteger(4, 8)
			cube(
				p,
				"LavaRock",
				Vector3.new(s, s * 0.6, s),
				at + Vector3.new(0, W + s * 0.2, 0),
				Color3.fromHex("#212121")
			)
			cube(
				p,
				"LavaCrack",
				Vector3.new(s * 0.6, 0.3, 0.6),
				at + Vector3.new(0, W + s * 0.5 + 0.1, 0),
				Color3.fromHex("#FF6D00"),
				Enum.Material.Neon
			)
		end,
		function(p, at) -- fumarola com fumaça
			cube(p, "Vent", Vector3.new(3, 2, 3), at + Vector3.new(0, W + 0.6, 0), Color3.fromHex("#3E2723"))
			local hole = cube(
				p,
				"VentGlow",
				Vector3.new(1.4, 0.3, 1.4),
				at + Vector3.new(0, W + 1.7, 0),
				Color3.fromHex("#FF3D00"),
				Enum.Material.Neon
			)
			local smoke = Instance.new("ParticleEmitter")
			smoke.Color = ColorSequence.new(Color3.fromHex("#616161"))
			smoke.Size = NumberSequence.new(1, 5)
			smoke.Transparency = NumberSequence.new(0.4, 1)
			smoke.Lifetime = NumberRange.new(2, 3)
			smoke.Rate = 2
			smoke.Speed = NumberRange.new(3, 5)
			smoke.Parent = hole
		end,
		function(p, at, rng) -- espinho de obsidiana
			local h = rng:NextInteger(5, 10)
			cube(
				p,
				"Obsidian",
				Vector3.new(2, h, 2),
				at + Vector3.new(0, W + h / 2 - 1, 0),
				Color3.fromHex("#311B92")
			)
			cube(
				p,
				"Obsidian",
				Vector3.new(1.2, 2, 1.2),
				at + Vector3.new(0, W + h, 0),
				Color3.fromHex("#4527A0")
			)
		end,
	},
	neon = {
		function(p, at, rng) -- cubo holográfico flutuando
			cube(
				p,
				"HoloCube",
				Vector3.one * 2.4,
				at + Vector3.new(0, W + rng:NextInteger(3, 7), 0),
				pick(rng, hexes({ "#00E5FF", "#FF4FD8", "#B388FF" })),
				Enum.Material.Neon
			).Transparency =
				0.3
		end,
		function(p, at, rng) -- pilar cyber com anéis de luz
			local h = rng:NextInteger(6, 12)
			cube(
				p,
				"CyberPillar",
				Vector3.new(2, h, 2),
				at + Vector3.new(0, W + h / 2 - 1, 0),
				Color3.fromHex("#1F1B33")
			)
			for k = 1, math.floor(h / 3) do
				cube(
					p,
					"CyberRing",
					Vector3.new(2.4, 0.3, 2.4),
					at + Vector3.new(0, W + k * 3 - 1, 0),
					pick(rng, hexes({ "#00E5FF", "#FF4FD8" })),
					Enum.Material.Neon
				)
			end
		end,
		function(p, at) -- boia neon
			cube(
				p,
				"NeonBuoy",
				Vector3.new(2, 1.2, 2),
				at + Vector3.new(0, W + 0.3, 0),
				Color3.fromHex("#263238")
			)
			cube(
				p,
				"NeonBuoyLight",
				Vector3.new(0.8, 2, 0.8),
				at + Vector3.new(0, W + 1.9, 0),
				Color3.fromHex("#18FFFF"),
				Enum.Material.Neon
			)
		end,
	},
	coral = {
		function(p, at, rng) -- coral saindo da água
			local color = pick(rng, hexes({ "#FF6F61", "#BA68C8", "#FFB74D", "#4DD0E1" }))
			for _ = 1, 3 do
				local h = rng:NextInteger(2, 6)
				local o = Vector3.new(rng:NextInteger(-2, 2), 0, rng:NextInteger(-2, 2))
				cube(p, "Coral", Vector3.new(1.2, h, 1.2), at + o + Vector3.new(0, W + h / 2 - 1, 0), color)
				cube(p, "Coral", Vector3.new(2.4, 1, 1), at + o + Vector3.new(0.6, W + h - 1.5, 0), color)
			end
		end,
		function(p, at) -- banco de areia com estrela-do-mar e baú
			cube(p, "Sandbar", Vector3.new(8, 1, 6), at + Vector3.new(0, W, 0), Color3.fromHex("#FFE0B2"))
			cube(
				p,
				"Starfish",
				Vector3.new(1.6, 0.3, 1.6),
				at + Vector3.new(-2, W + 0.6, 1),
				Color3.fromHex("#FF7043")
			)
			cube(
				p,
				"Chest",
				Vector3.new(2.4, 1.6, 1.6),
				at + Vector3.new(2, W + 1.3, -1),
				Color3.fromHex("#8D6E63")
			)
			cube(
				p,
				"ChestGold",
				Vector3.new(2, 0.4, 1.2),
				at + Vector3.new(2, W + 2.2, -1),
				Color3.fromHex("#FFD54F"),
				Enum.Material.Neon
			)
		end,
		function(p, at) -- peixinho pulando
			cube(
				p,
				"JumpFish",
				Vector3.new(0.8, 1.2, 2),
				at + Vector3.new(0, W + 3, 0),
				Color3.fromHex("#FFB300")
			)
			cube(
				p,
				"JumpFishTail",
				Vector3.new(0.4, 1.4, 0.6),
				at + Vector3.new(0, W + 3, 1.2),
				Color3.fromHex("#FF6F00")
			)
		end,
	},
	ice = {
		function(p, at, rng) -- placa de gelo flutuando
			local s = rng:NextInteger(5, 10)
			cube(
				p,
				"IceFloe",
				Vector3.new(s, 1, s * 0.8),
				at + Vector3.new(0, W + 0.2, 0),
				Color3.fromHex("#E1F5FE")
			)
			cube(
				p,
				"Snow",
				Vector3.new(s * 0.5, 0.6, s * 0.4),
				at + Vector3.new(0, W + 1, 0),
				Color3.fromHex("#FFFFFF")
			)
		end,
		function(p, at, rng) -- iceberg pequeno
			for i = 0, 3 do
				local w = 7 - i * 1.6
				cube(
					p,
					"MiniBerg",
					Vector3.new(w, 2, w),
					at + Vector3.new(0, W + i * 2, 0),
					if i % 2 == 0 then Color3.fromHex("#B3E5FC") else Color3.fromHex("#E1F5FE")
				)
			end
			if rng:NextNumber() < 0.5 then
				cube(
					p,
					"PenguinBody",
					Vector3.new(1.2, 1.8, 1),
					at + Vector3.new(0, W + 8.4, 0),
					Color3.fromHex("#263238")
				)
				cube(
					p,
					"PenguinBelly",
					Vector3.new(0.8, 1.2, 0.2),
					at + Vector3.new(0, W + 8.2, -0.5),
					Color3.fromHex("#FFFFFF")
				)
			end
		end,
	},
	desert = {
		function(p, at, rng) -- atol de areia com cacto
			cube(p, "Sandbar", Vector3.new(7, 1, 7), at + Vector3.new(0, W, 0), Color3.fromHex("#FFD27F"))
			local h = rng:NextInteger(3, 6)
			cube(
				p,
				"Cactus",
				Vector3.new(1.2, h, 1.2),
				at + Vector3.new(0, W + h / 2 + 0.4, 0),
				Color3.fromHex("#43A047")
			)
		end,
		function(p, at) -- caixote boiando
			cube(
				p,
				"Crate",
				Vector3.new(2.6, 2.6, 2.6),
				at + Vector3.new(0, W + 0.8, 0),
				Color3.fromHex("#A1887F")
			)
			cube(
				p,
				"CrateBand",
				Vector3.new(2.8, 0.4, 2.8),
				at + Vector3.new(0, W + 1.2, 0),
				Color3.fromHex("#5D4037")
			)
		end,
		function(p, at) -- mini pirâmide
			for i = 0, 3 do
				local w = 8 - i * 2
				cube(
					p,
					"MiniPyramid",
					Vector3.new(w, 1.6, w),
					at + Vector3.new(0, W + i * 1.6, 0),
					Color3.fromHex("#E8B96A")
				)
			end
		end,
	},
	swamp = {
		function(p, at) -- tora com cogumelos brilhantes
			cube(
				p,
				"Log",
				Vector3.new(7, 1.6, 1.6),
				at + Vector3.new(0, W + 0.3, 0),
				Color3.fromHex("#5D4037")
			)
			for _, x in { -2, 1, 3 } do
				cube(
					p,
					"GlowShroom",
					Vector3.new(0.8, 1, 0.8),
					at + Vector3.new(x, W + 1.6, 0),
					Color3.fromHex("#B2FF59"),
					Enum.Material.Neon
				)
			end
		end,
		function(p, at, rng) -- toco morto
			local h = rng:NextInteger(3, 7)
			cube(
				p,
				"Stump",
				Vector3.new(2, h, 2),
				at + Vector3.new(0, W + h / 2 - 1, 0),
				Color3.fromHex("#4E342E")
			)
			cube(
				p,
				"StumpMoss",
				Vector3.new(2.2, 0.4, 2.2),
				at + Vector3.new(0, W + h - 0.8, 0),
				Color3.fromHex("#827717")
			)
		end,
		function(p, at, rng) -- luzinha fantasma
			local l = cube(
				p,
				"Wisp",
				Vector3.one,
				at + Vector3.new(0, W + rng:NextInteger(2, 6), 0),
				Color3.fromHex("#B2FF59"),
				Enum.Material.Neon
			)
			pointLight(l, Color3.fromHex("#B2FF59"), 10, 1)
		end,
	},
	mushroom = {
		function(p, at, rng) -- cogumelo saindo da água
			local h = rng:NextInteger(4, 9)
			local cap = pick(rng, hexes({ "#E53935", "#8E24AA", "#FB8C00" }))
			cube(
				p,
				"Stem",
				Vector3.new(1.6, h, 1.6),
				at + Vector3.new(0, W + h / 2 - 1, 0),
				Color3.fromHex("#FFF3E0")
			)
			cube(p, "Cap", Vector3.new(6, 1.6, 6), at + Vector3.new(0, W + h, 0), cap)
			cube(
				p,
				"CapDot",
				Vector3.new(1, 0.3, 1),
				at + Vector3.new(1, W + h + 0.9, 1),
				Color3.new(1, 1, 1)
			)
		end,
		function(p, at, rng) -- esporos brilhando
			for _ = 1, 4 do
				cube(
					p,
					"Spore",
					Vector3.one * 0.6,
					at
						+ Vector3.new(
							rng:NextInteger(-3, 3),
							W + rng:NextInteger(1, 5),
							rng:NextInteger(-3, 3)
						),
					Color3.fromHex("#EA80FC"),
					Enum.Material.Neon
				)
			end
		end,
	},
	candy = {
		function(p, at, rng) -- donut boiando
			local frosting = pick(rng, hexes({ "#FF80AB", "#80D8FF", "#FFF59D" }))
			cube(
				p,
				"Donut",
				Vector3.new(5, 1.4, 5),
				at + Vector3.new(0, W + 0.3, 0),
				Color3.fromHex("#D4883A")
			)
			cube(
				p,
				"DonutHole",
				Vector3.new(2, 1.6, 2),
				at + Vector3.new(0, W + 0.4, 0),
				Color3.fromHex("#5FD3F7")
			)
			cube(p, "Frosting", Vector3.new(5.2, 0.4, 5.2), at + Vector3.new(0, W + 1.1, 0), frosting)
		end,
		function(p, at, rng) -- pirulito saindo da água
			local h = rng:NextInteger(5, 9)
			cube(
				p,
				"LollipopStick",
				Vector3.new(0.6, h, 0.6),
				at + Vector3.new(0, W + h / 2 - 1, 0),
				Color3.new(1, 1, 1)
			)
			cube(
				p,
				"Lollipop",
				Vector3.new(4, 4, 1),
				at + Vector3.new(0, W + h + 1, 0),
				pick(rng, hexes({ "#FF4081", "#40C4FF", "#69F0AE" }))
			)
		end,
		function(p, at) -- boia de bengala doce
			for k = 0, 3 do
				cube(
					p,
					"CaneBuoy",
					Vector3.new(1.4, 1.2, 1.4),
					at + Vector3.new(0, W + k * 1.2, 0),
					if k % 2 == 0 then Color3.fromHex("#E53935") else Color3.new(1, 1, 1)
				)
			end
		end,
	},
	sky = {
		function(p, at, rng) -- nuvem baixa sobre a água
			cloud(p, at + Vector3.new(0, W + rng:NextInteger(4, 10), 0), rng)
		end,
		function(p, at) -- mini ilha flutuante
			cube(
				p,
				"FloatIsle",
				Vector3.new(6, 2, 6),
				at + Vector3.new(0, W + 9, 0),
				Color3.fromHex("#8BD46E")
			)
			cube(
				p,
				"FloatIsleRock",
				Vector3.new(4, 3, 4),
				at + Vector3.new(0, W + 6.5, 0),
				Color3.fromHex("#A1887F")
			)
		end,
	},
	abyss = {
		function(p, at, rng) -- água-viva brilhando
			local c = pick(rng, hexes({ "#E040FB", "#00E5FF" }))
			cube(
				p,
				"Jelly",
				Vector3.new(2.4, 1.4, 2.4),
				at + Vector3.new(0, W + 1.6, 0),
				c,
				Enum.Material.Neon
			).Transparency =
				0.25
			for _, x in { -0.8, 0, 0.8 } do
				cube(p, "JellyTentacle", Vector3.new(0.2, 1.6, 0.2), at + Vector3.new(x, W + 0.3, 0), c)
			end
		end,
		function(p, at, rng) -- alga escura com ponta que brilha
			local h = rng:NextInteger(4, 9)
			cube(
				p,
				"Kelp",
				Vector3.new(0.8, h, 0.8),
				at + Vector3.new(0, W + h / 2 - 1, 0),
				Color3.fromHex("#1B5E20")
			)
			cube(
				p,
				"KelpGlow",
				Vector3.new(1, 1, 1),
				at + Vector3.new(0, W + h, 0),
				Color3.fromHex("#00E5FF"),
				Enum.Material.Neon
			)
		end,
		function(p, at) -- rocha escura
			cube(
				p,
				"AbyssRock",
				Vector3.new(5, 3, 4),
				at + Vector3.new(0, W + 0.5, 0),
				Color3.fromHex("#151B3B")
			)
		end,
	},
	crystal = {
		function(p, at, rng) -- cristal saindo da água
			local h = rng:NextInteger(4, 12)
			local c = pick(rng, hexes({ "#EA80FC", "#80DEEA", "#B388FF" }))
			cube(
				p,
				"SeaCrystal",
				Vector3.new(2, h, 2),
				at + Vector3.new(0, W + h / 2 - 1, 0),
				c,
				Enum.Material.Glass
			)
			cube(
				p,
				"SeaCrystalTip",
				Vector3.new(1.2, 1.4, 1.2),
				at + Vector3.new(0, W + h, 0),
				c,
				Enum.Material.Neon
			)
		end,
		function(p, at, rng) -- aglomerado de gemas
			for _ = 1, 4 do
				cube(
					p,
					"Gem",
					Vector3.one * 1.2,
					at
						+ Vector3.new(
							rng:NextInteger(-2, 2),
							W + rng:NextNumber(0, 1.5),
							rng:NextInteger(-2, 2)
						),
					pick(rng, hexes({ "#FF80AB", "#80DEEA", "#FFD54F" })),
					Enum.Material.Neon
				)
			end
		end,
	},
	cosmic = {
		function(p, at, rng) -- asteroide flutuando
			local s = rng:NextInteger(3, 6)
			cube(
				p,
				"Asteroid",
				Vector3.new(s, s, s),
				at + Vector3.new(0, W + rng:NextInteger(4, 12), 0),
				Color3.fromHex("#5D4037")
			)
		end,
		function(p, at, rng) -- estrela caída na água
			local c = pick(rng, hexes({ "#FFD54F", "#FFFFFF", "#B388FF" }))
			cube(
				p,
				"SeaStar",
				Vector3.new(2, 0.6, 0.6),
				at + Vector3.new(0, W + 0.6, 0),
				c,
				Enum.Material.Neon
			)
			cube(
				p,
				"SeaStar",
				Vector3.new(0.6, 0.6, 2),
				at + Vector3.new(0, W + 0.6, 0),
				c,
				Enum.Material.Neon
			)
		end,
		function(p, at, rng) -- orbe brilhante
			local o = cube(
				p,
				"Orb",
				Vector3.one * 1.6,
				at + Vector3.new(0, W + rng:NextInteger(2, 6), 0),
				Color3.fromHex("#7C4DFF"),
				Enum.Material.Neon
			)
			pointLight(o, Color3.fromHex("#B388FF"), 12, 1)
		end,
	},
}

local function fillSea(parent: Instance, zone: Zones.Zone, rng: Random)
	local props = SEA_PROPS[zone.Id]
	if not props then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "SeaProps_" .. zone.Id
	folder.Parent = parent
	local count = math.clamp(math.floor((zone.MaxDistance - zone.MinDistance) * 0.08), 8, 28)
	for _ = 1, count do
		local distance =
			rng:NextNumber(zone.MinDistance + 12, math.min(zone.MaxDistance, Zones.SeaEndDistance) - 12)
		-- só perto das margens: o meio do canal fica livre para ver a isca e os ovos
		local x = rng:NextNumber(Zones.EggHalfWidth, Zones.CanalHalfWidth - 6)
			* (if rng:NextNumber() < 0.5 then -1 else 1)
		props[rng:NextInteger(1, #props)](folder, Vector3.new(x, 0, Zones.DockTipZ - distance), rng)
	end
end

local ISLAND_BUILDERS: { [string]: (Instance, Vector3, Random) -> () } = {
	sakura = sakuraIsland,
	bamboo = bambooIsland,
	volcano = volcanoIsland,
	neon = neonIsland,
	coral = coralIsland,
	ice = iceIsland,
	desert = desertIsland,
	swamp = swampIsland,
	mushroom = mushroomIsland,
	candy = candyIsland,
	sky = skyIsland,
	abyss = abyssIsland,
	crystal = crystalIsland,
	cosmic = cosmicIsland,
}

---------------------------------------------------------------------
-- Mar, praia e docas
---------------------------------------------------------------------

-- Portal estilo LEGO que emoldura a faixa de pesca no começo de cada área: pilares de tijolo creme,
-- arco na cor da área, placa com nome e força necessária (texto preenchido pelo WorldController),
-- arbustos e bandeiras em cima. Os pilares ficam fora da faixa onde os ovos aparecem.
local function zoneGate(parent: Instance, zone: Zones.Zone, z: number)
	local gate = folder("Gate_" .. zone.Id, parent)
	local halfSpan = Zones.CanalHalfWidth - 6 -- pilares na beira das margens
	local bottom = -8
	local height = 46
	local pillar = 16
	local beamH = 8
	for _, side in { -1, 1 } do
		local x = side * halfSpan
		local levels = 6
		local levelH = (height - bottom) / levels
		for i = 0, levels - 1 do
			studSides(
				cube(
					gate,
					"GatePillar",
					Vector3.new(pillar, levelH, 10),
					Vector3.new(x, bottom + levelH * (i + 0.5), z),
					if i % 2 == 0 then BRICK else BRICK_DARK
				)
			)
		end
		studSides(
			cube(gate, "GateBand", Vector3.new(pillar + 0.6, 2.4, 10.6), Vector3.new(x, 6, z), BRICK_BLUE)
		)
		-- degrau do arco (quina interna)
		studSides(
			cube(
				gate,
				"GateArch",
				Vector3.new(6, 6, 9),
				Vector3.new(x - side * (pillar / 2 + 3), height - beamH - 3, z),
				zone.ThemeColor
			)
		)
		-- arbusto e bandeira em cima do pilar
		local top = Vector3.new(x, height + 2.4, z)
		cube(gate, "GateBush", Vector3.new(pillar + 2, 4, 12), top + Vector3.new(0, 2, 0), HEDGE)
		cube(gate, "GateBush", Vector3.new(8, 3, 7), top + Vector3.new(-3, 5, 1), HEDGE_LIGHT)
		cube(gate, "GateBush", Vector3.new(7, 3, 6), top + Vector3.new(4, 5, -1), HEDGE)
		cube(gate, "FlagPole", Vector3.new(0.8, 14, 0.8), top + Vector3.new(0, 10, 0), BRICK_BLUE)
		for stripe = 0, 2 do
			cube(
				gate,
				"Flag",
				Vector3.new(6, 1.4, 0.4),
				top + Vector3.new(side * -3.4, 15.4 - stripe * 1.4, 0),
				if stripe % 2 == 0 then zone.ThemeColor else BRICK_TRIM
			)
		end
	end
	-- viga do arco na cor da área, com acabamento amarelo
	studSides(
		cube(
			gate,
			"GateBeam",
			Vector3.new(halfSpan * 2 + pillar, beamH, 10),
			Vector3.new(0, height - beamH / 2, z),
			zone.ThemeColor
		)
	)
	studSides(
		cube(
			gate,
			"GateTrim",
			Vector3.new(halfSpan * 2 + pillar + 1, 1.4, 11),
			Vector3.new(0, height + 0.7, z),
			BRICK_TRIM
		)
	)
	-- placa no meio da viga
	local signPos = Vector3.new(0, height + 9, z)
	studSides(
		cube(gate, "GateSignFrame", Vector3.new(74, 20, 2), signPos + Vector3.new(0, 0, 5.6), BRICK_TRIM)
	)
	local sign = make({
		Name = "ZoneSign_" .. zone.Id,
		Size = Vector3.new(70, 16, 1),
		CFrame = CFrame.new(signPos + Vector3.new(0, 0, 6.8)),
		Color = Color3.fromHex("#1E2A5A"),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0, -- sem pinos na placa (o texto fica limpo)
		CanCollide = false,
		CanQuery = false,
		Parent = gate,
	})
	for _, sx in { -1, 1 } do
		cube(gate, "GateSignBush", Vector3.new(10, 5, 4), signPos + Vector3.new(sx * 34, 9, 5.6), HEDGE)
	end
	local label = surfaceLabel(sign, Enum.NormalId.Back, zone.Id, zone.ThemeColor, "ZoneSignGui")
	local gui = label.Parent :: SurfaceGui
	gui.PixelsPerStud = 12
	gui.MaxDistance = 2500
	gui:SetAttribute("ZoneNameKey", zone.NameKey)
	gui:SetAttribute("MinDistance", zone.MinDistance)
	gui:SetAttribute("RequiredStrength", Training.required(zone))
end

-- Cores das margens de cada área: topo (grama/chão) e lateral (terra/pedra), as mesmas das ilhas antigas
local BANK_COLORS: { [string]: { string } } = {
	sakura = { "#8BD46E", "#E9D3A0" },
	bamboo = { "#6FBF4A", "#8D6E63" },
	volcano = { "#3E2723", "#212121" },
	neon = { "#2A1B4A", "#14102A" },
	coral = { "#FFE0B2", "#E8C590" },
	ice = { "#FFFFFF", "#B3E5FC" },
	desert = { "#FFD27F", "#E0A84E" },
	swamp = { "#4E6B3A", "#3E2723" },
	mushroom = { "#7CB342", "#6D4C41" },
	candy = { "#F8BBD0", "#FFFFFF" },
	sky = { "#E3F2FD", "#90CAF9" },
	abyss = { "#1A237E", "#0D1135" },
	crystal = { "#4A3B6B", "#2E2346" },
	cosmic = { "#B0BEC5", "#455A64" },
}

-- Perfil da margem, medido da beira do canal para fora: faixa de areia baixa, patamar largo (onde
-- ficam as árvores, vilas e marcos da área) e morros em degraus que escondem o horizonte.
local BANK_SHORE = 14
local BANK_TERRACE = 98
local BANK_HILLS: { { number } } = { { 18, 18 }, { 20, 32 }, { 25, 50 } } -- { largura, altura do topo }
local BANK_BOTTOM = -12
local BANK_CHUNK = 400 -- comprimento máximo de cada bloco (limite de tamanho das peças)
local BANK_SPOT_GAP = 150 -- distância entre os marcos temáticos ao longo da margem

local function bankOuterX(): number
	local x = Zones.CanalHalfWidth + BANK_SHORE + BANK_TERRACE
	for _, hill in BANK_HILLS do
		x += hill[1]
	end
	return x
end

-- Água em volta da ilha vai até esta distância do meio (lá fica a muralha)
local SEA_HALF = ISLAND_HALF + 160

local function bankSegment(parent: Instance, zone: Zones.Zone, zStart: number, zEnd: number, rng: Random)
	local bank = folder("Bank_" .. zone.Id, parent)
	local colors = BANK_COLORS[zone.Id] or BANK_COLORS.sakura
	local top, side = Color3.fromHex(colors[1]), Color3.fromHex(colors[2])
	local shoreColor = side:Lerp(Color3.fromHex("#F6DFA4"), 0.5)
	local length = zStart - zEnd
	local chunks = math.ceil(length / BANK_CHUNK)
	local chunkLength = length / chunks
	local function slab(
		name: string,
		x0: number,
		x1: number,
		topY: number,
		color: Color3,
		z0: number,
		sign: number
	)
		local width = x1 - x0
		make({
			Name = name,
			Size = Vector3.new(width, topY - BANK_BOTTOM, chunkLength),
			CFrame = CFrame.new(sign * (x0 + width / 2), (topY + BANK_BOTTOM) / 2, z0 - chunkLength / 2),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			CanQuery = false,
			Parent = bank,
		})
	end
	local function cap(x0: number, x1: number, topY: number, color: Color3, z0: number, sign: number)
		local width = x1 - x0
		make({
			Name = "BankTop",
			Size = Vector3.new(width, 1, chunkLength),
			CFrame = CFrame.new(sign * (x0 + width / 2), topY + 0.5, z0 - chunkLength / 2),
			Color = color,
			CanQuery = false,
			Parent = bank,
		})
	end
	for c = 0, chunks - 1 do
		local z0 = zStart - c * chunkLength
		for _, sign in { -1, 1 } do
			local x = Zones.CanalHalfWidth
			slab("BankShore", x, x + BANK_SHORE, Zones.WaterLevel + 0.6, shoreColor, z0, sign)
			x += BANK_SHORE
			slab("BankTerrace", x, x + BANK_TERRACE, BANK_TOP - 1, side, z0, sign)
			cap(x, x + BANK_TERRACE, BANK_TOP - 1, top, z0, sign)
			x += BANK_TERRACE
			for i, hill in BANK_HILLS do
				local hillColor = side:Lerp(Color3.new(0, 0, 0), 0.08 * i)
				slab("BankHill", x, x + hill[1], hill[2] - 1, hillColor, z0, sign)
				cap(x, x + hill[1], hill[2] - 1, top:Lerp(Color3.new(0, 0, 0), 0.06 * i), z0, sign)
				x += hill[1]
			end
		end
	end

	-- Marcos temáticos (as antigas ilhas da área) no patamar dos dois lados, alternando com vilas
	local builder = ISLAND_BUILDERS[zone.Id]
	if not builder then
		return
	end
	local spots = math.max(1, math.floor(length / BANK_SPOT_GAP + 0.5))
	local terraceMid = Zones.CanalHalfWidth + BANK_SHORE + BANK_TERRACE / 2
	onBank = true
	for k = 1, spots do
		local z = zStart - length * (k - 0.5) / spots
		for _, sign in { -1, 1 } do
			local center = Vector3.new(sign * terraceMid, 0, z + sign * 18 + rng:NextInteger(-8, 8))
			-- vila num lado e marco no outro, trocando a cada ponto (o Reino das Nuvens não tem vila)
			if (k + (if sign > 0 then 1 else 0)) % 2 == 0 and zone.Id ~= "sky" then
				village(bank, center, zone.Id, rng)
			else
				builder(bank, center, rng)
			end
		end
	end
	onBank = false
end

local function buildSea(map: Instance)
	local sea = folder("Sea", map)
	local half = SEA_HALF
	local rng = Random.new(99)

	-- Mar de verdade (água do Terrain, com ondas e reflexo). O fundo muda de material em cada área,
	-- e aparece pela água: areia, grama de alga, lava rachada e gelo brilhante.
	local terrain = Workspace.Terrain
	terrain:Clear()
	terrain.WaterColor = Color3.fromHex("#2FC4E8")
	terrain.WaterTransparency = 0.75
	terrain.WaterReflectance = 0.45
	terrain.WaterWaveSize = 0.2
	terrain.WaterWaveSpeed = 10
	terrain:SetAttribute("IsWater", true) -- a isca boia ao cair na água do Terrain
	local bedBottom = -12
	local function fillWater(
		x0: number,
		x1: number,
		z0: number,
		z1: number,
		bed: Enum.Material,
		depth: number?
	)
		local bedTop = -(depth or 6)
		local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
		local sx, sz = math.abs(x1 - x0), math.abs(z1 - z0)
		terrain:FillBlock(
			CFrame.new(cx, (bedTop + bedBottom) / 2, cz),
			Vector3.new(sx, bedTop - bedBottom, sz),
			bed
		)
		terrain:FillBlock(
			CFrame.new(cx, (Zones.WaterLevel + bedTop) / 2, cz),
			Vector3.new(sx, Zones.WaterLevel - bedTop, sz),
			Enum.Material.Water
		)
	end
	local BEDS: { [string]: Enum.Material } = {
		sakura = Enum.Material.Sand,
		bamboo = Enum.Material.LeafyGrass,
		volcano = Enum.Material.CrackedLava,
		neon = Enum.Material.Glacier,
	}
	local seaFront = Zones.ShoreZ + 2
	local seaEnd = Zones.DockTipZ - (Zones.SeaEndDistance + 120)
	-- O canal entra um pouco embaixo da faixa de areia das margens (a borda da água não aparece)
	local waterHalf = Zones.CanalHalfWidth + BANK_SHORE
	fillWater(-waterHalf, waterHalf, seaFront, Zones.DockTipZ, Enum.Material.Sand)
	-- Em volta da ilha (laterais e atrás), até a muralha
	for _, side in { -1, 1 } do
		fillWater(side * (ISLAND_HALF + 4), side * half, seaFront, ISLAND_BACK_Z + 220, Enum.Material.Sand)
	end
	fillWater(-(ISLAND_HALF + 4), ISLAND_HALF + 4, ISLAND_BACK_Z + 4, ISLAND_BACK_Z + 220, Enum.Material.Sand)

	for _, zone in Zones.List do
		local zStart = Zones.DockTipZ - zone.MinDistance
		local zEnd = Zones.DockTipZ - math.min(zone.MaxDistance, Zones.SeaEndDistance + 100)
		if zone.Order == #Zones.List then
			zEnd = seaEnd
		end
		fillWater(-waterHalf, waterHalf, zStart, zEnd, BEDS[zone.Id] or Enum.Material.Sand, 3)

		-- Linha de boias de margem a margem marcando o começo da área
		if zone.MinDistance > 0 then
			local span = Zones.CanalHalfWidth - 6
			for k = 0, 8 do
				buoy(sea, Vector3.new(-span + 2 * span * k / 8, Zones.WaterLevel, zStart), zone.ThemeColor)
			end
		end
		-- Portal de tijolos no começo de cada área (a primeira começa nas docas e não tem portal)
		if zone.MinDistance > 0 then
			zoneGate(sea, zone, zStart - 6)
		end

		-- Margens temáticas dos dois lados do canal, do começo ao fim da área
		bankSegment(sea, zone, zStart, zEnd, rng)
		fillSea(sea, zone, rng)
	end

	-- Nuvens de blocos
	for i = 1, 14 do
		cloud(sea, Vector3.new(rng:NextInteger(-300, 300), rng:NextInteger(90, 140), -150 - i * 50), rng)
	end
	for i = 1, 6 do
		cloud(sea, Vector3.new(rng:NextInteger(-300, 300), rng:NextInteger(90, 120), 60 + i * 40), rng)
	end

	-- Vulcão gigante e cidade neon no horizonte (cenário, em degraus)
	local horizonZ = Zones.DockTipZ - Zones.SeaEndDistance - 60
	local volcanoBase = Vector3.new(-260, -6, horizonZ)
	for i = 0, 8 do
		local w = 200 - i * 21
		cube(
			sea,
			"VolcanoLayer",
			Vector3.new(w, 14, w),
			volcanoBase + Vector3.new(0, i * 14 + 7, 0),
			if i % 2 == 0 then Color3.fromHex("#3E2723") else Color3.fromHex("#4E342E")
		)
	end
	local crater = cube(
		sea,
		"Crater",
		Vector3.new(26, 1, 26),
		volcanoBase + Vector3.new(0, 9 * 14 + 0.5, 0),
		Color3.fromHex("#FF3D00"),
		Enum.Material.Neon
	)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromHex("#424242"), Color3.fromHex("#9E9E9E"))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 12), NumberSequenceKeypoint.new(1, 40) })
	smoke.Transparency = NumberSequence.new(0.3, 1)
	smoke.Lifetime = NumberRange.new(6, 10)
	smoke.Rate = 5
	smoke.Speed = NumberRange.new(10, 16)
	smoke.SpreadAngle = Vector2.new(15, 15)
	smoke.Parent = crater
	for i = 0, 9 do
		local height = rng:NextNumber(60, 160)
		local x = Zones.CanalHalfWidth + 40 + i * 32
		local tower = make({
			Name = "NeonTower",
			Size = Vector3.new(26, height, 26),
			CFrame = CFrame.new(x, height / 2 - 6, horizonZ + rng:NextNumber(-30, 30)),
			Color = Color3.fromHex("#1F1B33"),
			CanQuery = false,
			Parent = sea,
		})
		for k = 1, math.floor(height / 20) do
			make({
				Name = "NeonStripe",
				Size = Vector3.new(26.6, 1.2, 26.6),
				CFrame = CFrame.new(tower.Position.X, k * 20 - 6, tower.Position.Z),
				Color = if k % 2 == 0 then Color3.fromHex("#00E5FF") else Color3.fromHex("#FF4FD8"),
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
				Parent = sea,
			})
		end
	end
end

local function buildBeachAndDocks(map: Instance)
	local beach = folder("Beach", map)
	local width = ISLAND_HALF * 2
	local sandStart = -20
	local sandLength = sandStart - Zones.ShoreZ
	make({
		Name = "Sand",
		Size = Vector3.new(width, 1, sandLength + 6),
		CFrame = CFrame.new(0, GROUND_Y - 0.45, (sandStart + Zones.ShoreZ) / 2 - 3),
		Color = Color3.fromHex("#F6DFA4"),
		Material = Enum.Material.Sand,
		Parent = beach,
	})
	-- Areia molhada perto da água
	make({
		Name = "WetSand",
		Size = Vector3.new(width, 1, 8),
		CFrame = CFrame.new(0, GROUND_Y - 0.5, Zones.ShoreZ + 1),
		Color = Color3.fromHex("#D9BE7C"),
		Material = Enum.Material.Sand,
		Parent = beach,
	})

	local rng = Random.new(5)
	for i = 1, 12 do
		local x = -260 + i * 40 + rng:NextNumber(-8, 8)
		local nearDock = false
		for _, dockX in Zones.DockXs do
			if math.abs(x - dockX) < 12 then
				nearDock = true
			end
		end
		if not nearDock then
			palmTree(beach, Vector3.new(x, GROUND_Y, rng:NextNumber(-48, -30)), rng)
		end
	end

	-- Parede invisível na linha d'água, com aberturas só nas docas
	local docks = folder("Docks", map)
	local half = Zones.DockWidth / 2
	local edges: { number } = { -Zones.SeaHalfWidth }
	for _, x in Zones.DockXs do
		table.insert(edges, x - half)
		table.insert(edges, x + half)
	end
	table.insert(edges, Zones.SeaHalfWidth)
	local wallZ = Zones.ShoreZ + 2
	for i = 1, #edges, 2 do
		local x0, x1 = edges[i], edges[i + 1]
		invisibleWall(
			beach,
			Vector3.new(x1 - x0, WALL_HEIGHT, 2),
			Vector3.new((x0 + x1) / 2, WALL_HEIGHT / 2, wallZ)
		)
	end

	local deckY = Zones.DockDeckY
	local dockLength = Zones.DockStartZ - Zones.DockTipZ
	local plankA, plankB = Color3.fromHex("#B5824F"), Color3.fromHex("#9C6B40")
	local postColor = Color3.fromHex("#5D4037")
	local stoneA, stoneB = Color3.fromHex("#9E9E9E"), Color3.fromHex("#BDBDBD")
	local flagColors = { "#E53935", "#FB8C00", "#FDD835", "#43A047", "#1E88E5", "#8E24AA" }
	for index, x in Zones.DockXs do
		local dock = Instance.new("Model")
		dock.Name = "Dock_" .. index
		dock.Parent = docks
		local centerZ = (Zones.DockStartZ + Zones.DockTipZ) / 2
		-- Degraus de blocos da areia até o deck
		for step = 1, 3 do
			local h = (deckY - GROUND_Y) * step / 3
			make({
				Name = "Ramp",
				Size = Vector3.new(Zones.DockWidth, h, 2),
				CFrame = CFrame.new(x, GROUND_Y + h / 2, Zones.DockStartZ + 7 - step * 2),
				Color = if step % 2 == 0 then plankA else plankB,
				Parent = dock,
			})
		end
		-- Deck de tábuas em faixas alternadas (visual voxel); um bloco invisível dá o piso liso
		make({
			Name = "Deck",
			Size = Vector3.new(Zones.DockWidth, 0.8, dockLength),
			CFrame = CFrame.new(x, deckY - 0.4, centerZ),
			Color = plankA,
			Parent = dock,
		})
		local stripe = 0
		for z = Zones.DockStartZ - 1, Zones.DockTipZ + 12, -2 do
			stripe += 1
			if stripe % 2 == 0 then
				cube(
					dock,
					"Plank",
					Vector3.new(Zones.DockWidth, 0.1, 2),
					Vector3.new(x, deckY + 0.02, z),
					plankB
				)
			end
		end
		-- Plataforma de pesca na ponta: borda de pedra em blocos e tábuas por dentro
		make({
			Name = "TipDeck",
			Size = Vector3.new(Zones.DockWidth + 6, 0.8, 12),
			CFrame = CFrame.new(x, deckY - 0.39, Zones.DockTipZ + 6),
			Color = plankB,
			Parent = dock,
		})
		local tipW = Zones.DockWidth + 6
		for i = 0, math.floor(tipW / 2) - 1 do
			local bx = x - tipW / 2 + 1 + i * 2
			cube(
				dock,
				"TipStone",
				Vector3.new(2, 1.2, 2),
				Vector3.new(bx, deckY - 0.2, Zones.DockTipZ + 0.6),
				if i % 2 == 0 then stoneA else stoneB
			)
		end
		for i = 0, 5 do
			for _, side in { -1, 1 } do
				cube(
					dock,
					"TipStone",
					Vector3.new(2, 1.2, 2),
					Vector3.new(x + side * (tipW / 2 - 1), deckY - 0.2, Zones.DockTipZ + 1 + i * 2),
					if (i + side) % 2 == 0 then stoneA else stoneB
				)
			end
		end
		-- Pilares quadrados de pedra e madeira até o fundo
		for z = Zones.DockStartZ - 4, Zones.DockTipZ, -8 do
			for _, side in { -1, 1 } do
				cube(
					dock,
					"Piling",
					Vector3.new(1.4, deckY + 10, 1.4),
					Vector3.new(x + side * (half - 0.4), (deckY - 10) / 2, z),
					postColor
				)
				cube(
					dock,
					"PilingCap",
					Vector3.new(1.8, 0.5, 1.8),
					Vector3.new(x + side * (half - 0.4), deckY + 0.25, z),
					stoneB
				)
			end
		end
		-- Corrimão de blocos + paredes invisíveis nas laterais e na ponta
		local railHalf = half
		for _, side in { -1, 1 } do
			for z = Zones.DockStartZ - 4, Zones.DockTipZ + 14, -4 do
				cube(
					dock,
					"RailPost",
					Vector3.new(0.8, 2.6, 0.8),
					Vector3.new(x + side * (railHalf - 0.4), deckY + 1.3, z),
					postColor
				)
			end
			make({
				Name = "Rail",
				Size = Vector3.new(0.6, 0.6, dockLength - 12),
				CFrame = CFrame.new(x + side * (railHalf - 0.4), deckY + 2.6, centerZ + 6),
				Color = Color3.fromHex("#795548"),
				CanQuery = false,
				Parent = dock,
			})
			invisibleWall(
				dock,
				Vector3.new(1, WALL_HEIGHT, dockLength - 10),
				Vector3.new(x + side * (railHalf + 0.5), WALL_HEIGHT / 2, centerZ + 5)
			)
			-- Ponta (mais larga)
			invisibleWall(
				dock,
				Vector3.new(1, WALL_HEIGHT, 13),
				Vector3.new(x + side * (railHalf + 3.5), WALL_HEIGHT / 2, Zones.DockTipZ + 6)
			)
			invisibleWall(
				dock,
				Vector3.new(3, WALL_HEIGHT, 1),
				Vector3.new(x + side * (railHalf + 1.5), WALL_HEIGHT / 2, Zones.DockTipZ + 12.5)
			)
			lantern(
				dock,
				Vector3.new(x + side * (railHalf + 2.2), deckY, Zones.DockTipZ + 1),
				Color3.fromHex("#FFD54F")
			)
		end
		make({
			Name = "TipRail",
			Size = Vector3.new(Zones.DockWidth + 6, 0.6, 0.6),
			CFrame = CFrame.new(x, deckY + 2.6, Zones.DockTipZ + 0.6),
			Color = Color3.fromHex("#795548"),
			CanQuery = false,
			Parent = dock,
		})
		-- Mastro com bandeira colorida, barril e balde de iscas
		local flagX = x + (tipW / 2 - 1)
		cube(
			dock,
			"FlagPole",
			Vector3.new(0.6, 12, 0.6),
			Vector3.new(flagX, deckY + 6, Zones.DockTipZ + 11),
			Color3.fromHex("#ECEFF1")
		)
		cube(
			dock,
			"Flag",
			Vector3.new(0.2, 2.6, 4),
			Vector3.new(flagX, deckY + 10.6, Zones.DockTipZ + 13.1),
			Color3.fromHex(flagColors[index])
		)
		cube(
			dock,
			"Barrel",
			Vector3.new(2, 2.4, 2),
			Vector3.new(x - (tipW / 2 - 2), deckY + 1.2, Zones.DockTipZ + 11),
			Color3.fromHex("#8D6E63"),
			nil,
			true
		)
		cube(
			dock,
			"BarrelBand",
			Vector3.new(2.2, 0.3, 2.2),
			Vector3.new(x - (tipW / 2 - 2), deckY + 1.6, Zones.DockTipZ + 11),
			Color3.fromHex("#424242")
		)
		cube(
			dock,
			"Bucket",
			Vector3.new(1.4, 1.2, 1.4),
			Vector3.new(x - (tipW / 2 - 2), deckY + 0.6, Zones.DockTipZ + 8.6),
			Color3.fromHex("#1E88E5")
		)
		invisibleWall(
			dock,
			Vector3.new(Zones.DockWidth + 8, WALL_HEIGHT, 1),
			Vector3.new(x, WALL_HEIGHT / 2, Zones.DockTipZ - 0.5)
		)

		-- Marca de lançamento: chegar perto mostra o medidor de força
		local spotPosition = Vector3.new(x, deckY + 0.05, Zones.DockTipZ + 5)
		-- Quadrado de luz em blocos marcando o lugar de lançar
		local ring = make({
			Name = "CastSpot",
			Size = Vector3.new(6, 0.1, 6),
			CFrame = CFrame.new(spotPosition),
			Color = Color3.fromHex("#5CD65C"),
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
			Parent = dock,
		})
		ring.Transparency = 0.45
		ring:SetAttribute("CastSpot", true)
		for _, corner in
			{ Vector3.new(-3, 0, -3), Vector3.new(3, 0, -3), Vector3.new(-3, 0, 3), Vector3.new(3, 0, 3) }
		do
			cube(
				dock,
				"CastCorner",
				Vector3.new(1, 0.3, 1),
				spotPosition + corner + Vector3.new(0, 0.1, 0),
				Color3.fromHex("#B9F6CA"),
				Enum.Material.Neon
			)
		end
		table.insert(castSpots, spotPosition)

		-- Placa "🎣" na entrada da doca
		local sign = make({
			Name = "DockSign",
			Size = Vector3.new(7, 2.4, 0.4),
			CFrame = CFrame.new(x, GROUND_Y + 6, Zones.DockStartZ + 7),
			Color = Color3.fromHex("#1E88E5"),
			CanQuery = false,
			Parent = dock,
		})
		surfaceLabel(sign, Enum.NormalId.Back, tostring(index), Color3.new(1, 1, 1), "DockSignGui")
		for _, side in { -1, 1 } do
			vCylinder(
				dock,
				"DockSignPost",
				0.4,
				6,
				Vector3.new(x + side * 3.2, GROUND_Y, Zones.DockStartZ + 7),
				Color3.fromHex("#5D4037")
			)
		end
	end
end

---------------------------------------------------------------------
-- Cercados dos jogadores
---------------------------------------------------------------------

-- Placa do dono (texto escrito pelo PenService) + prompt de expandir, na peça PenSign do cercado
local function penSignExtras(sign: BasePart)
	surfaceLabel(sign, Enum.NormalId.Front, "", Color3.new(1, 1, 1), "PenSignGui")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ExpandPrompt"
	prompt.ActionText = "Expand"
	prompt.ObjectText = "Pen"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 18
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = sign
end

-- Cercado do frontend (Shared.Models.Map.Pen): ancorado, sem soldas, colisão só nas peças com Collide
local function buildModelPen(builder: any, index: number, x: number, z: number): Model?
	local ok, model = pcall(builder.build)
	if not ok or typeof(model) ~= "Instance" or not model:IsA("Model") then
		warn("[MapService] Models.Map.Pen falhou, usando o cercado antigo:", model)
		return nil
	end
	local floor = model:FindFirstChild("Floor")
	local sign = model:FindFirstChild("PenSign")
	if not (floor and floor:IsA("BasePart") and sign and sign:IsA("BasePart")) then
		warn("[MapService] Models.Map.Pen sem Floor/PenSign, usando o cercado antigo")
		model:Destroy()
		return nil
	end
	model.Name = "Pen_" .. index
	model:SetAttribute("PenIndex", index)
	model.PrimaryPart = floor
	model:PivotTo(CFrame.new(x, GROUND_Y, z))
	for _, item in model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.Massless = false
			item.CanCollide = item:GetAttribute("Collide") == true
			item.CanQuery = item == floor or item == sign
		end
	end
	penSignExtras(sign)
	return model
end

local penModel: any = nil
do
	local models = Shared:FindFirstChild("Models")
	local mapModels = models and models:FindFirstChild("Map")
	local module = mapModels and mapModels:FindFirstChild("Pen")
	if module and module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok then
			penModel = result
		else
			warn("[MapService] Models.Map.Pen não carregou:", result)
		end
	end
end

-- Santuário dos pets (peças da vila): as malhas são o visual; Floor e PenSign são as peças do jogo.
local function buildSanctuary(index: number, x: number, z: number): Model
	local model = VilaBuilder.sanctuary(index)
	model.Name = "Pen_" .. index
	model:SetAttribute("PenIndex", index)
	local floor = make({
		Name = "Floor", -- área livre onde os pets andam (o PenController usa o tamanho deste bloco)
		Size = Vector3.new(42, 0.4, 25),
		CFrame = CFrame.new(0, 0.35, -3.5),
		Transparency = 1,
		CanQuery = true,
		Parent = model,
	})
	local sign = make({
		Name = "PenSign",
		Size = Vector3.new(12, 4.4, 0.6),
		CFrame = CFrame.new(0, 11.75, -17.45),
		Color = Color3.fromHex("#3B3566"),
		Material = Enum.Material.SmoothPlastic,
		CanQuery = true,
		Parent = model,
	})
	floor.PivotOffset = CFrame.new(0, -0.35, 3.5) -- o pivô do cercado continua no centro da base
	model.PrimaryPart = floor
	model:PivotTo(CFrame.new(x, GROUND_Y, z))
	penSignExtras(sign)
	return model
end

local useVila = false -- as peças da vila existem neste lugar

local function buildPens(map: Instance)
	local pens = folder("Pens", map)
	local index = 0
	for _, z in PEN_ZS do
		for _, x in PEN_XS do
			index += 1
			if index > PEN_COUNT then
				break
			end
			local built = if useVila
				then buildSanctuary(index, x, z)
				elseif penModel then buildModelPen(penModel, index, x, z)
				else nil
			if built then
				built.Parent = pens
				table.insert(penFolders, built)
				continue
			end
			local pen = Instance.new("Model")
			pen.Name = "Pen_" .. index
			pen:SetAttribute("PenIndex", index)
			pen.Parent = pens
			local hx, hz = PEN_SIZE.X / 2, PEN_SIZE.Y / 2
			local base = Vector3.new(x, GROUND_Y, z)
			-- Chão: borda de terra em blocos e gramado xadrez por dentro
			make({
				Name = "PenBase",
				Size = Vector3.new(PEN_SIZE.X, 0.3, PEN_SIZE.Y),
				CFrame = CFrame.new(x, GROUND_Y + 0.15, z),
				Color = Color3.fromHex("#A1887F"),
				Parent = pen,
			})
			-- Área onde os animais andam (o PenController usa o tamanho deste bloco)
			local floor = make({
				Name = "Floor",
				Size = Vector3.new(PEN_SIZE.X - 4, 0.4, PEN_SIZE.Y - 12),
				CFrame = CFrame.new(x, GROUND_Y + 0.35, z - 2),
				Color = Color3.fromHex("#9CDB6E"),
				Parent = pen,
			})
			pen.PrimaryPart = floor
			for ix = 0, 5 do
				for iz = 0, 3 do
					if (ix + iz) % 2 == 0 then
						cube(
							pen,
							"GrassTile",
							Vector3.new(7, 0.05, 6),
							Vector3.new(
								x - hx + 2 + 3.5 + ix * 7,
								GROUND_Y + 0.57,
								z - 2 - (PEN_SIZE.Y - 12) / 2 + 3 + iz * 6
							),
							Color3.fromHex("#8FD15F")
						)
					end
				end
			end
			-- Cerca de estacas brancas em blocos, com portão na frente (-Z, virado para a praça)
			local white = Color3.fromHex("#FAFAFA")
			local postShade = Color3.fromHex("#E0E0E0")
			local function picketLine(from: Vector3, to: Vector3)
				local length = (to - from).Magnitude
				local dir = (to - from).Unit
				local count = math.floor(length / 2)
				for i = 0, count do
					local p = from + dir * (i * length / count)
					cube(
						pen,
						"Picket",
						Vector3.new(0.8, 3, 0.8),
						p + Vector3.new(0, 1.5, 0),
						if i % 2 == 0 then white else postShade,
						nil,
						true
					)
				end
				local mid = (from + to) / 2
				local railSize = if math.abs(dir.X) > 0.5
					then Vector3.new(length, 0.4, 0.5)
					else Vector3.new(0.5, 0.4, length)
				cube(pen, "FenceRail", railSize, mid + Vector3.new(0, 1, 0), white, nil, true)
				cube(pen, "FenceRail", railSize, mid + Vector3.new(0, 2.2, 0), white, nil, true)
			end
			local gap = 8
			picketLine(base + Vector3.new(-hx, 0, hz), base + Vector3.new(hx, 0, hz))
			picketLine(base + Vector3.new(-hx, 0, -hz), base + Vector3.new(-hx, 0, hz))
			picketLine(base + Vector3.new(hx, 0, -hz), base + Vector3.new(hx, 0, hz))
			picketLine(base + Vector3.new(-hx, 0, -hz), base + Vector3.new(-gap / 2, 0, -hz))
			picketLine(base + Vector3.new(gap / 2, 0, -hz), base + Vector3.new(hx, 0, -hz))
			-- Portão: dois pilares e uma viga com a placa do dono em cima
			local wood = Color3.fromHex("#8D6E63")
			for _, side in { -1, 1 } do
				cube(
					pen,
					"GatePost",
					Vector3.new(1.4, 9, 1.4),
					base + Vector3.new(side * (gap / 2 + 0.7), 4.5, -hz),
					wood,
					nil,
					true
				)
				cube(
					pen,
					"GateCap",
					Vector3.new(1.8, 0.6, 1.8),
					base + Vector3.new(side * (gap / 2 + 0.7), 9.3, -hz),
					Color3.fromHex("#5D4037")
				)
			end
			cube(
				pen,
				"GateBeam",
				Vector3.new(gap + 4, 1, 1.2),
				base + Vector3.new(0, 8.2, -hz),
				Color3.fromHex("#5D4037")
			)
			-- Celeiro vermelho de blocos (fundo, à esquerda)
			local red, trim = Color3.fromHex("#D84343"), Color3.fromHex("#FFFFFF")
			local barn = base + Vector3.new(-hx + 7, 0, hz - 5)
			cube(pen, "Barn", Vector3.new(10, 6, 7), barn + Vector3.new(0, 3.3, 0), red, nil, true)
			cube(
				pen,
				"BarnDoor",
				Vector3.new(4, 4.4, 0.3),
				barn + Vector3.new(0, 2.5, -3.6),
				Color3.fromHex("#8E2C2C")
			)
			cube(pen, "BarnTrim", Vector3.new(4.4, 0.5, 0.4), barn + Vector3.new(0, 4.8, -3.6), trim)
			for i = 0, 3 do
				local w = 11 - i * 2.6
				cube(
					pen,
					"BarnRoof",
					Vector3.new(w, 1, 8),
					barn + Vector3.new(0, 6.8 + i, 0),
					if i % 2 == 0 then Color3.fromHex("#5D4037") else Color3.fromHex("#6D4C41")
				)
			end
			-- Laguinho com borda de pedra (fundo, à direita)
			local pond = base + Vector3.new(hx - 7, 0, hz - 5)
			cube(
				pen,
				"PondRim",
				Vector3.new(9, 0.8, 7),
				pond + Vector3.new(0, 0.4, 0),
				Color3.fromHex("#BDBDBD")
			)
			cube(
				pen,
				"Pond",
				Vector3.new(7, 0.85, 5),
				pond + Vector3.new(0, 0.45, 0),
				Color3.fromHex("#4FC3F7"),
				Enum.Material.Glass
			)
			cube(
				pen,
				"LilyPad",
				Vector3.new(1.4, 0.1, 1.4),
				pond + Vector3.new(1.5, 0.9, 0.5),
				Color3.fromHex("#66BB6A")
			)
			-- Fardos de feno e florzinhas
			for i, offset in { Vector3.new(-6, 0, 0), Vector3.new(-3.5, 0, 0) } do
				cube(
					pen,
					"Hay",
					Vector3.new(2.4, 2, 2.4),
					barn + offset + Vector3.new(14, 1.2, 0),
					if i == 1 then Color3.fromHex("#F2C94C") else Color3.fromHex("#E8B93A")
				)
			end
			local flowerColors = { "#FF8FC0", "#FFD54F", "#FFFFFF", "#B388FF" }
			for i = 1, 6 do
				local fx = x - hx + 2 + ((i * 7.3) % (PEN_SIZE.X - 4))
				cube(
					pen,
					"Flower",
					Vector3.new(0.8, 0.8, 0.8),
					Vector3.new(fx, GROUND_Y + 0.6, z - hz + 1.5),
					Color3.fromHex(flowerColors[(i % #flowerColors) + 1])
				)
			end
			-- Placa com dono e vagas (texto escrito pelo PenService) + prompt de expandir
			local sign = make({
				Name = "PenSign",
				Size = Vector3.new(12, 4.4, 0.6),
				CFrame = CFrame.new(x, GROUND_Y + 11.3, z - hz),
				Color = Color3.fromHex("#6D4C41"),
				Parent = pen,
			})
			cube(
				pen,
				"PenSignBorder",
				Vector3.new(12.8, 5.2, 0.4),
				Vector3.new(x, GROUND_Y + 11.3, z - hz + 0.3),
				Color3.fromHex("#FFC93C")
			)
			penSignExtras(sign)
			table.insert(penFolders, pen)
		end
	end
end

---------------------------------------------------------------------
-- Praça: lojas, placar, spawn
---------------------------------------------------------------------

-- Texto da placa e prompt da loja (o WorldController troca os textos pelo idioma do jogador).
local function standExtras(counter: BasePart, sign: BasePart, signText: string, promptName: string)
	surfaceLabel(sign, Enum.NormalId.Front, signText, Color3.new(1, 1, 1), "StandSignGui")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = promptName
	prompt.ActionText = signText
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
end

local function buildStand(
	parent: Instance,
	name: string,
	position: Vector3,
	facing: Vector3,
	stripe: Color3,
	signText: string,
	promptName: string
)
	local stand = Instance.new("Model")
	stand.Name = name
	stand.Parent = parent
	local frame = CFrame.lookAt(position, position + facing)
	local counter = make({
		Name = "Counter",
		Size = Vector3.new(12, 3.4, 4),
		CFrame = frame * CFrame.new(0, 1.7 + GROUND_Y, 0),
		Color = Color3.fromHex("#A1887F"),
		Material = Enum.Material.WoodPlanks,
		Parent = stand,
	})
	for _, dx in { -5.5, 5.5 } do
		for _, dz in { -1.5, 1.5 } do
			local p = (frame * CFrame.new(dx, 0, dz)).Position
			vCylinder(
				stand,
				"Pole",
				0.5,
				9,
				Vector3.new(p.X, GROUND_Y, p.Z),
				Color3.fromHex("#6D4C41"),
				Enum.Material.Wood
			)
		end
	end
	for i = 0, 5 do
		make({
			Name = "Awning",
			Size = Vector3.new(2, 0.4, 6),
			CFrame = frame * CFrame.new(-5 + i * 2, 9.4, -0.6) * CFrame.Angles(math.rad(-12), 0, 0),
			Color = if i % 2 == 0 then stripe else Color3.new(1, 1, 1),
			Parent = stand,
		})
	end
	local sign = make({
		Name = "StandSign",
		Size = Vector3.new(10, 3, 0.6),
		CFrame = frame * CFrame.new(0, 11.2, -1.8),
		Color = stripe,
		Parent = stand,
	})
	standExtras(counter, sign, signText, promptName)
	return stand
end

local function makeSpawn(parent: Instance, cf: CFrame, invisible: boolean?)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = cf
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromHex("#6FD3FF")
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	if invisible then
		spawn.Transparency = 1 -- o SpawnPad do modelo da praça é o visual
	end
	spawn.Parent = parent
end

-- Tela do ranking global (o LeaderboardService preenche as linhas) na face da frente (-Z) do placar.
local function leaderboardSurface(board: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "LeaderboardGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Parent = board
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.01, 0)
	layout.Parent = gui
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.LayoutOrder = 0
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(1, 0.12)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.fromHex("#FFD54F")
	title.Text = "TOP"
	title.Parent = gui
	for i = 1, 10 do
		local row = Instance.new("TextLabel")
		row.Name = "Row" .. i
		row.LayoutOrder = i
		row.BackgroundTransparency = if i % 2 == 0 then 1 else 0.85
		row.BackgroundColor3 = Color3.new(1, 1, 1)
		row.Size = UDim2.fromScale(1, 0.075)
		row.Font = Enum.Font.GothamBold
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = if i == 1
			then Color3.fromHex("#FFD54F")
			elseif i == 2 then Color3.fromHex("#E0E0E0")
			elseif i == 3 then Color3.fromHex("#FFAB91")
			else Color3.new(1, 1, 1)
		row.Text = ""
		row.Parent = gui
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0.04, 0)
		padding.Parent = row
	end
	local loading = Instance.new("TextLabel")
	loading.Name = "Loading"
	loading.LayoutOrder = 11
	loading.BackgroundTransparency = 1
	loading.Size = UDim2.fromScale(1, 0.08)
	loading.Font = Enum.Font.GothamBold
	loading.TextScaled = true
	loading.TextColor3 = Color3.fromHex("#B0B0B0")
	loading.Text = "…"
	loading.Parent = gui
	leaderboardGui = gui
end

local function buildPlaza(map: Instance)
	local plaza = folder("Plaza", map)
	make({
		Name = "PlazaFloor",
		Size = Vector3.new(140, 1, 76),
		CFrame = CFrame.new(0, GROUND_Y - 0.4, 20),
		Color = Color3.fromHex("#F5EBDD"),
		Material = Enum.Material.Pavement,
		Parent = plaza,
	})
	make({
		Name = "PlazaRim",
		Size = Vector3.new(144, 0.8, 80),
		CFrame = CFrame.new(0, GROUND_Y - 0.5, 20),
		Color = Color3.fromHex("#FF6FB5"),
		Parent = plaza,
	})
	-- Caminho até os cercados
	make({
		Name = "PenPath",
		Size = Vector3.new(400, 1, 10),
		CFrame = CFrame.new(0, GROUND_Y - 0.42, 116),
		Color = Color3.fromHex("#E0C9A6"),
		Material = Enum.Material.Cobblestone,
		Parent = plaza,
	})
	make({
		Name = "PenPath",
		Size = Vector3.new(12, 1, 60),
		CFrame = CFrame.new(0, GROUND_Y - 0.41, 82),
		Color = Color3.fromHex("#E0C9A6"),
		Material = Enum.Material.Cobblestone,
		Parent = plaza,
	})

	makeSpawn(plaza, CFrame.new(0, GROUND_Y - 0.2, 30))

	-- Lojas viradas para o centro da praça
	buildStand(
		plaza,
		"FruitStand",
		Vector3.new(-36, 0, 14),
		Vector3.new(1, 0, 0),
		Color3.fromHex("#E53935"),
		"Iscas",
		"FruitStandPrompt"
	)
	buildStand(
		plaza,
		"RodStand",
		Vector3.new(36, 0, 14),
		Vector3.new(-1, 0, 0),
		Color3.fromHex("#1E88E5"),
		"Varas",
		"RodStandPrompt"
	)
	-- Varas expostas na loja (modelos voxel das 6 primeiras varas; cilindro colorido de reserva)
	local rodColors = { "#D7B98E", "#4FC3F7", "#37474F", "#FFC107", "#E040FB", "#FFF8E1" }
	for i, hex in rodColors do
		local z = 14 - 6 + i * 1.7
		local rod = Rods.List[i]
		local display = rod and buildRodDisplay(rod.Id)
		if display then
			display:PivotTo(CFrame.new(38.5, GROUND_Y + 1.2, z) * CFrame.Angles(0, 0, math.rad(12)))
			display.Parent = plaza
		else
			make({
				Name = "DisplayRod",
				Size = Vector3.new(0.25, 7, 0.25),
				CFrame = CFrame.new(38.5, GROUND_Y + 4.5, z) * CFrame.Angles(0, 0, math.rad(12)),
				Color = Color3.fromHex(hex),
				Material = if i >= 5 then Enum.Material.Neon else Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = plaza,
			})
		end
	end
	-- Frutas expostas na barraca de iscas (as 6 primeiras, com o mesmo modelo do anzol)
	for i = 1, math.min(6, #Fruits.List) do
		local fruit = Fruits.makePart(Fruits.List[i].Id)
		fruit.Name = "DisplayFruit"
		fruit.CFrame = CFrame.new(-36, GROUND_Y + 4, 14 - 5.6 + i * 1.6)
		fruit.Parent = plaza
	end

	-- Placar global de frente para a praça
	local boardPos = Vector3.new(0, 12, 60)
	local board = make({
		Name = "LeaderboardBoard",
		Size = Vector3.new(16, 18, 1),
		CFrame = CFrame.lookAt(boardPos, boardPos + Vector3.new(0, 0, -1)),
		Color = Color3.fromHex("#1E1B2E"),
		Parent = plaza,
	})
	for _, side in { -1, 1 } do
		vCylinder(plaza, "BoardPost", 0.8, 12, Vector3.new(side * 7, 0, 60), Color3.fromHex("#FFD54F"))
	end
	leaderboardSurface(board)

	-- Árvores e lanternas
	local rng = Random.new(42)
	for _, pos in
		{
			Vector3.new(-62, GROUND_Y, -10),
			Vector3.new(62, GROUND_Y, -10),
			Vector3.new(-62, GROUND_Y, 52),
			Vector3.new(62, GROUND_Y, 52),
			Vector3.new(-210, GROUND_Y, 116),
			Vector3.new(210, GROUND_Y, 116),
			Vector3.new(-120, GROUND_Y, 60),
			Vector3.new(120, GROUND_Y, 60),
		}
	do
		cherryTree(plaza, pos, rng)
	end
	for _, x in { -50, -20, 20, 50 } do
		lantern(plaza, Vector3.new(x, GROUND_Y, -14))
	end
end

---------------------------------------------------------------------
-- Vegetação voxel da ilha inicial: arbustos fofos, pinheiros e árvores redondas (verdes e de outono)
---------------------------------------------------------------------

local BUSH_GREENS = { Color3.fromHex("#3FA34D"), Color3.fromHex("#4CAF50"), Color3.fromHex("#66BB44") }
local FLOWER_COLORS = { Color3.fromHex("#B388FF"), Color3.fromHex("#FFD54F"), Color3.fromHex("#FF80AB") }
local TREE_GREENS = { Color3.fromHex("#43A047"), Color3.fromHex("#66BB6A"), Color3.fromHex("#7CB342") }
local AUTUMN = { Color3.fromHex("#FF7043"), Color3.fromHex("#FFA726"), Color3.fromHex("#E64A19") }

local function voxelBush(parent: Instance, base: Vector3, size: number, rng: Random)
	local s = size
	local function green(): Color3
		return BUSH_GREENS[rng:NextInteger(1, #BUSH_GREENS)]
	end
	cube(
		parent,
		"BushBase",
		Vector3.new(s * 1.3, 0.6, s * 1.3),
		base + Vector3.new(0, 0.3, 0),
		Color3.fromHex("#2E7D32")
	)
	cube(parent, "Bush", Vector3.new(s, s * 0.55, s), base + Vector3.new(0, s * 0.3, 0), green())
	cube(parent, "Bush", Vector3.new(s * 0.7, s * 0.35, s * 0.7), base + Vector3.new(0, s * 0.7, 0), green())
	for i = 1, 5 do
		local angle = i * 1.25 + rng:NextNumber(0, 0.6)
		local b = s * rng:NextNumber(0.35, 0.5)
		cube(
			parent,
			"Bush",
			Vector3.new(b, b * 0.8, b),
			base
				+ Vector3.new(
					math.cos(angle) * s * 0.4,
					s * rng:NextNumber(0.2, 0.55),
					math.sin(angle) * s * 0.4
				),
			green()
		)
	end
	if rng:NextNumber() < 0.6 then
		cube(
			parent,
			"Flower",
			Vector3.new(0.9, 0.9, 0.9),
			base + Vector3.new(s * 0.45, s * 0.5, s * 0.1),
			FLOWER_COLORS[rng:NextInteger(1, #FLOWER_COLORS)]
		)
	end
end

local function pineTree(parent: Instance, base: Vector3, rng: Random, scale: number?)
	local s = (scale or 1) * rng:NextNumber(0.85, 1.15)
	cube(
		parent,
		"Trunk",
		Vector3.new(2, 4, 2) * s,
		base + Vector3.new(0, 2 * s, 0),
		Color3.fromHex("#6D4C41"),
		nil,
		true
	)
	for i = 0, 3 do
		cube(
			parent,
			"PineLayer",
			Vector3.new(9 - i * 2, 2.6, 9 - i * 2) * s,
			base + Vector3.new(0, (4.6 + i * 2.4) * s, 0),
			if i % 2 == 0 then Color3.fromHex("#2E7D32") else Color3.fromHex("#388E3C")
		)
	end
	cube(
		parent,
		"PineTop",
		Vector3.new(1.6, 2, 1.6) * s,
		base + Vector3.new(0, 13.6 * s, 0),
		Color3.fromHex("#43A047")
	)
end

local function roundTree(parent: Instance, base: Vector3, rng: Random, colors: { Color3 })
	local height = rng:NextInteger(3, 4) * 2
	cube(
		parent,
		"Trunk",
		Vector3.new(2, height, 2),
		base + Vector3.new(0, height / 2, 0),
		Color3.fromHex("#6D4C41"),
		nil,
		true
	)
	blockCanopy(parent, base + Vector3.new(0, height + 2.5, 0), rng:NextNumber(7, 9), colors, rng)
end

-- Áreas da ilha inicial onde não pode ter planta (praça, cercados, caminhos)
local GREENERY_BLOCKED: { { number } } = {
	{ -82, 82, -26, 68 }, -- praça, lojas e placar
	{ -197, 197, 70, 164 }, -- cercados e caminho entre eles
	{ -12, 12, 50, 114 }, -- caminho praça -> cercados
}

local function greeneryFree(x: number, z: number, margin: number): boolean
	for _, r in GREENERY_BLOCKED do
		if x > r[1] - margin and x < r[2] + margin and z > r[3] - margin and z < r[4] + margin then
			return false
		end
	end
	return true
end

local function buildGreenery(map: Instance)
	local greenery = folder("Greenery", map)
	local rng = Random.new(2024)
	local inner = ISLAND_HALF - WALL_T - 5
	local backInner = ISLAND_BACK_Z - WALL_T - 5
	-- Fileira de arbustos encostada na muralha (laterais e fundo)
	for z = -12, backInner, 20 do
		for _, side in { -1, 1 } do
			voxelBush(
				greenery,
				Vector3.new(side * inner, GROUND_Y, z + rng:NextNumber(-3, 3)),
				rng:NextNumber(7, 9),
				rng
			)
		end
	end
	for x = -inner + 20, inner - 20, 20 do
		voxelBush(
			greenery,
			Vector3.new(x + rng:NextNumber(-3, 3), GROUND_Y, backInner),
			rng:NextNumber(7, 9),
			rng
		)
	end
	-- Bosques nos gramados livres: pinheiros, árvores redondas verdes e de outono, com arbustos entre elas
	local placed: { Vector3 } = {}
	local function farFromOthers(p: Vector3, distance: number): boolean
		for _, q in placed do
			if (p - q).Magnitude < distance then
				return false
			end
		end
		return true
	end
	local trees, bushes = 0, 0
	for _ = 1, 600 do
		if trees >= 46 and bushes >= 40 then
			break
		end
		local p = Vector3.new(
			rng:NextNumber(-inner + 10, inner - 10),
			GROUND_Y,
			rng:NextNumber(-14, backInner - 10)
		)
		local wantTree = trees < 46 and (bushes >= 40 or rng:NextNumber() < 0.55)
		local margin = if wantTree then 8 else 5
		if greeneryFree(p.X, p.Z, margin) and farFromOthers(p, if wantTree then 13 else 8) then
			table.insert(placed, p)
			if wantTree then
				trees += 1
				local roll = rng:NextNumber()
				if roll < 0.4 then
					pineTree(greenery, p, rng)
				elseif roll < 0.75 then
					roundTree(greenery, p, rng, TREE_GREENS)
				else
					roundTree(greenery, p, rng, AUTUMN)
				end
			else
				bushes += 1
				voxelBush(greenery, p, rng:NextNumber(5, 8), rng)
			end
		end
	end
	-- Arbustos dos dois lados da entrada da praça e do caminho para os cercados
	for _, x in { -14, 14 } do
		voxelBush(greenery, Vector3.new(x, GROUND_Y, 68), 5, rng)
	end
	for _, x in { -86, 86 } do
		voxelBush(greenery, Vector3.new(x, GROUND_Y, -16), 6, rng)
		voxelBush(greenery, Vector3.new(x, GROUND_Y, 56), 6, rng)
	end
end

---------------------------------------------------------------------
-- Muralha de pedra em volta da ilha (laterais e fundo), com ameias e torres
---------------------------------------------------------------------

local BANNER_COLORS = { "#E53935", "#1E88E5", "#43A047", "#FDD835", "#8E24AA", "#FB8C00" }

type WallStyle = { bottom: number, top: number, thick: number, chunk: number }

-- Muralha de tijolos estilo LEGO (usada na ilha e no mar): corpo creme em fiadas com pinos dos lados,
-- uma faixa azul logo acima do chão/água, acabamento amarelo e topo de arbusto com tufos.
local function brickWallRun(parent: Instance, from: Vector3, to: Vector3, style: WallStyle)
	local length = (to - from).Magnitude
	local dir = (to - from).Unit
	local alongX = math.abs(dir.X) > 0.5
	local function sized(along: number, height: number, thick: number): Vector3
		return if alongX then Vector3.new(along, height, thick) else Vector3.new(thick, height, along)
	end
	local chunks = math.ceil(length / style.chunk)
	local chunkLength = length / chunks
	local height = style.top - style.bottom
	local courses = math.max(3, math.floor(height / 6))
	local courseH = height / courses
	-- faixa azul: segunda fiada acima do chão (ou da água)
	local blue = 0
	while style.bottom + courseH * blue < 0 do
		blue += 1
	end
	blue += 1
	for c = 0, chunks - 1 do
		local mid = from + dir * ((c + 0.5) * chunkLength)
		for i = 0, courses - 1 do
			studSides(make({
				Name = "Wall",
				Size = sized(chunkLength, courseH, style.thick),
				CFrame = CFrame.new(mid.X, style.bottom + courseH * (i + 0.5), mid.Z),
				Color = if i == blue then BRICK_BLUE elseif i % 2 == 0 then BRICK else BRICK_DARK,
				CanQuery = false,
				Parent = parent,
			}))
		end
		studSides(make({
			Name = "WallTrim",
			Size = sized(chunkLength, 1.2, style.thick + 1.2),
			CFrame = CFrame.new(mid.X, style.top + 0.6, mid.Z),
			Color = BRICK_TRIM,
			CanQuery = false,
			Parent = parent,
		}))
		make({
			Name = "WallHedge",
			Size = sized(chunkLength, 2.4, style.thick - 0.4),
			CFrame = CFrame.new(mid.X, style.top + 2.4, mid.Z),
			Color = HEDGE,
			CanQuery = false,
			Parent = parent,
		})
	end
	-- Tufos de arbusto em cima do muro
	local count = math.floor(length / math.max(6, style.thick * 1.4))
	local rng = Random.new(math.floor(from.X * 3 + from.Z * 7))
	for i = 0, count - 1 do
		local p = from + dir * ((i + 0.5) * length / count)
		local s = style.thick * rng:NextNumber(0.55, 0.8)
		cube(
			parent,
			"WallTuft",
			Vector3.new(s, s * 0.7, s),
			Vector3.new(p.X, style.top + 3.6 + s * 0.2, p.Z),
			if rng:NextNumber() < 0.5 then HEDGE else HEDGE_LIGHT
		)
	end
end

-- Torre de tijolos: faixa azul com janela acesa, tampa amarela, copa de arbusto e duas bandeiras listradas.
local function brickTower(
	parent: Instance,
	position: Vector3,
	index: number,
	size: number,
	bottom: number,
	top: number
)
	local k = size / 12
	local levels = math.max(3, math.floor((top - bottom) / 8))
	local levelH = (top - bottom) / levels
	for i = 0, levels - 1 do
		studSides(
			cube(
				parent,
				"Tower",
				Vector3.new(size, levelH, size),
				Vector3.new(position.X, bottom + levelH * (i + 0.5), position.Z),
				if i % 2 == 0 then BRICK else BRICK_DARK,
				nil,
				true
			)
		)
	end
	local center = Vector3.new(position.X, top, position.Z)
	studSides(
		cube(
			parent,
			"TowerBand",
			Vector3.new(size + 0.6, 3 * k, size + 0.6),
			center - Vector3.new(0, 4 * k, 0),
			BRICK_BLUE
		)
	)
	local glow = Color3.fromHex("#FFE066")
	for _, s in { Vector3.new(size + 0.8, 1.8 * k, 2.4 * k), Vector3.new(2.4 * k, 1.8 * k, size + 0.8) } do
		local window =
			cube(parent, "TowerWindow", s, center - Vector3.new(0, 4 * k, 0), glow, Enum.Material.Neon)
		if s.X > s.Z then
			pointLight(window, Color3.fromHex("#FFB74D"), 30 * k, 1.6)
		end
	end
	studSides(
		cube(
			parent,
			"TowerCap",
			Vector3.new(size + 2, 1.4 * k, size + 2),
			center + Vector3.new(0, 0.7 * k, 0),
			BRICK_TRIM
		)
	)
	-- copa de arbusto em blocos
	local crownY = top + 1.4 * k
	cube(
		parent,
		"TowerBush",
		Vector3.new(size, 3 * k, size),
		Vector3.new(center.X, crownY + 1.5 * k, center.Z),
		HEDGE
	)
	for _, o in { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1) } do
		cube(
			parent,
			"TowerBush",
			Vector3.new(size * 0.5, 2.6 * k, size * 0.5),
			Vector3.new(center.X, crownY + 3.6 * k, center.Z) + o * size * 0.22,
			if (o.X + o.Z) == 0 then HEDGE_LIGHT else HEDGE
		)
	end
	-- duas bandeiras listradas nos cantos
	local flagColor = Color3.fromHex(BANNER_COLORS[(index - 1) % #BANNER_COLORS + 1])
	for _, sx in { -1, 1 } do
		local pole = Vector3.new(center.X + sx * size * 0.4, crownY, center.Z - size * 0.4)
		cube(
			parent,
			"FlagPole",
			Vector3.new(0.6 * k, 12 * k, 0.6 * k),
			pole + Vector3.new(0, 6 * k, 0),
			BRICK_BLUE
		)
		for stripe = 0, 2 do
			cube(
				parent,
				"Flag",
				Vector3.new(4.4 * k, 1 * k, 0.3 * k),
				pole + Vector3.new(sx * 2.5 * k, (10.8 - stripe) * k, 0),
				if stripe % 2 == 0 then flagColor else BRICK_TRIM
			)
		end
	end
end

local ISLAND_WALL: WallStyle = { bottom = GROUND_Y, top = GROUND_Y + WALL_H, thick = WALL_T, chunk = 500 }

local function buildWall(map: Instance)
	local wall = folder("Wall", map)
	local inset = ISLAND_HALF - WALL_T / 2
	local backZ = ISLAND_BACK_Z - WALL_T / 2
	local frontZ = Zones.ShoreZ + 6 -- termina na praia
	-- Laterais e fundo
	for _, side in { -1, 1 } do
		brickWallRun(
			wall,
			Vector3.new(side * inset, 0, frontZ),
			Vector3.new(side * inset, 0, backZ),
			ISLAND_WALL
		)
	end
	brickWallRun(wall, Vector3.new(-inset, 0, backZ), Vector3.new(inset, 0, backZ), ISLAND_WALL)
	-- Torres nos cantos, no meio de cada lado e na ponta da praia
	local towers = {
		Vector3.new(-inset, 0, backZ),
		Vector3.new(inset, 0, backZ),
		Vector3.new(0, 0, backZ),
		Vector3.new(-inset, 0, frontZ),
		Vector3.new(inset, 0, frontZ),
		Vector3.new(-inset, 0, (frontZ + backZ) / 2),
		Vector3.new(inset, 0, (frontZ + backZ) / 2),
		Vector3.new(-inset / 2, 0, backZ),
		Vector3.new(inset / 2, 0, backZ),
	}
	for i, position in towers do
		brickTower(wall, position, i, 12, GROUND_Y, GROUND_Y + WALL_H + 10)
	end
end

-- Muralha do mar: cerca o mar inteiro (laterais até depois da última ilha, fim do mar e atrás da ilha),
-- alta o bastante para esconder a borda do mundo. Cerca a água em volta da ilha e fecha o fim do canal
-- (a isca fica dentro do canal: CanalHalfWidth para os lados e SeaEndDistance para frente).
local SEA_WALL_H = 70 -- acima da água
local SEA_WALL_T = 10
local SEA_WALL_BOTTOM = -14 -- abaixo do fundo do mar
local SEA_WALL: WallStyle = { bottom = SEA_WALL_BOTTOM, top = SEA_WALL_H, thick = SEA_WALL_T, chunk = 500 }

local function buildSeaWall(map: Instance)
	local wall = folder("SeaWall", map)
	-- Em volta da ilha: laterais e fundo; na frente a muralha encosta no começo das margens do canal.
	-- No fim do canal, uma muralha de margem a margem fecha a água depois da Galáxia.
	local x = SEA_HALF
	local bankOuter = bankOuterX()
	local backZ = ISLAND_BACK_Z + 220 -- onde termina a água atrás da ilha
	local frontZ = Zones.ShoreZ - 4 -- começo das margens
	local endZ = Zones.DockTipZ - (Zones.SeaEndDistance + 120) -- fim da água, depois da Galáxia
	for _, side in { -1, 1 } do
		brickWallRun(wall, Vector3.new(side * x, 0, backZ), Vector3.new(side * x, 0, frontZ), SEA_WALL)
		brickWallRun(
			wall,
			Vector3.new(side * x, 0, frontZ),
			Vector3.new(side * bankOuter, 0, frontZ),
			SEA_WALL
		)
	end
	brickWallRun(wall, Vector3.new(-bankOuter, 0, endZ), Vector3.new(bankOuter, 0, endZ), SEA_WALL)
	brickWallRun(wall, Vector3.new(-x, 0, backZ), Vector3.new(x, 0, backZ), SEA_WALL)
	local index = 0
	local function tower(px: number, pz: number)
		index += 1
		brickTower(wall, Vector3.new(px, 0, pz), index, 24, SEA_WALL_BOTTOM, SEA_WALL_H + 20)
	end
	for _, side in { -1, 1 } do
		tower(side * x, backZ)
		tower(side * x, frontZ)
		tower(side * Zones.CanalHalfWidth * 0.5, endZ)
	end
	tower(0, backZ)
end

local function buildLighting()
	Lighting.ClockTime = 15
	Lighting.Brightness = 2.5
	Lighting.ColorShift_Top = Color3.fromRGB(56, 34, 8) -- sol quente
	Lighting.OutdoorAmbient = Color3.fromRGB(146, 142, 156)
	Lighting.Ambient = Color3.fromRGB(92, 88, 104)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.6
	for _, child in Lighting:GetChildren() do
		if child:IsA("Atmosphere") or child:IsA("BloomEffect") or child:IsA("ColorCorrectionEffect") then
			child:Destroy()
		end
	end
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(230, 225, 255)
	atmosphere.Decay = Color3.fromRGB(150, 180, 230)
	atmosphere.Glare = 0.3
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 24
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local color = Instance.new("ColorCorrectionEffect")
	color.Saturation = 0.03
	color.Contrast = 0.06
	color.TintColor = Color3.fromRGB(255, 249, 238)
	color.Parent = Lighting
end

---------------------------------------------------------------------
-- Mapa novo com as peças do frontend (Shared.Models.Map + Layout.luau)
---------------------------------------------------------------------

local MAP_MODELS = Shared:FindFirstChild("Models") and Shared.Models:FindFirstChild("Map")

-- Monta um modelo de Shared.Models.Map/<caminho> (nil e aviso se faltar ou der erro).
local function mapModel(path: string, params: { [string]: any }?): Model?
	local node: Instance? = MAP_MODELS
	for _, name in string.split(path, "/") do
		node = if node then node:FindFirstChild(name) else nil
	end
	if not node or not node:IsA("ModuleScript") then
		return nil
	end
	local ok, model = pcall(function()
		return (require :: any)(node).build(params)
	end)
	if not ok or typeof(model) ~= "Instance" or not model:IsA("Model") then
		warn("[MapService] Models.Map." .. path .. " falhou:", model)
		return nil
	end
	return model
end

-- Ancora o modelo (sem soldas), liga a colisão só onde Collide = true e põe a ORIGEM de montagem do
-- modelo em cf (os módulos são montados em volta de (0, 0, 0); o pivô deles é a PrimaryPart).
local function placeModel(model: Model, cf: CFrame, parent: Instance): Model
	for _, item in model:GetDescendants() do
		if item:IsA("WeldConstraint") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.Massless = false
			item.CanCollide = item:GetAttribute("Collide") == true
			item.CanQuery = false
			item.CanTouch = false
		end
	end
	model:PivotTo(cf * model:GetPivot())
	model.Parent = parent
	return model
end

local function yawCFrame(position: Vector3, yawDegrees: number?): CFrame
	return CFrame.new(position) * CFrame.Angles(0, math.rad(yawDegrees or 0), 0)
end

-- Loja do Layout: nome que o WorldController procura, placa, prompt e a vitrine na DisplayArea.
local function setupStand(model: Model, role: string)
	model.Name = role
	local counter = model:FindFirstChild("Counter", true)
	local sign = model:FindFirstChild("StandSign", true)
	if not (counter and counter:IsA("BasePart") and sign and sign:IsA("BasePart")) then
		warn("[MapService] Stand sem Counter/StandSign")
		return
	end
	local isRods = role == "RodStand"
	standExtras(counter, sign, if isRods then "Varas" else "Iscas", role .. "Prompt")
	local area = model:FindFirstChild("DisplayArea", true)
	if not (area and area:IsA("BasePart")) then
		return
	end
	area.Transparency = 1
	area.CanCollide = false
	local frame = area.CFrame
	local width = area.Size.X
	for i = 1, 6 do
		local offset = -width / 2 + (i - 0.5) * width / 6
		if isRods then
			local rod = Rods.List[i]
			local display = rod and buildRodDisplay(rod.Id)
			if display then
				display:PivotTo(
					frame * CFrame.new(offset, -area.Size.Y / 2, 0) * CFrame.Angles(math.rad(-10), 0, 0)
				)
				display.Parent = model
			end
		elseif Fruits.List[i] then
			local fruit = Fruits.makePart(Fruits.List[i].Id)
			fruit.Name = "DisplayFruit"
			fruit.CFrame = frame * CFrame.new(offset, 0, 0)
			fruit.Parent = model
		end
	end
end

-- Ilha do Layout. Devolve false se faltar uma peça essencial (aí o backend monta o mapa antigo).
local function buildLayoutIsland(map: Instance, layout: any): boolean
	local plaza = folder("Plaza", map)
	local island = folder("Island", map)
	local essentials = { IslandGround = false, Plaza = false, FruitStand = false, RodStand = false }
	for _, entry in layout.Island do
		local model = mapModel(entry.Model, entry.Params)
		if not model then
			continue
		end
		local inPlaza = entry.Role ~= nil or entry.Model == "Plaza" or entry.Model == "Leaderboard"
		placeModel(model, yawCFrame(entry.Position, entry.Yaw), if inPlaza then plaza else island)
		if entry.Role == "FruitStand" or entry.Role == "RodStand" then
			setupStand(model, entry.Role)
			essentials[entry.Role] = true
		elseif entry.Model == "Plaza" then
			local pad = model:FindFirstChild("SpawnPad", true)
			if pad and pad:IsA("BasePart") then
				local top = pad.CFrame * CFrame.new(0, pad.Size.Y / 2, 0)
				makeSpawn(plaza, top * CFrame.new(0, -0.5, 0), true)
				essentials.Plaza = true
			end
		elseif entry.Model == "Leaderboard" then
			local board = model:FindFirstChild("Board", true)
			if board and board:IsA("BasePart") then
				board.Name = "LeaderboardBoard"
				leaderboardSurface(board)
			end
		elseif entry.Model == "IslandGround" then
			essentials.IslandGround = true
		end
	end
	for name, ok in essentials do
		if not ok then
			warn("[MapService] Layout sem a peça essencial " .. name .. ": usando o mapa antigo")
			return false
		end
	end
	return true
end

-- Vila numa margem: 3 casas viradas para o canal e um píer descendo até a água.
local function layoutVillage(parent: Instance, zone: Zones.Zone, side: number, z: number, rng: Random)
	local C = Zones.CanalHalfWidth
	local faceCanal = if side > 0 then 90 else -90 -- a frente (-Z) dos modelos vira para o canal
	for i = -1, 1 do
		local house = mapModel("House", { Theme = zone.Id })
		if house then
			local x = side * (C + 44 + (if i == 0 then 8 else 0))
			local position = Vector3.new(x, BANK_TOP, z + i * 22 + rng:NextInteger(-2, 2))
			placeModel(house, yawCFrame(position, faceCanal), parent)
		end
	end
	local pier = mapModel("Pier")
	if pier then
		placeModel(pier, yawCFrame(Vector3.new(side * (C - 2), Zones.WaterLevel, z + 30), faceCanal), parent)
	end
end

-- Placa do portal: nome e força da área (texto preenchido pelo WorldController).
local function gateSign(sign: BasePart, zone: Zones.Zone)
	local label = surfaceLabel(sign, Enum.NormalId.Back, zone.Id, zone.ThemeColor, "ZoneSignGui")
	local gui = label.Parent :: SurfaceGui
	gui.PixelsPerStud = 12
	gui.MaxDistance = 2500
	gui:SetAttribute("ZoneNameKey", zone.NameKey)
	gui:SetAttribute("MinDistance", zone.MinDistance)
	gui:SetAttribute("RequiredStrength", Training.required(zone))
end

-- Canal com as margens, marcos, vilas, portais e o fim do canal do frontend.
local function buildLayoutCanal(map: Instance, layout: any)
	local sea = folder("Sea", map)
	local C = Zones.CanalHalfWidth
	local rng = Random.new(99)
	local seaEnd = Zones.DockTipZ - (Zones.SeaEndDistance + 120)

	-- Sem água do Terrain: o visual é o mar voxel do cliente (Visual/VoxelSea, ligado pelo WorldController).
	-- Uma superfície invisível na altura da água marca o canal para a isca boiar (atributo IsWater).
	Workspace.Terrain:Clear()
	local waterFront = Zones.ShoreZ + 2
	local length = waterFront - seaEnd
	local chunks = math.ceil(length / 1000)
	for i = 0, chunks - 1 do
		local z0 = waterFront - i * length / chunks
		local surface = make({
			Name = "WaterSurface",
			Size = Vector3.new(C * 2, 1, length / chunks),
			CFrame = CFrame.new(0, Zones.WaterLevel - 0.5, z0 - length / chunks / 2),
			Transparency = 1,
			CanCollide = false,
			CanQuery = true,
			Parent = sea,
		})
		surface:SetAttribute("IsWater", true)
	end

	local segmentLength = layout.BankSegmentLength or 100
	local gap = layout.LandmarkGap or 150
	for _, zone in Zones.List do
		local zStart = Zones.DockTipZ - zone.MinDistance
		local zEnd = if zone.Order == #Zones.List
			then seaEnd
			else Zones.DockTipZ - math.min(zone.MaxDistance, Zones.SeaEndDistance + 100)
		local zoneLength = zStart - zEnd
		local banks = folder("Bank_" .. zone.Id, sea)

		-- Margens em trechos contíguos (sem folga entre um trecho e outro, nem entre áreas)
		local count = math.max(1, math.ceil(zoneLength / segmentLength))
		local piece = zoneLength / count
		for k = 0, count - 1 do
			local zMid = zStart - piece * (k + 0.5)
			for _, side in { -1, 1 } do
				local bank = mapModel("Bank/" .. zone.Id, { Length = piece, Side = side })
				if bank then
					placeModel(bank, CFrame.new(side * C, Zones.WaterLevel, zMid), banks)
				end
			end
		end

		-- Marcos e vilas no patamar, alternando de lado
		local spots = math.max(1, math.floor(zoneLength / gap + 0.5))
		for k = 1, spots do
			local z = zStart - zoneLength * (k - 0.5) / spots
			for _, side in { -1, 1 } do
				local zSpot = z + side * 18 + rng:NextInteger(-8, 8)
				if (k + (if side > 0 then 1 else 0)) % 2 == 0 and zone.Id ~= "sky" then
					layoutVillage(banks, zone, side, zSpot, rng)
				else
					local landmark = mapModel("Landmark/" .. zone.Id)
					if landmark then
						-- a frente do marco é -X: no lado esquerdo do canal ele gira 180°
						local position = Vector3.new(side * (C + 63), BANK_TOP, zSpot)
						placeModel(landmark, yawCFrame(position, if side < 0 then 180 else 0), banks)
					end
				end
			end
		end

		-- Portal no começo de cada área (a primeira começa na doca) e boias de margem a margem
		if zone.MinDistance > 0 then
			local gate = mapModel("ZoneGate", { Width = C * 2, ThemeColor = zone.ThemeColor })
			if gate then
				placeModel(gate, CFrame.new(0, Zones.WaterLevel, zStart - 6), sea)
				local sign = gate:FindFirstChild("ZoneSign", true)
				if sign and sign:IsA("BasePart") then
					gateSign(sign, zone)
				end
			else
				zoneGate(sea, zone, zStart - 6)
			end
			local span = C - 6
			for k = 0, 6 do
				buoy(sea, Vector3.new(-span + 2 * span * k / 6, Zones.WaterLevel, zStart), zone.ThemeColor)
			end
		end
		fillSea(sea, zone, rng)
	end

	local canalEnd = mapModel("CanalEnd", { Width = C * 2 })
	if canalEnd then
		placeModel(canalEnd, CFrame.new(0, Zones.WaterLevel, seaEnd), sea)
	end
	for i = 1, 12 do
		cloud(sea, Vector3.new(rng:NextInteger(-200, 200), rng:NextInteger(90, 140), -150 - i * 60), rng)
	end

	-- Paredes invisíveis: na ponta da doca (ninguém cai no mar) e nas beiras do canal
	local edges = folder("Edges", map)
	invisibleWall(edges, Vector3.new(C * 2 + 4, 200, 2), Vector3.new(0, 100, Zones.DockTipZ - 1))
	local wallLength = Zones.DockTipZ - seaEnd
	for _, side in { -1, 1 } do
		invisibleWall(
			edges,
			Vector3.new(2, 200, wallLength),
			Vector3.new(side * (C + 1), 100, Zones.DockTipZ - wallLength / 2)
		)
	end
end

---------------------------------------------------------------------
-- Lagos de treino (um na frente de cada cercado; Shared.Training)
---------------------------------------------------------------------

local POND_DEPTH = 16 -- área do lago na frente do cercado: 40 x 16 studs

-- Lago provisório (até chegar Models.Map.TrainingPond): bacia ao lado do portão e plataforma de madeira.
local function placeholderPond(level: number): Model
	local model = Instance.new("Model")
	model.Name = "TrainingPond"
	local t = math.clamp((level - 1) / 13, 0, 1)
	local water = Color3.fromHex("#6B7A3A"):Lerp(Color3.fromHex("#2FC4E8"), t) -- sujo → cristalino
	local rim = Color3.fromHex("#7A6A55"):Lerp(Color3.fromHex("#F2EBDC"), t)
	local function block(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = cf
		part.Color = color
		part.Material = material or Enum.Material.Plastic
		part.TopSurface = Enum.SurfaceType.Studs
		part.Parent = model
		return part
	end
	-- bacia à direita do portão (o portão do cercado fica em X -5.5..5.5)
	block("Rim", Vector3.new(12, 1, 8), CFrame.new(16, 0.5, 4), rim)
	local basin =
		block("Water", Vector3.new(10, 0.4, 6), CFrame.new(16, 0.85, 4), water, Enum.Material.SmoothPlastic)
	basin.TopSurface = Enum.SurfaceType.Smooth
	local pad = block("TrainPad", Vector3.new(4, 0.6, 6), CFrame.new(8, 0.3, 4), Color3.fromHex("#A0754F"))
	pad:SetAttribute("Collide", true)
	local fish = block("FishPoint", Vector3.new(1, 1, 1), CFrame.new(17, 1.1, 4), water)
	fish.Transparency = 1
	local sign = block("PondSign", Vector3.new(4, 2, 0.4), CFrame.new(8, 2.6, 0.8), Color3.fromHex("#5D4037"))
	sign.TopSurface = Enum.SurfaceType.Smooth
	block("PondSignPost", Vector3.new(0.4, 1.6, 0.4), CFrame.new(8, 0.8, 0.8), Color3.fromHex("#5D4037"))
	model.PrimaryPart = pad
	return model
end

-- Lagos em malhas (Map/LagoBuilder); nil = ainda não conferiu se as malhas estão no lugar.
local newPonds: boolean? = nil

local function buildPond(index: number, level: number)
	local origin = pondOrigins[index]
	local parent = pondsFolder
	if not origin or not parent then
		return
	end
	local old = ponds[index]
	if old then
		old:Destroy()
	end
	if newPonds == nil then
		newPonds = LagoBuilder.available()
	end
	local model = if newPonds then LagoBuilder.build(level) else mapModel("TrainingPond", { Level = level })
	local valid = model ~= nil
		and model:FindFirstChild("TrainPad", true) ~= nil
		and model:FindFirstChild("FishPoint", true) ~= nil
		and model:FindFirstChild("PondSign", true) ~= nil
	if not valid then
		if model then
			warn("[MapService] TrainingPond sem TrainPad/FishPoint/PondSign, usando o lago provisório")
			model:Destroy()
		end
		model = placeholderPond(level)
	end
	local pond = model :: Model
	pond.Name = "Pond_" .. index
	pond:SetAttribute("PenIndex", index)
	pond:SetAttribute("Level", level)
	placeModel(pond, origin, parent)
	local pad = pond:FindFirstChild("TrainPad", true) :: BasePart
	pad.CanQuery = true -- o servidor confere quem está em cima
	local sign = pond:FindFirstChild("PondSign", true) :: BasePart
	surfaceLabel(sign, Enum.NormalId.Front, "", Color3.new(1, 1, 1), "PondSignGui")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TrainPrompt"
	prompt.ActionText = "Upgrade"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = sign
	ponds[index] = pond
end

-- Um lago na frente de cada cercado (nível 1 até o dono entrar).
local function buildPonds(map: Instance)
	pondsFolder = folder("Ponds", map)
	for _, pen in penFolders do
		local index = pen:GetAttribute("PenIndex") :: number
		local center = pen:GetPivot().Position
		local x, z = center.X, PEN_ZS[if index > #PEN_XS then 2 else 1]
		pondOrigins[index] = CFrame.new(x, GROUND_Y, z - PEN_SIZE.Y / 2 - POND_DEPTH / 2)
		buildPond(index, 1)
	end
end

---------------------------------------------------------------------
-- Vila inicial em malhas (Map/VilaBuilder; cena em tools/blender/map_vila.py)
---------------------------------------------------------------------

-- Peça do jogo presa a um modelo da vila, em coordenadas do próprio modelo.
local function vilaPart(model: Model, name: string, size: Vector3, position: Vector3, color: Color3?): Part
	return make({
		Name = name,
		Size = size,
		CFrame = model:GetPivot() * CFrame.new(position),
		Color = color or Color3.new(1, 1, 1),
		Material = Enum.Material.SmoothPlastic,
		Transparency = if color then 0 else 1,
		CanCollide = false,
		CanQuery = false,
		Parent = model,
	})
end

local function vilaStand(model: Model, role: string, color: Color3)
	model.Name = role
	local counter = vilaPart(model, "Counter", Vector3.new(13, 3.4, 2.8), Vector3.new(0, 1.7, -2.55))
	local sign = vilaPart(model, "StandSign", Vector3.new(8.6, 2.1, 0.2), Vector3.new(0, 9.75, -6.12), color)
	standExtras(counter, sign, if role == "RodStand" then "Varas" else "Iscas", role .. "Prompt")
end

-- Chão que segura o jogador, encostas até a margem do canal e barreiras nas bordas.
local function vilaTerrain(parent: Instance)
	local grass, dirt = Color3.fromHex("#4F9C38"), Color3.fromHex("#8C8274")
	local sand = Color3.fromHex("#E3CB92")
	local function slab(
		x0: number,
		x1: number,
		z0: number,
		z1: number,
		top: number,
		bottom: number,
		color: Color3?
	)
		make({
			Transparency = if color then nil else 1,
			Name = "VilaGround",
			Size = Vector3.new(math.abs(x1 - x0), top - bottom, math.abs(z1 - z0)),
			CFrame = CFrame.new((x0 + x1) / 2, (top + bottom) / 2, (z0 + z1) / 2),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			CanQuery = false,
			Parent = parent,
		})
	end
	-- embaixo do chão em malha; o que segura o jogador é invisível, na altura do caminho de pedra
	slab(-200, 200, -37, 176, 0.2, -4, grass)
	slab(-80, 80, -62, -37, 0.2, -11, sand)
	slab(-200, 200, -44, 176, 0.47, -1, nil)
	slab(-80, 80, -62, -44, 0.3, -1, nil)
	for _, s in { -1, 1 } do
		-- mesmo perfil da margem Sakura em Z = -92: areia, patamar e morros
		slab(s * 60, s * 74, -92, -50, 1.5, -11, sand)
		slab(s * 74, s * 172, -92, -54, 4.7, -11, dirt)
		slab(s * 73.5, s * 172.5, -92, -54, 5.9, 4.7, grass)
		for i, hill in { { 172, 192, 22.9 }, { 192, 213, 39.9 }, { 213, 238, 58.9 } } do
			slab(s * hill[1], s * hill[2], -92, -56 + i, hill[3] - 1.4, -11, dirt)
			slab(s * (hill[1] - 0.5), s * (hill[2] + 0.5), -92, -56 + i, hill[3], hill[3] - 1.4, grass)
		end
		invisibleWall(parent, Vector3.new(4, 120, 118), Vector3.new(s * 101, 60, -4))
		invisibleWall(parent, Vector3.new(100, 120, 4), Vector3.new(s * 149, 60, 49))
		invisibleWall(parent, Vector3.new(4, 120, 130), Vector3.new(s * 197, 60, 112))
		invisibleWall(parent, Vector3.new(42, 120, 4), Vector3.new(s * 82, 60, -52.5))
	end
	invisibleWall(parent, Vector3.new(400, 120, 4), Vector3.new(0, 60, 169))
end

local function buildVila(map: Instance)
	local plaza, island = folder("Plaza", map), folder("Island", map)
	vilaTerrain(island)
	VilaBuilder.build(island, function(name, model)
		if name == "BarracaFrutas" then
			vilaStand(model, "FruitStand", Color3.fromHex("#D8443C"))
			model.Parent = plaza
		elseif name == "BarracaVaras" then
			vilaStand(model, "RodStand", Color3.fromHex("#22609E"))
			model.Parent = plaza
		elseif name == "Placar" then
			local board = vilaPart(
				model,
				"LeaderboardBoard",
				Vector3.new(16, 18, 1),
				Vector3.new(0, 12.2, -0.5),
				Color3.fromHex("#153341")
			)
			leaderboardSurface(board)
			model.Parent = plaza
		elseif name == "Doca" then
			local width = Zones.CanalHalfWidth * 2
			local deck = vilaPart(model, "Deck", Vector3.new(width, 1, 40), Vector3.new(0, 1, 0))
			deck.CanCollide = true
			local line = vilaPart(
				model,
				"CastLine",
				Vector3.new(width - 3, 0.12, 1.4),
				Vector3.new(0, 1.6, -14),
				Color3.fromHex("#FFC93C")
			)
			line.Material = Enum.Material.Neon
			model.Parent = folder("Docks", map)
		end
	end)
	makeSpawn(plaza, CFrame.new(0, 0, 10), true)
end

local function buildLayoutMap(map: Instance, layout: any): boolean
	useVila = VilaBuilder.available()
	if useVila then
		buildVila(map)
	elseif not buildLayoutIsland(map, layout) then
		return false
	end
	buildPens(map)
	buildPonds(map)
	if not useVila then
		local docks = folder("Docks", map)
		local dock = mapModel("Dock", { Width = Zones.CanalHalfWidth * 2 })
		if dock then
			placeModel(dock, CFrame.new(0, Zones.WaterLevel, (Zones.DockStartZ + Zones.DockTipZ) / 2), docks)
		end
	end
	buildLayoutCanal(map, layout)
	map:SetAttribute("VoxelSea", true) -- o cliente liga o mar voxel (Visual/VoxelSea)
	return true
end

local function loadLayout(): any?
	local module = MAP_MODELS and MAP_MODELS:FindFirstChild("Layout")
	if not module or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, layout = pcall(require, module)
	if not ok or type(layout) ~= "table" or type(layout.Island) ~= "table" then
		warn("[MapService] Models.Map.Layout inválido, usando o mapa antigo:", layout)
		return nil
	end
	return layout
end

local function buildMap(): Instance
	local map = Instance.new("Model")
	map.Name = "Map"

	-- Mapa novo do frontend (Layout + peças); se faltar algo essencial, o mapa antigo abaixo é a reserva
	local layout = loadLayout()
	if layout then
		if buildLayoutMap(map, layout) then
			return map
		end
		map:ClearAllChildren()
	end

	local minZ, maxZ = -30, 220
	local ground = folder("Island", map)
	-- Chão de blocos de grama (dois tons em xadrez com variação), como um mundo voxel
	local tile = 10
	local greens = { Color3.fromHex("#8BD46E"), Color3.fromHex("#82CC66"), Color3.fromHex("#93DA76") }
	local rng = Random.new(7)
	for x = -ISLAND_HALF + tile / 2, ISLAND_HALF - tile / 2, tile do
		for z = minZ + tile / 2, maxZ + tile / 2, tile do
			local index = ((math.floor(x / tile) + math.floor(z / tile)) % 2) + 1
			if rng:NextNumber() < 0.15 then
				index = 3
			end
			make({
				Name = "Grass",
				Size = Vector3.new(tile, 2, tile),
				CFrame = CFrame.new(x, GROUND_Y - 1, z),
				Color = greens[index],
				Material = Enum.Material.SmoothPlastic,
				Parent = ground,
			})
		end
	end
	-- Penhascos em degraus nas laterais e atrás da ilha (terra + pedra descendo até o mar)
	local dirt = Color3.fromHex("#8D6E63")
	local stone = Color3.fromHex("#9E9E9E")
	local cliffDepth = 14
	local function cliff(size: Vector3, position: Vector3, color: Color3)
		make({
			Name = "Cliff",
			Size = size,
			CFrame = CFrame.new(position),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			CanQuery = false,
			Parent = ground,
		})
	end
	local islandLength = maxZ + tile - Zones.ShoreZ
	local centerZ = (maxZ + tile + Zones.ShoreZ) / 2
	for _, side in { -1, 1 } do
		cliff(
			Vector3.new(4, cliffDepth, islandLength),
			Vector3.new(side * (ISLAND_HALF + 2), GROUND_Y - cliffDepth / 2, centerZ),
			dirt
		)
		cliff(
			Vector3.new(6, cliffDepth - 4, islandLength),
			Vector3.new(side * (ISLAND_HALF + 7), GROUND_Y - 4 - (cliffDepth - 4) / 2, centerZ),
			stone
		)
	end
	cliff(
		Vector3.new(ISLAND_HALF * 2 + 8, cliffDepth, 4),
		Vector3.new(0, GROUND_Y - cliffDepth / 2, maxZ + tile + 2),
		dirt
	)
	cliff(
		Vector3.new(ISLAND_HALF * 2 + 20, cliffDepth - 4, 6),
		Vector3.new(0, GROUND_Y - 4 - (cliffDepth - 4) / 2, maxZ + tile + 7),
		stone
	)
	-- (o mar em volta da ilha é água do Terrain, criada em buildSea)
	buildWall(map)
	local edges = folder("Edges", map)
	invisibleWall(
		edges,
		Vector3.new(2, 160, maxZ - Zones.ShoreZ),
		Vector3.new(-260, 80, (maxZ + Zones.ShoreZ) / 2)
	)
	invisibleWall(
		edges,
		Vector3.new(2, 160, maxZ - Zones.ShoreZ),
		Vector3.new(260, 80, (maxZ + Zones.ShoreZ) / 2)
	)
	invisibleWall(edges, Vector3.new(520, 160, 2), Vector3.new(0, 80, maxZ))

	buildPlaza(map)
	buildPens(map)
	buildGreenery(map)
	buildBeachAndDocks(map)
	buildSea(map)
	buildSeaWall(map)
	return map
end

function MapService:GetCastSpots(): { Vector3 }
	return castSpots
end

function MapService:GetPond(index: number): Model?
	return ponds[index]
end

-- Troca o visual do lago para o nível do dono.
function MapService:SetPondLevel(index: number, level: number)
	local pond = ponds[index]
	if pond and pond:GetAttribute("Level") ~= level then
		buildPond(index, level)
	end
end

function MapService:GetPens(): { Model }
	return penFolders
end

function MapService:GetLeaderboardGui(): SurfaceGui?
	return leaderboardGui
end

function MapService:Init()
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	-- Sempre gera o mapa novo (o layout depende do código)
	local existing = Workspace:FindFirstChild("Map")
	if existing then
		existing:Destroy()
	end
	local map = buildMap()
	map.Parent = Workspace
	buildLighting()
	for _, name in { "Eggs", "Projectiles", "Followers" } do
		if not Workspace:FindFirstChild(name) then
			folder(name, Workspace)
		end
	end
end

return MapService
