--!strict
-- Barraca de loja voxel para a praça (frutas/vermelha ou varas/azul via params.Stripe).
-- Pivô no centro da base no chão (y = 0), frente virada para -Z.
-- Peças obrigatórias:
--   "Counter" (balcão com Collide = true; backend coloca o ProximityPrompt)
--   "StandSign" (placa frontal com face -Z lisa, sem pinos; backend coloca o texto)
--   "DisplayArea" (Part invisível onde o backend expõe frutas/varas)
-- Limite <= 150 peças.

local Stand = {}

export type Params = {
	Stripe: Color3?,
}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
	Transparency: number?,
}

local WOOD_DECK = Color3.fromHex("#C79663")
local WOOD_STEP = Color3.fromHex("#A67346")
local WOOD_BODY = Color3.fromHex("#8D5B3E")
local WOOD_DARK = Color3.fromHex("#5D4037")
local WOOD_TOP = Color3.fromHex("#FFF8EE")
local WHITE = Color3.fromHex("#FFFFFF")
local GOLD_ACCENT = Color3.fromHex("#FFD54F")
local LANTERN_GLOW = Color3.fromHex("#FFE082")
local DARK_IRON = Color3.fromHex("#3E2723")

local function addPart(model: Model, root: BasePart?, spec: BlockSpec): Part
	local part = Instance.new("Part")
	part.Name = spec.Name
	part.Size = spec.Size
	part.CFrame = spec.CFrame
	part.Color = spec.Color
	part.Transparency = spec.Transparency or 0
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true

	local mat = spec.Material or Enum.Material.Plastic
	part.Material = mat
	if mat == Enum.Material.Plastic and not spec.Smooth and (spec.Transparency or 0) == 0 then
		part.TopSurface = Enum.SurfaceType.Studs
		part.BottomSurface = Enum.SurfaceType.Inlet
	else
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	end
	part.FrontSurface = Enum.SurfaceType.Smooth
	part.BackSurface = Enum.SurfaceType.Smooth
	part.LeftSurface = Enum.SurfaceType.Smooth
	part.RightSurface = Enum.SurfaceType.Smooth

	if spec.Collide then
		part:SetAttribute("Collide", true)
	end

	part.Parent = model
	if root then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	return part
end

function Stand.build(params: Params?): Model
	local stripe = if params and typeof(params.Stripe) == "Color3"
		then params.Stripe
		else Color3.fromHex("#E53935")

	local model = Instance.new("Model")
	model.Name = "Stand"

	local deck = addPart(model, nil, {
		Name = "StandDeck",
		Size = Vector3.new(20.0, 0.8, 14.0),
		CFrame = CFrame.new(0, 0.4, 0),
		Color = WOOD_DECK,
		Collide = true,
	})
	model.PrimaryPart = deck

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?,
		transparency: number?
	)
		addPart(model, deck, {
			Name = name,
			Size = size,
			CFrame = cf,
			Color = color,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
			Transparency = transparency,
		})
	end

	-- Degrau frontal (-Z)
	box("FrontStep", CFrame.new(0, 0.3, -7.8), Vector3.new(16.0, 0.6, 2.0), WOOD_STEP, nil, false, true)

	-- Peça obrigatória: Counter (balcão de atendimento) + painel decorativo e tampo creme
	box("Counter", CFrame.new(0, 2.5, -4.0), Vector3.new(17.0, 3.4, 3.2), WOOD_BODY, nil, false, true)
	box("CounterPanel", CFrame.new(0, 2.5, -5.7), Vector3.new(14.8, 2.2, 0.4), WOOD_STEP, nil, false, false)
	box("CounterTrim", CFrame.new(0, 2.5, -5.82), Vector3.new(13.2, 0.5, 0.3), stripe, nil, true, false)
	box("CounterTop", CFrame.new(0, 4.45, -4.0), Vector3.new(18.2, 0.55, 4.0), WOOD_TOP, nil, false, true)

	-- Peça obrigatória: DisplayArea (invisível, sobre e atrás do balcão para expor varas/frutas)
	box("DisplayArea", CFrame.new(0, 6.2, -1.6), Vector3.new(14.0, 4.2, 5.4), WHITE, nil, true, false, 1)

	-- Parede baixa traseira + prateleira expositora atrás
	box("BackWall", CFrame.new(0, 2.8, 5.2), Vector3.new(17.0, 4.0, 1.0), WOOD_BODY, nil, false, true)
	box("BackShelf", CFrame.new(0, 5.1, 4.6), Vector3.new(16.4, 0.5, 2.2), WOOD_TOP, nil, false, true)

	-- 4 Pilares de madeira + travessas superiores
	for _, px in { -8.2, 8.2 } do
		for _, pz in { -4.6, 4.8 } do
			box("Post", CFrame.new(px, 5.8, pz), Vector3.new(1.3, 10.8, 1.3), WOOD_DARK, nil, false, true)
		end
		box("SideBeam", CFrame.new(px, 10.6, 0.1), Vector3.new(1.0, 0.9, 10.4), WOOD_DARK, nil, false, false)
	end
	box("FrontBeam", CFrame.new(0, 10.6, -4.6), Vector3.new(17.6, 0.9, 1.0), WOOD_DARK, nil, false, false)
	box("BackBeam", CFrame.new(0, 10.6, 4.8), Vector3.new(17.6, 0.9, 1.0), WOOD_DARK, nil, false, false)

	-- Toldo listrado inclinado em 6 faixas + babado frontal (-Z)
	for i = 0, 5 do
		local col = if i % 2 == 0 then stripe else WHITE
		local ax = -7.5 + i * 3.0
		box(
			"AwningStripe",
			CFrame.new(ax, 11.4, -0.4) * CFrame.Angles(math.rad(-8), 0, 0),
			Vector3.new(3.0, 1.0, 14.6),
			col,
			nil,
			false,
			true
		)
		box("AwningValance", CFrame.new(ax, 9.95, -7.2), Vector3.new(2.8, 1.5, 0.7), col, nil, false, false)
	end

	-- Moldura + Peça obrigatória StandSign (face -Z lisa, sem pinos!)
	box("SignFrame", CFrame.new(0, 13.8, -5.0), Vector3.new(13.4, 3.8, 1.0), WOOD_DARK, nil, false, false)
	box("SignTopTrim", CFrame.new(0, 15.9, -5.0), Vector3.new(10.0, 0.7, 1.2), GOLD_ACCENT, nil, false, false)
	box(
		"StandSign",
		CFrame.new(0, 13.8, -5.65),
		Vector3.new(12.0, 2.8, 0.4),
		stripe,
		Enum.Material.Plastic,
		true,
		false
	)

	-- 2 Lanternas frontais + caixotes laterais
	for _, sx in { -1, 1 } do
		box(
			"LanternHook",
			CFrame.new(sx * 8.2, 10.0, -5.4),
			Vector3.new(0.5, 0.5, 1.2),
			DARK_IRON,
			nil,
			false
		)
		box(
			"StandLantern",
			CFrame.new(sx * 8.2, 8.9, -5.8),
			Vector3.new(1.3, 1.5, 1.3),
			LANTERN_GLOW,
			Enum.Material.Neon,
			true
		)
		box("Crate", CFrame.new(sx * 7.0, 1.9, 2.2), Vector3.new(2.8, 2.2, 2.8), WOOD_STEP, nil, false, true)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Stand
