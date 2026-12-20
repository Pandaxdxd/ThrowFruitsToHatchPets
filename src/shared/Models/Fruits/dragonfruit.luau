--!strict
-- Modelo LEGO/voxel da fruta Pitaya (Dragonfruit).
-- Pivô no centro da fruta (0, 0, 0), ~1 stud de escala base. PrimaryPart = "Body".
-- Total: 12 peças (limite: 12). Material Plastic com pinos (TopSurface = Studs).

local Dragonfruit = {}

local COLOR_MAIN = Color3.fromHex("#EC407A")
local COLOR_BELLY = Color3.fromHex("#D81B60")
local COLOR_TOP = Color3.fromHex("#F06292")
local COLOR_BOT = Color3.fromHex("#AD1457")
local COLOR_SCALE_LIME = Color3.fromHex("#76FF03")
local COLOR_SCALE_MID = Color3.fromHex("#64DD17")
local COLOR_SCALE_PINK = Color3.fromHex("#FF80AB")
local COLOR_CROWN_GREEN = Color3.fromHex("#43A047")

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

function Dragonfruit.build(params: { [string]: any }?): Model
	local opts = params or {}
	local mainCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_MAIN
	local bellyCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(0, 0, 0), 0.12)
		else COLOR_BELLY
	local topCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(1, 1, 1), 0.15)
		else COLOR_TOP
	local botCol = if typeof(opts.Color) == "Color3"
		then mainCol:Lerp(Color3.new(0, 0, 0), 0.28)
		else COLOR_BOT

	local model = Instance.new("Model")
	model.Name = "dragonfruit"

	-- Corpo magenta ovalado (4 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.72, 0.86, 0.72), CFrame.new(0, 0, 0), mainCol)
	addBlock(model, body, "BellyWide", Vector3.new(0.90, 0.58, 0.90), CFrame.new(0, -0.02, 0), bellyCol)
	addBlock(model, body, "TopTaper", Vector3.new(0.50, 0.16, 0.50), CFrame.new(0, 0.44, 0), topCol)
	addBlock(model, body, "BotTaper", Vector3.new(0.50, 0.14, 0.50), CFrame.new(0, -0.42, 0), botCol)

	-- Escamas de dragão verde-limão e rosa projetadas nas laterais (6 peças)
	addBlock(
		model,
		body,
		"ScaleF",
		Vector3.new(0.24, 0.36, 0.12),
		CFrame.new(0, 0.14, -0.48) * CFrame.Angles(math.rad(-28), 0, 0),
		COLOR_SCALE_LIME
	)
	addBlock(
		model,
		body,
		"ScaleB",
		Vector3.new(0.24, 0.36, 0.12),
		CFrame.new(0, 0.14, 0.48) * CFrame.Angles(math.rad(28), 0, 0),
		COLOR_SCALE_LIME
	)
	addBlock(
		model,
		body,
		"ScaleL",
		Vector3.new(0.12, 0.36, 0.24),
		CFrame.new(-0.48, 0.06, 0) * CFrame.Angles(0, 0, math.rad(28)),
		COLOR_SCALE_MID
	)
	addBlock(
		model,
		body,
		"ScaleR",
		Vector3.new(0.12, 0.36, 0.24),
		CFrame.new(0.48, 0.06, 0) * CFrame.Angles(0, 0, math.rad(-28)),
		COLOR_SCALE_MID
	)
	addBlock(
		model,
		body,
		"ScaleLowF",
		Vector3.new(0.22, 0.24, 0.10),
		CFrame.new(0, -0.20, -0.46) * CFrame.Angles(math.rad(-22), 0, 0),
		COLOR_SCALE_PINK
	)
	addBlock(
		model,
		body,
		"ScaleLowB",
		Vector3.new(0.22, 0.24, 0.10),
		CFrame.new(0, -0.20, 0.46) * CFrame.Angles(math.rad(22), 0, 0),
		COLOR_SCALE_PINK
	)

	-- Coroa folhosa pontuda no topo (2 peças)
	addBlock(
		model,
		body,
		"CrownFin1",
		Vector3.new(0.16, 0.28, 0.42),
		CFrame.new(0, 0.58, 0) * CFrame.Angles(0, math.rad(45), 0),
		COLOR_SCALE_LIME
	)
	addBlock(
		model,
		body,
		"CrownFin2",
		Vector3.new(0.42, 0.28, 0.16),
		CFrame.new(0, 0.58, 0) * CFrame.Angles(0, math.rad(45), 0),
		COLOR_CROWN_GREEN
	)

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return Dragonfruit
