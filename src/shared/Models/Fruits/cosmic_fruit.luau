--!strict
-- Modelo LEGO/voxel da Fruta Cósmica (raridade máxima: núcleo índigo + anel orbital Neon + estrelinhas).
-- Pivô no centro da fruta (0, 0, 0), ~1 stud de núcleo. PrimaryPart = "Body".
-- Total: 12 peças (limite: 12). Plastic com pinos + Neon para o brilho galáctico.

local CosmicFruit = {}

local COLOR_CORE = Color3.fromHex("#311B92")
local COLOR_MID = Color3.fromHex("#4527A0")
local COLOR_CAP = Color3.fromHex("#5E35B1")
local COLOR_NEON_MAGENTA = Color3.fromHex("#E040FB")
local COLOR_NEON_ORCHID = Color3.fromHex("#EA80FC")
local COLOR_NEON_CYAN = Color3.fromHex("#00E5FF")
local COLOR_STAR_GOLD = Color3.fromHex("#FFF59D")
local COLOR_STAR_ICE = Color3.fromHex("#80D8FF")

local function addBlock(
	parent: Model,
	primary: BasePart?,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	isNeon: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	if isNeon then
		part.Material = Enum.Material.Neon
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	else
		part.Material = Enum.Material.Plastic
		part.TopSurface = Enum.SurfaceType.Studs
		part.BottomSurface = Enum.SurfaceType.Inlet
	end
	part.FrontSurface = Enum.SurfaceType.Smooth
	part.BackSurface = Enum.SurfaceType.Smooth
	part.LeftSurface = Enum.SurfaceType.Smooth
	part.RightSurface = Enum.SurfaceType.Smooth
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.Parent = parent

	if primary then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = primary
		weld.Part1 = part
		weld.Parent = part
	end

	return part
end

function CosmicFruit.build(params: { [string]: any }?): Model
	local opts = params or {}
	local coreCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_CORE
	local midCol = if typeof(opts.Color) == "Color3"
		then coreCol:Lerp(Color3.new(1, 1, 1), 0.14)
		else COLOR_MID
	local capCol = if typeof(opts.Color) == "Color3"
		then coreCol:Lerp(Color3.new(1, 1, 1), 0.25)
		else COLOR_CAP

	local model = Instance.new("Model")
	model.Name = "cosmic_fruit"

	-- Núcleo galáctico arredondado (4 peças Plastic) + faixas de nebulosa (2 peças Neon)
	local body = addBlock(model, nil, "Body", Vector3.new(0.74, 0.74, 0.74), CFrame.new(0, 0, 0), coreCol)
	addBlock(model, body, "CoreCrossX", Vector3.new(0.88, 0.48, 0.48), CFrame.new(0, 0, 0), midCol)
	addBlock(model, body, "CoreCrossZ", Vector3.new(0.48, 0.48, 0.88), CFrame.new(0, 0, 0), midCol)
	addBlock(model, body, "CoreCapY", Vector3.new(0.48, 0.88, 0.48), CFrame.new(0, 0, 0), capCol)
	addBlock(
		model,
		body,
		"NebulaX",
		Vector3.new(0.91, 0.10, 0.52),
		CFrame.new(0, 0, 0),
		COLOR_NEON_MAGENTA,
		true
	)
	addBlock(
		model,
		body,
		"NebulaZ",
		Vector3.new(0.52, 0.10, 0.91),
		CFrame.new(0, 0, 0),
		COLOR_NEON_CYAN,
		true
	)

	-- Anel orbital vazado inclinado ao redor da fruta (4 barras Neon)
	local ringTilt = CFrame.Angles(math.rad(20), 0, math.rad(-16))
	addBlock(
		model,
		body,
		"OrbitRingF",
		Vector3.new(1.28, 0.08, 0.08),
		ringTilt * CFrame.new(0, 0, -0.62),
		COLOR_NEON_CYAN,
		true
	)
	addBlock(
		model,
		body,
		"OrbitRingB",
		Vector3.new(1.28, 0.08, 0.08),
		ringTilt * CFrame.new(0, 0, 0.62),
		COLOR_NEON_ORCHID,
		true
	)
	addBlock(
		model,
		body,
		"OrbitRingL",
		Vector3.new(0.08, 0.08, 1.24),
		ringTilt * CFrame.new(-0.62, 0, 0),
		COLOR_NEON_CYAN,
		true
	)
	addBlock(
		model,
		body,
		"OrbitRingR",
		Vector3.new(0.08, 0.08, 1.24),
		ringTilt * CFrame.new(0.62, 0, 0),
		COLOR_NEON_ORCHID,
		true
	)

	-- 2 estrelinhas-cristal orbitando a fruta (2 peças Neon)
	addBlock(
		model,
		body,
		"StarShard1",
		Vector3.new(0.15, 0.15, 0.15),
		CFrame.new(0.48, 0.48, -0.32) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		COLOR_STAR_GOLD,
		true
	)
	addBlock(
		model,
		body,
		"StarShard2",
		Vector3.new(0.13, 0.13, 0.13),
		CFrame.new(-0.46, -0.40, 0.36) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		COLOR_STAR_ICE,
		true
	)

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return CosmicFruit
