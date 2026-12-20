--!strict
-- Modelo LEGO/voxel do Dado Comum (ardósia marinha chanfrada com 21 bolinhas 3D nas 6 faces).
-- Pivô no centro (0, 0, 0), 1×1×1 stud. PrimaryPart = "Body".
-- Total: 25 peças (ou 4 peças com params.DynamicFace = true para uso com SurfaceGui dinâmico).

local CommonDie = {}

local COLOR_FRAME = Color3.fromHex("#252A3B")
local COLOR_FACE = Color3.fromHex("#3A3F55")
local COLOR_PIP = Color3.fromHex("#FFFFFF")

local PIP_2D: { [number]: { { number } } } = {
	[1] = { { 0, 0 } },
	[2] = { { -0.20, 0.20 }, { 0.20, -0.20 } },
	[3] = { { -0.21, 0.21 }, { 0, 0 }, { 0.21, -0.21 } },
	[4] = { { -0.20, 0.20 }, { 0.20, 0.20 }, { -0.20, -0.20 }, { 0.20, -0.20 } },
	[5] = { { -0.21, 0.21 }, { 0.21, 0.21 }, { 0, 0 }, { -0.21, -0.21 }, { 0.21, -0.21 } },
	[6] = {
		{ -0.20, 0.23 },
		{ 0.20, 0.23 },
		{ -0.20, 0 },
		{ 0.20, 0 },
		{ -0.20, -0.23 },
		{ 0.20, -0.23 },
	},
}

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

local function addFacePips(parent: Model, primary: BasePart, face: string, count: number, color: Color3)
	local pts = PIP_2D[count] or PIP_2D[1]
	local s = 0.13
	local t = 0.045
	local d = 0.505
	for i, pt in pts do
		local u, v = pt[1], pt[2]
		local pos: Vector3
		local sz: Vector3
		if face == "-Z" then
			pos = Vector3.new(u, v, -d)
			sz = Vector3.new(s, s, t)
		elseif face == "+Z" then
			pos = Vector3.new(-u, v, d)
			sz = Vector3.new(s, s, t)
		elseif face == "+Y" then
			pos = Vector3.new(u, d, -v)
			sz = Vector3.new(s, t, s)
		elseif face == "-Y" then
			pos = Vector3.new(u, -d, v)
			sz = Vector3.new(s, t, s)
		elseif face == "+X" then
			pos = Vector3.new(d, v, u)
			sz = Vector3.new(t, s, s)
		else
			pos = Vector3.new(-d, v, -u)
			sz = Vector3.new(t, s, s)
		end
		addBlock(parent, primary, "Pip_" .. face .. "_" .. i, sz, CFrame.new(pos), color)
	end
end

-- Monta e devolve o Model do Dado Comum (sem Parent).
-- params opcionais:
--   Color: Color3?        — sobrescreve a cor das faces
--   PipColor: Color3?     — sobrescreve a cor das bolinhas
--   DynamicFace: boolean? — se true, omite os pips 3D estáticos para receber SurfaceGui dinâmico
--   Scale: number?        — escala uniforme opcional (padrão 1 = 1×1×1 stud)
function CommonDie.build(params: { [string]: any }?): Model
	local opts = params or {}
	local faceCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_FACE
	local frameCol = if typeof(opts.Color) == "Color3"
		then faceCol:Lerp(Color3.new(0, 0, 0), 0.34)
		else COLOR_FRAME
	local pipCol: Color3 = if typeof(opts.PipColor) == "Color3" then opts.PipColor else COLOR_PIP
	local dynamicFace = opts.DynamicFace == true

	local model = Instance.new("Model")
	model.Name = "common"

	-- Corpo chanfrado em 3 eixos (4 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.88, 0.88, 0.88), CFrame.new(), frameCol)
	addBlock(model, body, "FaceAxisX", Vector3.new(1.00, 0.78, 0.78), CFrame.new(), faceCol)
	addBlock(model, body, "FaceAxisY", Vector3.new(0.78, 1.00, 0.78), CFrame.new(), faceCol)
	addBlock(model, body, "FaceAxisZ", Vector3.new(0.78, 0.78, 1.00), CFrame.new(), faceCol)

	-- 21 bolinhas 3D nas 6 faces (faces opostas somam 7)
	if not dynamicFace then
		addFacePips(model, body, "-Z", 5, pipCol)
		addFacePips(model, body, "+Z", 2, pipCol)
		addFacePips(model, body, "+Y", 6, pipCol)
		addFacePips(model, body, "-Y", 1, pipCol)
		addFacePips(model, body, "+X", 3, pipCol)
		addFacePips(model, body, "-X", 4, pipCol)
	end

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return CommonDie
