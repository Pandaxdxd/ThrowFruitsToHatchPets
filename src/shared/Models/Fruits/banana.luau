--!strict
-- Modelo LEGO/voxel da fruta Banana.
-- Pivô no centro da fruta (0, 0, 0), ~1 stud de escala base. PrimaryPart = "Body".
-- Total: 10 peças (limite: 12). Material Plastic com pinos (TopSurface = Studs).

local Banana = {}

local COLOR_MAIN = Color3.fromHex("#FDD835")
local COLOR_MID = Color3.fromHex("#FBC02D")
local COLOR_LIGHT = Color3.fromHex("#FFEE58")
local COLOR_SHADE = Color3.fromHex("#F9A825")
local COLOR_HIGHLIGHT = Color3.fromHex("#FFF9C4")
local COLOR_COLLAR = Color3.fromHex("#7CB342")
local COLOR_STEM = Color3.fromHex("#5D4037")
local COLOR_TIP = Color3.fromHex("#4E342E")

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

function Banana.build(params: { [string]: any }?): Model
	local opts = params or {}
	local mainCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_MAIN
	local midCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(0, 0, 0), 0.08)
		else COLOR_MID
	local lightCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(1, 1, 1), 0.2)
		else COLOR_LIGHT
	local shadeCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(0, 0, 0), 0.16)
		else COLOR_SHADE

	local model = Instance.new("Model")
	model.Name = "banana"

	local body = addBlock(
		model,
		nil,
		"Body",
		Vector3.new(0.36, 0.44, 0.34),
		CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(10)),
		mainCol
	)
	addBlock(
		model,
		body,
		"UpperCurve",
		Vector3.new(0.32, 0.36, 0.31),
		CFrame.new(-0.14, 0.30, 0) * CFrame.Angles(0, 0, math.rad(34)),
		mainCol
	)
	addBlock(
		model,
		body,
		"LowerCurve",
		Vector3.new(0.32, 0.36, 0.31),
		CFrame.new(0.02, -0.32, 0) * CFrame.Angles(0, 0, math.rad(-18)),
		midCol
	)
	addBlock(
		model,
		body,
		"TopNeck",
		Vector3.new(0.22, 0.22, 0.22),
		CFrame.new(-0.33, 0.50, 0) * CFrame.Angles(0, 0, math.rad(54)),
		lightCol
	)
	addBlock(
		model,
		body,
		"BottomTip",
		Vector3.new(0.20, 0.22, 0.20),
		CFrame.new(0.14, -0.52, 0) * CFrame.Angles(0, 0, math.rad(-44)),
		shadeCol
	)
	addBlock(
		model,
		body,
		"RidgeHighlight",
		Vector3.new(0.10, 0.50, 0.08),
		CFrame.new(0.14, 0.04, -0.14) * CFrame.Angles(0, 0, math.rad(10)),
		COLOR_HIGHLIGHT
	)
	addBlock(
		model,
		body,
		"GreenCollar",
		Vector3.new(0.15, 0.14, 0.15),
		CFrame.new(-0.44, 0.59, 0) * CFrame.Angles(0, 0, math.rad(60)),
		COLOR_COLLAR
	)
	addBlock(
		model,
		body,
		"StemTip",
		Vector3.new(0.11, 0.12, 0.11),
		CFrame.new(-0.52, 0.65, 0) * CFrame.Angles(0, 0, math.rad(64)),
		COLOR_STEM
	)
	addBlock(
		model,
		body,
		"BottomNub",
		Vector3.new(0.11, 0.10, 0.11),
		CFrame.new(0.24, -0.61, 0) * CFrame.Angles(0, 0, math.rad(-50)),
		COLOR_TIP
	)
	addBlock(
		model,
		body,
		"BellyShade",
		Vector3.new(0.14, 0.44, 0.24),
		CFrame.new(-0.14, -0.04, 0.08) * CFrame.Angles(0, 0, math.rad(10)),
		shadeCol
	)

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return Banana
