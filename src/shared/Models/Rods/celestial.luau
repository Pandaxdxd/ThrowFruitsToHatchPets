--!strict
-- Modelo LEGO/voxel da Vara Celestial (marfim divino + ouro solar Neon + asas + estrela celeste no topo).
-- Cabo ("Handle", PrimaryPart) na origem (0, 0, 0), vara subindo no eixo +Y.
-- Último gomo ("Pole") guarda o Attachment "RodTip" na argolinha da ponta. Total: 40 peças (limite: 40).

local Celestial = {}

local LEN_SCALE = 1.22

local COLOR_IVORY = Color3.fromHex("#FFF8E1")
local COLOR_WHITE = Color3.fromHex("#FFFFFF")
local COLOR_GOLD = Color3.fromHex("#FFC400")
local COLOR_GOLD_DEEP = Color3.fromHex("#FFB300")
local COLOR_GOLD_SOFT = Color3.fromHex("#FFD54F")
local COLOR_GLOW = Color3.fromHex("#FFF59D")
local COLOR_LINE = Color3.fromHex("#FFFDE7")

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

local function addHollowGuide(
	parent: Model,
	primary: BasePart,
	prefix: string,
	y: number,
	poleHalfZ: number,
	eyeW: number,
	eyeD: number,
	thick: number,
	color: Color3,
	isNeon: boolean?
)
	local zMid = -(poleHalfZ + eyeD * 0.5)
	local zFront = -(poleHalfZ + eyeD)
	local halfX = eyeW * 0.5
	addBlock(
		parent,
		primary,
		prefix .. "L",
		Vector3.new(thick, thick, eyeD),
		CFrame.new(-halfX, y, zMid),
		color,
		isNeon
	)
	addBlock(
		parent,
		primary,
		prefix .. "R",
		Vector3.new(thick, thick, eyeD),
		CFrame.new(halfX, y, zMid),
		color,
		isNeon
	)
	addBlock(
		parent,
		primary,
		prefix .. "F",
		Vector3.new(eyeW + thick, thick, thick),
		CFrame.new(0, y, zFront),
		color,
		isNeon
	)
end

local function addLineSegment(
	parent: Model,
	primary: BasePart,
	name: string,
	pointA: Vector3,
	pointB: Vector3,
	thickness: number,
	color: Color3,
	isNeon: boolean?
)
	local length = (pointB - pointA).Magnitude
	if length < 0.001 then
		return
	end
	local mid = (pointA + pointB) * 0.5
	addBlock(
		parent,
		primary,
		name,
		Vector3.new(thickness, thickness, length),
		CFrame.lookAt(mid, pointB),
		color,
		isNeon
	)
end

function Celestial.build(params: { [string]: any }?): Model
	local opts = params or {}
	local ivoryCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_IVORY
	local goldCol: Color3 = if typeof(opts.Accent) == "Color3" then opts.Accent else COLOR_GOLD
	local includeDropLine = opts.IncludeDropLine ~= false

	local s1H = 1.84 * LEN_SCALE
	local s2H = 1.72 * LEN_SCALE
	local s3H = 1.60 * LEN_SCALE
	local y1 = 0.89 + s1H * 0.5
	local yF1 = 0.89 + s1H
	local y2 = yF1 + s2H * 0.5
	local yF2 = yF1 + s2H
	local y3 = yF2 + s3H * 0.5
	local yTop = yF2 + s3H

	local model = Instance.new("Model")
	model.Name = "celestial"

	-- 1) Cabo marfim divino com pomo solar Neon (9 peças)
	local handle =
		addBlock(model, nil, "Handle", Vector3.new(0.38, 1.44, 0.38), CFrame.new(0, 0, 0), ivoryCol)
	addBlock(
		model,
		handle,
		"ButtPommel",
		Vector3.new(0.50, 0.18, 0.50),
		CFrame.new(0, -0.80, 0) * CFrame.Angles(0, math.rad(45), 0),
		goldCol,
		true
	)
	addBlock(model, handle, "ButtRing", Vector3.new(0.44, 0.08, 0.44), CFrame.new(0, -0.68, 0), goldCol)
	addBlock(model, handle, "GripLow", Vector3.new(0.44, 0.34, 0.44), CFrame.new(0, -0.36, 0), COLOR_WHITE)
	addBlock(model, handle, "GripBand", Vector3.new(0.46, 0.10, 0.46), CFrame.new(0, -0.10, 0), goldCol)
	addBlock(model, handle, "GripTop", Vector3.new(0.44, 0.32, 0.44), CFrame.new(0, 0.16, 0), COLOR_WHITE)
	addBlock(model, handle, "ReelSeatBand", Vector3.new(0.46, 0.16, 0.46), CFrame.new(0, 0.46, 0), goldCol)
	addBlock(model, handle, "ForeGrip", Vector3.new(0.42, 0.24, 0.42), CFrame.new(0, 0.68, 0), ivoryCol)
	addBlock(model, handle, "HandleCap", Vector3.new(0.36, 0.10, 0.36), CFrame.new(0, 0.84, 0), goldCol)

	-- 2) Molinete celestial marfim com carretel solar Neon (9 peças)
	addBlock(
		model,
		handle,
		"ReelFoot",
		Vector3.new(0.16, 0.14, 0.22),
		CFrame.new(0, 0.46, -0.26),
		COLOR_GOLD_DEEP
	)
	addBlock(model, handle, "ReelBody", Vector3.new(0.34, 0.36, 0.34), CFrame.new(0, 0.42, -0.50), ivoryCol)
	addBlock(
		model,
		handle,
		"ReelSides",
		Vector3.new(0.44, 0.26, 0.26),
		CFrame.new(0, 0.42, -0.50),
		COLOR_GOLD_DEEP
	)
	addBlock(
		model,
		handle,
		"SpoolFlangeBot",
		Vector3.new(0.36, 0.06, 0.36),
		CFrame.new(0, 0.62, -0.50),
		goldCol
	)
	addBlock(
		model,
		handle,
		"SpoolLine",
		Vector3.new(0.30, 0.16, 0.30),
		CFrame.new(0, 0.72, -0.50),
		COLOR_GLOW,
		true
	)
	addBlock(
		model,
		handle,
		"SpoolFlangeTop",
		Vector3.new(0.36, 0.06, 0.36),
		CFrame.new(0, 0.82, -0.50),
		goldCol
	)
	addBlock(model, handle, "BailArm", Vector3.new(0.26, 0.07, 0.07), CFrame.new(0, 0.74, -0.70), goldCol)
	addBlock(
		model,
		handle,
		"CrankArm",
		Vector3.new(0.10, 0.10, 0.36),
		CFrame.new(0.30, 0.42, -0.44),
		COLOR_GOLD_SOFT
	)
	addBlock(
		model,
		handle,
		"CrankKnob",
		Vector3.new(0.14, 0.16, 0.16),
		CFrame.new(0.40, 0.42, -0.28),
		COLOR_WHITE
	)

	-- 3) 3 gomos + emendas Neon + asas douradas na guarda + estrela celeste no topo (7 peças)
	addBlock(model, handle, "WingGuard", Vector3.new(0.84, 0.14, 0.14), CFrame.new(0, 0.88, 0), goldCol, true)
	addBlock(model, handle, "Segment1", Vector3.new(0.26, s1H, 0.26), CFrame.new(0, y1, 0), ivoryCol)
	addBlock(model, handle, "Ferrule1", Vector3.new(0.32, 0.14, 0.32), CFrame.new(0, yF1, 0), goldCol, true)
	addBlock(model, handle, "Segment2", Vector3.new(0.20, s2H, 0.20), CFrame.new(0, y2, 0), goldCol, true)
	addBlock(model, handle, "Ferrule2", Vector3.new(0.26, 0.13, 0.26), CFrame.new(0, yF2, 0), goldCol, true)
	local pole =
		addBlock(model, handle, "Pole", Vector3.new(0.14, s3H, 0.14), CFrame.new(0, y3, 0), COLOR_WHITE)
	addBlock(
		model,
		handle,
		"CelestialStar",
		Vector3.new(0.30, 0.30, 0.12),
		CFrame.new(0, yTop + 0.18, 0) * CFrame.Angles(0, 0, math.rad(45)),
		COLOR_GLOW,
		true
	)

	local rodTip = Instance.new("Attachment")
	rodTip.Name = "RodTip"
	rodTip.Position = Vector3.new(0, s3H * 0.5, -0.13)
	rodTip.Parent = pole

	-- 4) 4 passadores dourados vazados (12 peças)
	local g1Y = 0.89 + s1H * 0.78
	local g2Y = yF1 + s2H * 0.65
	local g3Y = yF2 + s3H * 0.40
	addHollowGuide(model, handle, "Guide1", g1Y, 0.13, 0.22, 0.22, 0.06, goldCol)
	addHollowGuide(model, handle, "Guide2", g2Y, 0.10, 0.17, 0.18, 0.05, goldCol)
	addHollowGuide(model, handle, "Guide3", g3Y, 0.07, 0.14, 0.15, 0.045, goldCol)
	addHollowGuide(model, handle, "TipEye", yTop, 0.06, 0.13, 0.14, 0.045, goldCol, true)

	-- 5) Linha luz-estelar Neon (3 peças)
	local pSpool = Vector3.new(0, 0.80, -0.46)
	local pG1 = Vector3.new(0, g1Y, -0.24)
	local pTip = Vector3.new(0, yTop, -0.13)
	local pDrop = Vector3.new(0, yTop - 1.42, -0.58)
	addLineSegment(model, handle, "LineSpoolToG1", pSpool, pG1, 0.036, COLOR_LINE, true)
	addLineSegment(model, handle, "LineGuidesToTip", pG1, pTip, 0.034, COLOR_LINE, true)
	if includeDropLine then
		addLineSegment(model, handle, "LineDrop", pTip, pDrop, 0.032, COLOR_LINE, true)
	end

	model.PrimaryPart = handle
	model.WorldPivot = CFrame.new()
	return model
end

return Celestial
