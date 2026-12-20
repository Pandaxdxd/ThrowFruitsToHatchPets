--!strict
-- Modelo LEGO/voxel do Dado Diamante (cristal azul-gelo + núcleo safira + 8 vértices Neon + 6 gemas).
-- Pivô no centro (0, 0, 0), 1×1×1 stud. PrimaryPart = "Body".
-- Total: 24 peças (ou 12 peças com params.DynamicFace = true para uso com SurfaceGui dinâmico).

local DiamondDie = {}

local COLOR_FRAME = Color3.fromHex("#0D3B66")
local COLOR_FACE = Color3.fromHex("#6FD3FF")
local COLOR_CRYSTAL = Color3.fromHex("#E1F5FE")
local COLOR_WHITE = Color3.fromHex("#FFFFFF")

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

function DiamondDie.build(params: { [string]: any }?): Model
	local opts = params or {}
	local faceCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_FACE
	local frameCol: Color3 = if typeof(opts.PipColor) == "Color3" then opts.PipColor else COLOR_FRAME
	local dynamicFace = opts.DynamicFace == true

	local model = Instance.new("Model")
	model.Name = "diamond"

	-- Corpo chanfrado cristal azul-gelo com núcleo safira (4 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.88, 0.88, 0.88), CFrame.new(), frameCol)
	addBlock(model, body, "FaceAxisX", Vector3.new(1.00, 0.78, 0.78), CFrame.new(), faceCol)
	addBlock(model, body, "FaceAxisY", Vector3.new(0.78, 1.00, 0.78), CFrame.new(), faceCol)
	addBlock(model, body, "FaceAxisZ", Vector3.new(0.78, 0.78, 1.00), CFrame.new(), faceCol)

	-- 8 vértices lapidados brilhando em cristal Neon (8 peças)
	local vIdx = 1
	local cornerRot = CFrame.Angles(math.rad(45), math.rad(45), 0)
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				addBlock(
					model,
					body,
					"CrystalCorner" .. vIdx,
					Vector3.new(0.15, 0.15, 0.15),
					CFrame.new(sx * 0.39, sy * 0.39, sz * 0.39) * cornerRot,
					COLOR_CRYSTAL,
					true
				)
				vIdx += 1
			end
		end
	end

	-- 6 emblemas diamante em 2 camadas nas faces (12 peças, omitidos em DynamicFace = true)
	if not dynamicFace then
		local d1, d2 = 0.50, 0.52
		local faceSpecs = {
			{
				name = "F",
				p1 = Vector3.new(0, 0, -d1),
				p2 = Vector3.new(0, 0, -d2),
				s1 = Vector3.new(0.34, 0.34, 0.04),
				s2 = Vector3.new(0.16, 0.16, 0.04),
				rot = CFrame.Angles(0, 0, math.rad(45)),
			},
			{
				name = "B",
				p1 = Vector3.new(0, 0, d1),
				p2 = Vector3.new(0, 0, d2),
				s1 = Vector3.new(0.34, 0.34, 0.04),
				s2 = Vector3.new(0.16, 0.16, 0.04),
				rot = CFrame.Angles(0, 0, math.rad(45)),
			},
			{
				name = "T",
				p1 = Vector3.new(0, d1, 0),
				p2 = Vector3.new(0, d2, 0),
				s1 = Vector3.new(0.34, 0.04, 0.34),
				s2 = Vector3.new(0.16, 0.04, 0.16),
				rot = CFrame.Angles(0, math.rad(45), 0),
			},
			{
				name = "D",
				p1 = Vector3.new(0, -d1, 0),
				p2 = Vector3.new(0, -d2, 0),
				s1 = Vector3.new(0.34, 0.04, 0.34),
				s2 = Vector3.new(0.16, 0.04, 0.16),
				rot = CFrame.Angles(0, math.rad(45), 0),
			},
			{
				name = "R",
				p1 = Vector3.new(d1, 0, 0),
				p2 = Vector3.new(d2, 0, 0),
				s1 = Vector3.new(0.04, 0.34, 0.34),
				s2 = Vector3.new(0.04, 0.16, 0.16),
				rot = CFrame.Angles(math.rad(45), 0, 0),
			},
			{
				name = "L",
				p1 = Vector3.new(-d1, 0, 0),
				p2 = Vector3.new(-d2, 0, 0),
				s1 = Vector3.new(0.04, 0.34, 0.34),
				s2 = Vector3.new(0.04, 0.16, 0.16),
				rot = CFrame.Angles(math.rad(45), 0, 0),
			},
		}
		for _, spec in faceSpecs do
			addBlock(model, body, "GemBase_" .. spec.name, spec.s1, CFrame.new(spec.p1) * spec.rot, frameCol)
			addBlock(
				model,
				body,
				"GemCore_" .. spec.name,
				spec.s2,
				CFrame.new(spec.p2) * spec.rot,
				COLOR_WHITE,
				true
			)
		end
	end

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return DiamondDie
