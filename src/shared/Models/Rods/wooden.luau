--!strict
-- Modelo LEGO/voxel da Vara de Madeira (amostra de varas de pesca).
-- Cabo ("Handle", PrimaryPart) na origem (0, 0, 0), vara subindo no eixo +Y.
-- Molinete, 4 passadores vazados e linha de pesca alinhados no lado -Z; manivela em +X.
-- Último gomo se chama "Pole" e guarda o Attachment "RodTip" no centro da argolinha da ponta.
-- Total: 40 peças (limite: 40). Material Plastic com pinos (TopSurface = Studs).

local Wooden = {}

local COLOR_WOOD_LIGHT = Color3.fromHex("#E2C79D")
local COLOR_WOOD_MID = Color3.fromHex("#D7B98E")
local COLOR_WOOD_OAK = Color3.fromHex("#BC8E5B")
local COLOR_GRIP = Color3.fromHex("#6D4C41")
local COLOR_GRIP_MID = Color3.fromHex("#5D4037")
local COLOR_GRIP_DEEP = Color3.fromHex("#4E342E")
local COLOR_CORK = Color3.fromHex("#E6C999")
local COLOR_BRASS = Color3.fromHex("#D4A24C")
local COLOR_STEEL_DARK = Color3.fromHex("#546E7A")
local COLOR_STEEL_MID = Color3.fromHex("#78909C")
local COLOR_STEEL_LIGHT = Color3.fromHex("#90A4AE")
local COLOR_GUIDE = Color3.fromHex("#B0BEC5")
local COLOR_SPOOL_LINE = Color3.fromHex("#ECEFF1")
local COLOR_LINE = Color3.fromHex("#F5F7FA")
local COLOR_TIP_ACCENT = Color3.fromHex("#E53935")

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

-- Passador vazado LEGO (3 peças formando argolinha aberta no eixo Y no lado -Z do gomo).
local function addHollowGuide(
	parent: Model,
	primary: BasePart,
	prefix: string,
	y: number,
	poleHalfZ: number,
	eyeW: number,
	eyeD: number,
	thick: number,
	color: Color3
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
		color
	)
	addBlock(
		parent,
		primary,
		prefix .. "R",
		Vector3.new(thick, thick, eyeD),
		CFrame.new(halfX, y, zMid),
		color
	)
	addBlock(
		parent,
		primary,
		prefix .. "F",
		Vector3.new(eyeW + thick, thick, thick),
		CFrame.new(0, y, zFront),
		color
	)
end

-- Trecho reto de linha de pesca entre dois pontos no espaço local da vara.
local function addLineSegment(
	parent: Model,
	primary: BasePart,
	name: string,
	pointA: Vector3,
	pointB: Vector3,
	thickness: number,
	color: Color3
)
	local length = (pointB - pointA).Magnitude
	if length < 0.001 then
		return
	end
	local mid = (pointA + pointB) * 0.5
	local cf = CFrame.lookAt(mid, pointB)
	addBlock(parent, primary, name, Vector3.new(thickness, thickness, length), cf, color)
end

-- Monta e devolve o Model da vara de madeira (sem Parent).
-- params opcionais:
--   Color: Color3?             — sobrescreve a cor principal da madeira dos gomos
--   Accent: Color3?            — sobrescreve a cor do cabo/detalhes escuros
--   IncludeDropLine: boolean?  — se false, omite apenas o trecho solto da ponta (padrão true)
function Wooden.build(params: { [string]: any }?): Model
	local opts = params or {}
	local woodMid: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_WOOD_MID
	local woodOak = if typeof(opts.Color) == "Color3"
		then woodMid:Lerp(Color3.new(0, 0, 0), 0.14)
		else COLOR_WOOD_OAK
	local woodLight = if typeof(opts.Color) == "Color3"
		then woodMid:Lerp(Color3.new(1, 1, 1), 0.14)
		else COLOR_WOOD_LIGHT
	local gripColor: Color3 = if typeof(opts.Accent) == "Color3" then opts.Accent else COLOR_GRIP
	local gripMid = if typeof(opts.Accent) == "Color3"
		then gripColor:Lerp(Color3.new(0, 0, 0), 0.15)
		else COLOR_GRIP_MID
	local gripDeep = if typeof(opts.Accent) == "Color3"
		then gripColor:Lerp(Color3.new(0, 0, 0), 0.30)
		else COLOR_GRIP_DEEP
	local includeDropLine = opts.IncludeDropLine ~= false

	local model = Instance.new("Model")
	model.Name = "wooden"

	-- 1) Cabo e empunhadura de cortiça + anéis de latão (9 peças)
	local handle =
		addBlock(model, nil, "Handle", Vector3.new(0.38, 1.44, 0.38), CFrame.new(0, 0, 0), gripColor)
	addBlock(model, handle, "ButtPommel", Vector3.new(0.50, 0.18, 0.50), CFrame.new(0, -0.80, 0), gripDeep)
	addBlock(model, handle, "ButtRing", Vector3.new(0.44, 0.08, 0.44), CFrame.new(0, -0.68, 0), COLOR_BRASS)
	addBlock(model, handle, "CorkGripLow", Vector3.new(0.44, 0.34, 0.44), CFrame.new(0, -0.36, 0), COLOR_CORK)
	addBlock(model, handle, "GripCordMid", Vector3.new(0.46, 0.10, 0.46), CFrame.new(0, -0.10, 0), gripMid)
	addBlock(model, handle, "CorkGripTop", Vector3.new(0.44, 0.32, 0.44), CFrame.new(0, 0.16, 0), COLOR_CORK)
	addBlock(
		model,
		handle,
		"ReelSeatBand",
		Vector3.new(0.46, 0.16, 0.46),
		CFrame.new(0, 0.46, 0),
		COLOR_BRASS
	)
	addBlock(model, handle, "ForeGrip", Vector3.new(0.42, 0.24, 0.42), CFrame.new(0, 0.68, 0), gripMid)
	addBlock(model, handle, "HandleCap", Vector3.new(0.36, 0.10, 0.36), CFrame.new(0, 0.84, 0), COLOR_BRASS)

	-- 2) Molinete pequeno em -Z com carretel, alça e manivela em +X (10 peças)
	addBlock(
		model,
		handle,
		"ReelFoot",
		Vector3.new(0.16, 0.14, 0.22),
		CFrame.new(0, 0.46, -0.26),
		COLOR_STEEL_DARK
	)
	addBlock(
		model,
		handle,
		"ReelBody",
		Vector3.new(0.34, 0.36, 0.34),
		CFrame.new(0, 0.42, -0.50),
		COLOR_STEEL_MID
	)
	addBlock(
		model,
		handle,
		"ReelSideL",
		Vector3.new(0.08, 0.28, 0.28),
		CFrame.new(-0.20, 0.42, -0.50),
		COLOR_STEEL_DARK
	)
	addBlock(
		model,
		handle,
		"ReelSideR",
		Vector3.new(0.08, 0.28, 0.28),
		CFrame.new(0.20, 0.42, -0.50),
		COLOR_STEEL_DARK
	)
	addBlock(
		model,
		handle,
		"SpoolFlangeBot",
		Vector3.new(0.36, 0.06, 0.36),
		CFrame.new(0, 0.62, -0.50),
		COLOR_BRASS
	)
	addBlock(
		model,
		handle,
		"SpoolLine",
		Vector3.new(0.30, 0.16, 0.30),
		CFrame.new(0, 0.72, -0.50),
		COLOR_SPOOL_LINE
	)
	addBlock(
		model,
		handle,
		"SpoolFlangeTop",
		Vector3.new(0.36, 0.06, 0.36),
		CFrame.new(0, 0.82, -0.50),
		COLOR_BRASS
	)
	addBlock(model, handle, "BailArm", Vector3.new(0.26, 0.07, 0.07), CFrame.new(0, 0.74, -0.70), COLOR_GUIDE)
	addBlock(
		model,
		handle,
		"CrankArm",
		Vector3.new(0.10, 0.10, 0.36),
		CFrame.new(0.30, 0.42, -0.44),
		COLOR_STEEL_LIGHT
	)
	addBlock(
		model,
		handle,
		"CrankKnob",
		Vector3.new(0.14, 0.16, 0.16),
		CFrame.new(0.40, 0.42, -0.28),
		gripColor
	)

	-- 3) 3 gomos de madeira afinando no eixo +Y + emendas + ponta laqueada (6 peças)
	addBlock(model, handle, "Segment1", Vector3.new(0.26, 1.84, 0.26), CFrame.new(0, 1.80, 0), woodOak)
	addBlock(model, handle, "Ferrule1", Vector3.new(0.30, 0.14, 0.30), CFrame.new(0, 2.72, 0), COLOR_BRASS)
	addBlock(model, handle, "Segment2", Vector3.new(0.20, 1.72, 0.20), CFrame.new(0, 3.60, 0), woodMid)
	addBlock(model, handle, "Ferrule2", Vector3.new(0.24, 0.13, 0.24), CFrame.new(0, 4.46, 0), gripMid)

	local pole =
		addBlock(model, handle, "Pole", Vector3.new(0.14, 1.60, 0.14), CFrame.new(0, 5.26, 0), woodLight)
	addBlock(
		model,
		handle,
		"TipAccent",
		Vector3.new(0.16, 0.20, 0.16),
		CFrame.new(0, 5.96, 0),
		COLOR_TIP_ACCENT
	)

	-- Attachment obrigatório "RodTip" no último gomo ("Pole"), centralizado na argolinha da ponta
	local rodTip = Instance.new("Attachment")
	rodTip.Name = "RodTip"
	rodTip.Position = Vector3.new(0, 0.80, -0.13)
	rodTip.Parent = pole

	-- 4) 4 passadores vazados para a linha (3 peças cada = 12 peças)
	addHollowGuide(model, handle, "Guide1", 2.35, 0.13, 0.22, 0.22, 0.06, COLOR_GUIDE)
	addHollowGuide(model, handle, "Guide2", 3.85, 0.10, 0.17, 0.18, 0.05, COLOR_GUIDE)
	addHollowGuide(model, handle, "Guide3", 5.05, 0.07, 0.14, 0.15, 0.045, COLOR_GUIDE)
	addHollowGuide(model, handle, "TipEye", 6.06, 0.06, 0.13, 0.14, 0.045, COLOR_BRASS)

	-- 5) Linha de pesca passando do carretel pelos 4 passadores até a ponta + trecho solto (3 peças)
	local pSpool = Vector3.new(0, 0.80, -0.46)
	local pGuide1 = Vector3.new(0, 2.35, -0.24)
	local pTipEye = Vector3.new(0, 6.06, -0.13)
	local pDropEnd = Vector3.new(0, 4.65, -0.58)
	addLineSegment(model, handle, "LineSpoolToG1", pSpool, pGuide1, 0.036, COLOR_LINE)
	addLineSegment(model, handle, "LineGuidesToTip", pGuide1, pTipEye, 0.034, COLOR_LINE)
	if includeDropLine then
		addLineSegment(model, handle, "LineDrop", pTipEye, pDropEnd, 0.032, COLOR_LINE)
	end

	model.PrimaryPart = handle
	model.WorldPivot = CFrame.new()

	return model
end

return Wooden
