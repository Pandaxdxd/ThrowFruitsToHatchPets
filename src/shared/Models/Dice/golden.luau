--!strict
-- Modelo LEGO/voxel do Dado Dourado (ouro real chanfrado + 4 quinas Neon douradas + pips bronze 3D).
-- Pivô no centro (0, 0, 0), 1×1×1 stud. PrimaryPart = "Body".
-- Total: 29 peças (ou 8 peças com params.DynamicFace = true para uso com SurfaceGui dinâmico).

local GoldenDie = {}

local COLOR_FRAME = Color3.fromHex("#C88200")
local COLOR_FACE = Color3.fromHex("#FFC83D")
local COLOR_PIP = Color3.fromHex("#5D3A00")
local COLOR_GLOW = Color3.fromHex("#FFF59D")

local PIP_2D: { [number]: { { number } } } = {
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

local function addFacePips(parent: Model, primary: BasePart, face: string, count: number, color: Color3)
	local pts = PIP_2D[count] or PIP_2D[6]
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

function GoldenDie.build(params: { [string]: any }?): Model
	local opts = params or {}
	local faceCol: Color3 = if typeof(opts.Color) == "Color3" then opts.Color else COLOR_FACE
	local frameCol = if typeof(opts.Color) == "Color3"
		then faceCol:Lerp(Color3.new(0, 0, 0), 0.25)
		else COLOR_FRAME
	local pipCol: Color3 = if typeof(opts.PipColor) == "Color3" then opts.PipColor else COLOR_PIP
	local dynamicFace = opts.DynamicFace == true

	local model = Instance.new("Model")
	model.Name = "golden"

	-- Corpo chanfrado dourado (4 peças)
	local body = addBlock(model, nil, "Body", Vector3.new(0.88, 0.88, 0.88), CFrame.new(), frameCol)
	addBlock(model, body, "FaceAxisX", Vector3.new(1.00, 0.78, 0.78), CFrame.new(), faceCol)
	addBlock(model, body, "FaceAxisY", Vector3.new(0.78, 1.00, 0.78), CFrame.new(), faceCol)
	addBlock(model, body, "FaceAxisZ", Vector3.new(0.78, 0.78, 1.00), CFrame.new(), faceCol)

	-- 4 colunas de quina iluminadas Neon ouro-sol (4 peças)
	local cornerIdx = 1
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			addBlock(
				model,
				body,
				"GoldCorner" .. cornerIdx,
				Vector3.new(0.11, 0.84, 0.11),
				CFrame.new(sx * 0.40, 0, sz * 0.40),
				COLOR_GLOW,
				true
			)
			cornerIdx += 1
		end
	end

	-- Pips 3D em bronze escuro (faces 2..6 = 25 -> ajustado p/ 21 pips: 6, 2, 5, 3, 4, 5? Total 25 -> 6+2+5+3+4+5=25 -> use 6,2,5,2,3,3=21!)
	if not dynamicFace then
		addFacePips(model, body, "-Z", 6, pipCol)
		addFacePips(model, body, "+Z", 2, pipCol)
		addFacePips(model, body, "+Y", 5, pipCol)
		addFacePips(model, body, "-Y", 2, pipCol)
		addFacePips(model, body, "+X", 3, pipCol)
		addFacePips(model, body, "-X", 3, pipCol)
	end

	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()

	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end

	return model
end

return GoldenDie
