--!strict
-- Modelo LEGO/voxel da fruta Uva (cacho triangular com 9 bagos, talo e 2 folhinhas).
-- Pivô no centro da fruta (0, 0, 0), ~1 stud de escala base. PrimaryPart = "Body".
-- Total: 12 peças (limite: 12). Material Plastic com pinos (TopSurface = Studs).

local Grape = {}

local COLOR_A = Color3.fromHex("#7B1FA2")
local COLOR_B = Color3.fromHex("#8E24AA")
local COLOR_C = Color3.fromHex("#AB47BC")
local COLOR_D = Color3.fromHex("#9C27B0")
local COLOR_DARK = Color3.fromHex("#6A1B9A")
local COLOR_STEM = Color3.fromHex("#5D4037")
local COLOR_LEAF_A = Color3.fromHex("#43A047")
local COLOR_LEAF_B = Color3.fromHex("#66BB6A")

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

function Grape.build(params: { [string]: any }?): Model
	local opts = params or {}
	local colA: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_A
	local colB = if typeof(opts.Color) == "Color3" then colA:Lerp(Color3.new(1, 1, 1), 0.1) else COLOR_B
	local colC = if typeof(opts.Color) == "Color3" then colA:Lerp(Color3.new(1, 1, 1), 0.22) else COLOR_C
	local colD = if typeof(opts.Color) == "Color3" then colA:Lerp(Color3.new(1, 1, 1), 0.15) else COLOR_D
	local colDark = if typeof(opts.Color) == "Color3"
		then colA:Lerp(Color3.new(0, 0, 0), 0.16)
		else COLOR_DARK

	local model = Instance.new("Model")
	model.Name = "grape"

	-- Bago central na origem + 8 bagos em cacho piramidal (9 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.36, 0.36, 0.36), CFrame.new(0, 0, 0), colA)
	addBlock(model, body, "TopL", Vector3.new(0.34, 0.34, 0.34), CFrame.new(-0.24, 0.18, -0.08), colB)
	addBlock(model, body, "TopR", Vector3.new(0.34, 0.34, 0.34), CFrame.new(0.24, 0.18, -0.06), colA)
	addBlock(model, body, "TopF", Vector3.new(0.34, 0.34, 0.34), CFrame.new(0.00, 0.16, -0.24), colC)
	addBlock(model, body, "TopB", Vector3.new(0.34, 0.34, 0.34), CFrame.new(0.02, 0.18, 0.22), colDark)
	addBlock(model, body, "MidL", Vector3.new(0.32, 0.32, 0.32), CFrame.new(-0.18, -0.12, -0.14), colD)
	addBlock(model, body, "MidR", Vector3.new(0.32, 0.32, 0.32), CFrame.new(0.18, -0.12, 0.10), colA)
	addBlock(model, body, "MidF", Vector3.new(0.30, 0.30, 0.30), CFrame.new(0.08, -0.16, -0.18), colB)
	addBlock(model, body, "BotTip", Vector3.new(0.30, 0.30, 0.30), CFrame.new(0.00, -0.38, -0.02), colDark)

	-- Talo e duas folhinhas verdes (3 peças)
	addBlock(
		model,
		body,
		"Stem",
		Vector3.new(0.10, 0.24, 0.10),
		CFrame.new(0, 0.42, 0) * CFrame.Angles(0, 0, math.rad(-10)),
		COLOR_STEM
	)
	addBlock(
		model,
		body,
		"LeafL",
		Vector3.new(0.30, 0.07, 0.20),
		CFrame.new(-0.22, 0.44, -0.04) * CFrame.Angles(0, math.rad(15), math.rad(22)),
		COLOR_LEAF_A
	)
	addBlock(
		model,
		body,
		"LeafR",
		Vector3.new(0.24, 0.07, 0.16),
		CFrame.new(0.22, 0.42, 0.06) * CFrame.Angles(0, math.rad(-18), math.rad(-20)),
		COLOR_LEAF_B
	)

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return Grape
