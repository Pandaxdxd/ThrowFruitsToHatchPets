--!strict
-- Modelo LEGO/voxel da fruta Maçã (amostra de frutas).
-- Pivô no centro da fruta (0, 0, 0), ~1 stud de diâmetro. PrimaryPart = "Body".
-- Total: 11 peças (limite: 12). Material Plastic com pinos (TopSurface = Studs).

local Apple = {}

local COLOR_BODY = Color3.fromHex("#E53935")
local COLOR_CROWN = Color3.fromHex("#EF5350")
local COLOR_SHADE = Color3.fromHex("#C62828")
local COLOR_HIGHLIGHT = Color3.fromHex("#FFCDD2")
local COLOR_STEM_BASE = Color3.fromHex("#5D4037")
local COLOR_STEM_TIP = Color3.fromHex("#4E342E")
local COLOR_LEAF_MAIN = Color3.fromHex("#43A047")
local COLOR_LEAF_TIP = Color3.fromHex("#66BB6A")

local function addBlock(
	parent: Model,
	primary: BasePart?,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Inlet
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

-- Monta e devolve o Model da maçã (sem Parent).
-- params opcionais:
--   Color: Color3?     — sobrescreve o vermelho principal
--   LeafColor: Color3? — sobrescreve o verde da folha
--   Scale: number?     — escala uniforme opcional (padrão 1 = ~1 stud de diâmetro)
function Apple.build(params: { [string]: any }?): Model
	local opts = params or {}
	local baseColor: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_BODY
	local crownColor = if typeof(opts.Color) == "Color3"
		then baseColor:Lerp(Color3.new(1, 1, 1), 0.14)
		else COLOR_CROWN
	local shadeColor = if typeof(opts.Color) == "Color3"
		then baseColor:Lerp(Color3.new(0, 0, 0), 0.18)
		else COLOR_SHADE
	local highlightColor = if typeof(opts.Color) == "Color3"
		then baseColor:Lerp(Color3.new(1, 1, 1), 0.72)
		else COLOR_HIGHLIGHT
	local leafMain: Color3 = if typeof(opts.LeafColor) == "Color3" then opts.LeafColor else COLOR_LEAF_MAIN
	local leafTip = if typeof(opts.LeafColor) == "Color3"
		then leafMain:Lerp(Color3.new(1, 1, 1), 0.2)
		else COLOR_LEAF_TIP

	local model = Instance.new("Model")
	model.Name = "apple"

	-- 1) Corpo arredondado LEGO/voxel com covinha no topo e base afinada (7 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.78, 0.72, 0.78), CFrame.new(0, 0, 0), baseColor)
	addBlock(model, body, "CheekLR", Vector3.new(0.98, 0.50, 0.56), CFrame.new(0, 0.02, 0), baseColor)
	addBlock(model, body, "CheekFB", Vector3.new(0.56, 0.50, 0.98), CFrame.new(0, 0.02, 0), baseColor)
	addBlock(model, body, "CrownL", Vector3.new(0.36, 0.16, 0.54), CFrame.new(-0.18, 0.38, 0), crownColor)
	addBlock(model, body, "CrownR", Vector3.new(0.36, 0.16, 0.54), CFrame.new(0.18, 0.38, 0), crownColor)
	addBlock(model, body, "BaseTaper", Vector3.new(0.58, 0.14, 0.58), CFrame.new(0, -0.38, 0), shadeColor)
	addBlock(
		model,
		body,
		"SpecHighlight",
		Vector3.new(0.18, 0.22, 0.08),
		CFrame.new(-0.24, 0.16, -0.49),
		highlightColor
	)

	-- 2) Cabinho curvo de 2 blocos saindo da covinha do topo (2 peças)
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

	-- 3) Folha verde em 2 degraus voxel (2 peças)
	addBlock(
		model,
		body,
		"LeafMain",
		Vector3.new(0.34, 0.08, 0.20),
		CFrame.new(-0.19, 0.51, 0.02) * CFrame.Angles(0, math.rad(14), math.rad(24)),
		leafMain
	)
	addBlock(
		model,
		body,
		"LeafTip",
		Vector3.new(0.18, 0.07, 0.14),
		CFrame.new(-0.37, 0.58, 0.05) * CFrame.Angles(0, math.rad(18), math.rad(12)),
		leafTip
	)

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return Apple
