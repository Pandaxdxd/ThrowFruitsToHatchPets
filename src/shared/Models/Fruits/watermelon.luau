--!strict
-- Modelo LEGO/voxel da fruta Melancia (esfera listrada verde + ramo encaracolado).
-- Pivô no centro da fruta (0, 0, 0), ~1 stud de diâmetro. PrimaryPart = "Body".
-- Total: 12 peças (limite: 12). Material Plastic com pinos (TopSurface = Studs).

local Watermelon = {}

local COLOR_MAIN = Color3.fromHex("#43A047")
local COLOR_TOP = Color3.fromHex("#66BB6A")
local COLOR_BOT = Color3.fromHex("#2E7D32")
local COLOR_STRIPE = Color3.fromHex("#1B5E20")
local COLOR_VINE_A = Color3.fromHex("#33691E")
local COLOR_VINE_B = Color3.fromHex("#558B2F")
local COLOR_GLEAM = Color3.fromHex("#A5D6A7")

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

function Watermelon.build(params: { [string]: any }?): Model
	local opts = params or {}
	local mainCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_MAIN
	local topCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(1, 1, 1), 0.16)
		else COLOR_TOP
	local botCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(0, 0, 0), 0.22)
		else COLOR_BOT
	local stripeCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(0, 0, 0), 0.48)
		else COLOR_STRIPE

	local model = Instance.new("Model")
	model.Name = "watermelon"

	-- Corpo arredondado voxel (5 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.86, 0.78, 0.86), CFrame.new(0, 0, 0), mainCol)
	addBlock(model, body, "SideLR", Vector3.new(1.04, 0.56, 0.62), CFrame.new(0, 0, 0), mainCol)
	addBlock(model, body, "SideFB", Vector3.new(0.62, 0.56, 1.04), CFrame.new(0, 0, 0), mainCol)
	addBlock(model, body, "CapTop", Vector3.new(0.62, 0.16, 0.62), CFrame.new(0, 0.38, 0), topCol)
	addBlock(model, body, "CapBot", Vector3.new(0.62, 0.16, 0.62), CFrame.new(0, -0.38, 0), botCol)

	-- 4 listras verticais escuras cruzadas (4 peças)
	addBlock(model, body, "StripeX", Vector3.new(1.07, 0.60, 0.16), CFrame.new(0, 0, 0), stripeCol)
	addBlock(model, body, "StripeZ", Vector3.new(0.16, 0.60, 1.07), CFrame.new(0, 0, 0), stripeCol)
	addBlock(
		model,
		body,
		"StripeDiag1",
		Vector3.new(0.94, 0.66, 0.14),
		CFrame.Angles(0, math.rad(45), 0),
		stripeCol
	)
	addBlock(
		model,
		body,
		"StripeDiag2",
		Vector3.new(0.94, 0.66, 0.14),
		CFrame.Angles(0, math.rad(-45), 0),
		stripeCol
	)

	-- Ramo encaracolado + brilho pixelado (3 peças)
	addBlock(
		model,
		body,
		"VineBase",
		Vector3.new(0.11, 0.16, 0.11),
		CFrame.new(0, 0.50, 0) * CFrame.Angles(0, 0, math.rad(-12)),
		COLOR_VINE_A
	)
	addBlock(
		model,
		body,
		"VineCurl",
		Vector3.new(0.18, 0.08, 0.08),
		CFrame.new(0.11, 0.56, 0) * CFrame.Angles(0, 0, math.rad(18)),
		COLOR_VINE_B
	)
	addBlock(
		model,
		body,
		"SpecGleam",
		Vector3.new(0.18, 0.18, 0.08),
		CFrame.new(-0.26, 0.18, -0.45),
		COLOR_GLEAM
	)

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return Watermelon
