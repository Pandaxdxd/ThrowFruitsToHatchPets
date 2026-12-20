--!strict
-- Modelo LEGO/voxel do Dado Cósmico (galáctico violeta + 8 vértices Neon + estrelas + anel orbital).
-- Pivô no centro (0, 0, 0), 1×1×1 stud de núcleo. PrimaryPart = "Body".
-- Total: 22 peças (ou 16 peças com params.DynamicFace = true para uso com SurfaceGui dinâmico).

local CosmicDie = {}

local COLOR_FRAME = Color3.fromHex("#2B1266")
local COLOR_FACE = Color3.fromHex("#7B4DFF")
local COLOR_STAR = Color3.fromHex("#FFF59D")
local COLOR_CYAN = Color3.fromHex("#00E5FF")
local COLOR_ORCHID = Color3.fromHex("#EA80FC")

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

function CosmicDie.build(params: { [string]: any }?): Model
	local opts = params or {}
	local faceCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_FACE
	local frameCol = if typeof(opts.Color) == "Color3"
		then faceCol:Lerp(Color3.new(0, 0, 0), 0.55)
		else COLOR_FRAME
	local starCol: Color3 = if typeof(opts.PipColor) == "Color3" then opts.PipColor else COLOR_STAR
	local dynamicFace = opts.DynamicFace == true

	local model = Instance.new("Model")
	model.Name = "cosmic"

	-- Corpo chanfrado galáctico (4 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.88, 0.88, 0.88), CFrame.new(), frameCol)
	addBlock(model, body, "FaceAxisX", Vector3.new(1.00, 0.78, 0.78), CFrame.new(), faceCol)
	addBlock(model, body, "FaceAxisY", Vector3.new(0.78, 1.00, 0.78), CFrame.new(), faceCol)
	addBlock(model, body, "FaceAxisZ", Vector3.new(0.78, 0.78, 1.00), CFrame.new(), faceCol)

	-- 8 vértices estelares Neon alternando ouro-estrela e ciano (8 peças)
	local vIdx = 1
	local cornerRot = CFrame.Angles(math.rad(45), math.rad(45), 0)
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local col = if vIdx % 2 == 1 then starCol else COLOR_CYAN
				addBlock(
					model,
					body,
					"StarCorner" .. vIdx,
					Vector3.new(0.14, 0.14, 0.14),
					CFrame.new(sx * 0.40, sy * 0.40, sz * 0.40) * cornerRot,
					col,
					true
				)
				vIdx += 1
			end
		end
	end

	-- Anel orbital vazado inclinado ao redor do dado (4 barras Neon)
	local ringTilt = CFrame.Angles(math.rad(22), 0, math.rad(-18))
	addBlock(
		model,
		body,
		"OrbitRingF",
		Vector3.new(1.52, 0.07, 0.07),
		ringTilt * CFrame.new(0, 0, -0.74),
		COLOR_CYAN,
		true
	)
	addBlock(
		model,
		body,
		"OrbitRingB",
		Vector3.new(1.52, 0.07, 0.07),
		ringTilt * CFrame.new(0, 0, 0.74),
		COLOR_ORCHID,
		true
	)
	addBlock(
		model,
		body,
		"OrbitRingL",
		Vector3.new(0.07, 0.07, 1.48),
		ringTilt * CFrame.new(-0.74, 0, 0),
		COLOR_CYAN,
		true
	)
	addBlock(
		model,
		body,
		"OrbitRingR",
		Vector3.new(0.07, 0.07, 1.48),
		ringTilt * CFrame.new(0.74, 0, 0),
		COLOR_ORCHID,
		true
	)

	-- 6 estrelas douradas Neon no centro de cada face (omitidas em DynamicFace = true)
	if not dynamicFace then
		local d = 0.505
		addBlock(
			model,
			body,
			"FaceStar_F",
			Vector3.new(0.28, 0.28, 0.045),
			CFrame.new(0, 0, -d) * CFrame.Angles(0, 0, math.rad(45)),
			starCol,
			true
		)
		addBlock(
			model,
			body,
			"FaceStar_B",
			Vector3.new(0.28, 0.28, 0.045),
			CFrame.new(0, 0, d) * CFrame.Angles(0, 0, math.rad(45)),
			starCol,
			true
		)
		addBlock(
			model,
			body,
			"FaceStar_T",
			Vector3.new(0.28, 0.045, 0.28),
			CFrame.new(0, d, 0) * CFrame.Angles(0, math.rad(45), 0),
			starCol,
			true
		)
		addBlock(
			model,
			body,
			"FaceStar_D",
			Vector3.new(0.28, 0.045, 0.28),
			CFrame.new(0, -d, 0) * CFrame.Angles(0, math.rad(45), 0),
			starCol,
			true
		)
		addBlock(
			model,
			body,
			"FaceStar_R",
			Vector3.new(0.045, 0.28, 0.28),
			CFrame.new(d, 0, 0) * CFrame.Angles(math.rad(45), 0, 0),
			starCol,
			true
		)
		addBlock(
			model,
			body,
			"FaceStar_L",
			Vector3.new(0.045, 0.28, 0.28),
			CFrame.new(-d, 0, 0) * CFrame.Angles(math.rad(45), 0, 0),
			starCol,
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

return CosmicDie
