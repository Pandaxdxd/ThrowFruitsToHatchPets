--!strict
-- Modelo LEGO/voxel da Maçã Dourada (raridade alta: ouro polido + faixa e folha Neon).
-- Pivô no centro da fruta (0, 0, 0), ~1 stud de diâmetro. PrimaryPart = "Body".
-- Total: 12 peças (limite: 12). Plastic com pinos + Neon para o brilho dourado.

local GoldenApple = {}

local COLOR_BODY = Color3.fromHex("#FFC107")
local COLOR_CHEEK = Color3.fromHex("#FFD54F")
local COLOR_CROWN = Color3.fromHex("#FFE082")
local COLOR_SHADE = Color3.fromHex("#FF8F00")
local COLOR_NEON_BAND = Color3.fromHex("#FFF59D")
local COLOR_WHITE = Color3.fromHex("#FFFFFF")
local COLOR_STEM_BASE = Color3.fromHex("#B27B16")
local COLOR_STEM_TIP = Color3.fromHex("#8D5B0F")
local COLOR_LEAF_NEON = Color3.fromHex("#FFE57F")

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

function GoldenApple.build(params: { [string]: any }?): Model
	local opts = params or {}
	local bodyCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_BODY
	local cheekCol = if typeof(opts.Color) == "Color3"
		then bodyCol:Lerp(Color3.new(1, 1, 1), 0.18)
		else COLOR_CHEEK
	local crownCol = if typeof(opts.Color) == "Color3"
		then bodyCol:Lerp(Color3.new(1, 1, 1), 0.3)
		else COLOR_CROWN
	local shadeCol = if typeof(opts.Color) == "Color3"
		then bodyCol:Lerp(Color3.new(0, 0, 0), 0.16)
		else COLOR_SHADE

	local model = Instance.new("Model")
	model.Name = "golden_apple"

	-- Corpo arredondado dourado (6 peças Plastic) + faixa e gema brilhante (2 peças Neon)
	local body = addBlock(model, nil, "Body", Vector3.new(0.78, 0.72, 0.78), CFrame.new(0, 0, 0), bodyCol)
	addBlock(model, body, "CheekLR", Vector3.new(0.98, 0.50, 0.56), CFrame.new(0, 0.02, 0), cheekCol)
	addBlock(model, body, "CheekFB", Vector3.new(0.56, 0.50, 0.98), CFrame.new(0, 0.02, 0), cheekCol)
	addBlock(model, body, "CrownL", Vector3.new(0.36, 0.16, 0.54), CFrame.new(-0.18, 0.38, 0), crownCol)
	addBlock(model, body, "CrownR", Vector3.new(0.36, 0.16, 0.54), CFrame.new(0.18, 0.38, 0), crownCol)
	addBlock(model, body, "BaseTaper", Vector3.new(0.58, 0.14, 0.58), CFrame.new(0, -0.38, 0), shadeCol)
	addBlock(
		model,
		body,
		"NeonBand",
		Vector3.new(1.02, 0.12, 1.02),
		CFrame.new(0, 0.02, 0),
		COLOR_NEON_BAND,
		true
	)
	addBlock(
		model,
		body,
		"SpecGem",
		Vector3.new(0.18, 0.22, 0.08),
		CFrame.new(-0.24, 0.18, -0.49),
		COLOR_WHITE,
		true
	)

	-- Cabinho dourado escuro + folha luminosa Neon (4 peças)
	addBlock(
		model,
		body,
		"StemBase",
		Vector3.new(0.11, 0.22, 0.11),
		CFrame.new(0, 0.44, 0) * CFrame.Angles(0, 0, math.rad(-8)),
		COLOR_STEM_BASE
	)
	addBlock(
		model,
		body,
		"StemTip",
		Vector3.new(0.10, 0.14, 0.10),
		CFrame.new(0.04, 0.58, 0) * CFrame.Angles(0, 0, math.rad(-26)),
		COLOR_STEM_TIP
	)
	addBlock(
		model,
		body,
		"LeafMain",
		Vector3.new(0.34, 0.08, 0.20),
		CFrame.new(-0.19, 0.51, 0.02) * CFrame.Angles(0, math.rad(14), math.rad(24)),
		COLOR_LEAF_NEON,
		true
	)
	addBlock(
		model,
		body,
		"LeafTip",
		Vector3.new(0.18, 0.07, 0.14),
		CFrame.new(-0.37, 0.58, 0.05) * CFrame.Angles(0, math.rad(18), math.rad(12)),
		COLOR_WHITE,
		true
	)

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return GoldenApple
