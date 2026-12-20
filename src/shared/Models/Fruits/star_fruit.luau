--!strict
-- Modelo LEGO/voxel da Carambola (Star Fruit — estrela de 5 pontas + brilho estelar Neon).
-- Pivô no centro da fruta (0, 0, 0), ~1 stud de diâmetro. PrimaryPart = "Body".
-- Total: 12 peças (limite: 12). Plastic com pinos + Neon no núcleo estelar.

local StarFruit = {}

local COLOR_CORE = Color3.fromHex("#FDD835")
local COLOR_RIDGE = Color3.fromHex("#FFF176")
local COLOR_TOP = Color3.fromHex("#FFEE58")
local COLOR_BOT = Color3.fromHex("#F9A825")
local COLOR_NEON_STAR = Color3.fromHex("#FFFDE7")
local COLOR_STEM = Color3.fromHex("#689F38")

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

function StarFruit.build(params: { [string]: any }?): Model
	local opts = params or {}
	local ridgeCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_RIDGE
	local coreCol = if typeof(opts.Color) == "Color3"
		then ridgeCol:Lerp(Color3.new(0, 0, 0), 0.1)
		else COLOR_CORE

	local model = Instance.new("Model")
	model.Name = "star_fruit"

	-- Núcleo central + topo/base + cabinho (4 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.52, 0.72, 0.52), CFrame.new(0, 0, 0), coreCol)
	addBlock(model, body, "CoreTop", Vector3.new(0.36, 0.18, 0.36), CFrame.new(0, 0.42, 0), COLOR_TOP)
	addBlock(model, body, "CoreBot", Vector3.new(0.36, 0.18, 0.36), CFrame.new(0, -0.42, 0), COLOR_BOT)
	addBlock(model, body, "Stem", Vector3.new(0.10, 0.16, 0.10), CFrame.new(0, 0.56, 0), COLOR_STEM)

	-- 5 gomos radiais de carambola formando a estrela (5 peças)
	for i = 0, 4 do
		local ang = math.rad(i * 72)
		local pos = Vector3.new(math.sin(ang) * 0.27, 0, math.cos(ang) * 0.27)
		addBlock(
			model,
			body,
			"Ridge" .. (i + 1),
			Vector3.new(0.24, 0.78, 0.46),
			CFrame.new(pos) * CFrame.Angles(0, ang, 0),
			ridgeCol
		)
	end

	-- 3 faixas cruzadas Neon dando brilho estelar especial (3 peças)
	for i = 0, 2 do
		addBlock(
			model,
			body,
			"StarGlow" .. (i + 1),
			Vector3.new(1.06, 0.10, 0.16),
			CFrame.Angles(0, math.rad(i * 60), 0),
			COLOR_NEON_STAR,
			true
		)
	end

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return StarFruit
