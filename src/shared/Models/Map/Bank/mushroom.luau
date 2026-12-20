--!strict
-- Margem temática da área Floresta de Cogumelos (cogumelos gigantes vermelhos e roxos brilhantes).
-- Sem frestas entre trechos. Pivô em (0, 0, 0) na beira da água. Limite <= 150 peças.

local Bank = {}

export type Params = {
	Length: number?,
	Side: number?,
}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local SHORE = Color3.fromHex("#A68B6B")
local SOIL_A = Color3.fromHex("#6D4C41")
local SOIL_B = Color3.fromHex("#5D4037")
local SOIL_C = Color3.fromHex("#4E342E")
local TOP_A = Color3.fromHex("#7CB342")
local TOP_B = Color3.fromHex("#689F38")
local TOP_C = Color3.fromHex("#558B2F")
local STEM = Color3.fromHex("#FFF3E0")
local CAP_RED = Color3.fromHex("#E53935")
local CAP_PURPLE = Color3.fromHex("#AB47BC")
local SPOT_WHITE = Color3.fromHex("#FFFFFF")
local SPORE_GLOW = Color3.fromHex("#FFE082")

local function addPart(model: Model, root: BasePart?, spec: BlockSpec): Part
	local part = Instance.new("Part")
	part.Name = spec.Name
	part.Size = spec.Size
	part.CFrame = spec.CFrame
	part.Color = spec.Color
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true

	local mat = spec.Material or Enum.Material.Plastic
	part.Material = mat
	if mat == Enum.Material.Plastic and not spec.Smooth then
		part.TopSurface = Enum.SurfaceType.Studs
		part.BottomSurface = Enum.SurfaceType.Inlet
	else
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	end
	part.FrontSurface = Enum.SurfaceType.Smooth
	part.BackSurface = Enum.SurfaceType.Smooth
	part.LeftSurface = Enum.SurfaceType.Smooth
	part.RightSurface = Enum.SurfaceType.Smooth
	if spec.Collide then
		part:SetAttribute("Collide", true)
	end
	part.Parent = model
	if root then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	return part
end

function Bank.build(params: Params?): Model
	local length = if params and type(params.Length) == "number" then math.max(params.Length, 20) else 100
	local side = if params and params.Side == -1 then -1 else 1
	local bottomY = -12.0

	local model = Instance.new("Model")
	model.Name = "Bank_mushroom"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = SOIL_A,
		Collide = true,
	})
	model.PrimaryPart = root

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		col: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, root, {
			Name = name,
			CFrame = cf,
			Size = size,
			Color = col,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	local function slab(
		name: string,
		x0: number,
		x1: number,
		topY: number,
		col: Color3,
		zLen: number,
		collide: boolean
	)
		local h = topY - bottomY
		box(
			name,
			CFrame.new(cx(x0, x1), (topY + bottomY) * 0.5, 0),
			Vector3.new(x1 - x0, h, zLen),
			col,
			nil,
			false,
			collide
		)
	end

	local function cap(name: string, x0: number, x1: number, topY: number, thick: number, col: Color3)
		box(
			name,
			CFrame.new(cx(x0, x1), topY - thick * 0.5, 0),
			Vector3.new(x1 - x0, thick, length),
			col,
			nil,
			false,
			true
		)
	end

	slab("Shore", 0, 14, 0.6, SHORE, length, true)
	cap("TerraceTop", 13.4, 112.4, 5.0, 1.2, TOP_A)
	slab("Hill1Body", 112, 132, 20.6, SOIL_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, TOP_A)
	slab("Hill2Body", 132, 153, 37.6, SOIL_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, TOP_B)
	slab("Hill3Body", 153, 178, 56.6, SOIL_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, TOP_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, SOIL_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, SOIL_C, length + 0.8, false)

	-- Cogumelos gigantes voxel com pintinhas brancas e brilho sob o chapéu!
	local function addToadstool(px: number, py: number, pz: number, sc: number, capCol: Color3)
		local wx = side * px
		box("MushStem", CFrame.new(wx, py + 4.4 * sc, pz), Vector3.new(3.2, 8.8, 3.2) * sc, STEM)
		box(
			"MushGills",
			CFrame.new(wx, py + 8.6 * sc, pz),
			Vector3.new(7.4, 1.1, 7.4) * sc,
			SPORE_GLOW,
			Enum.Material.Neon,
			true
		)
		box("MushCapLow", CFrame.new(wx, py + 10.2 * sc, pz), Vector3.new(9.6, 2.4, 9.6) * sc, capCol)
		box("MushCapTop", CFrame.new(wx, py + 12.2 * sc, pz), Vector3.new(6.0, 1.8, 6.0) * sc, capCol)
		box(
			"MushSpotA",
			CFrame.new(wx - side * 2.6 * sc, py + 11.6 * sc, pz - 2.2 * sc),
			Vector3.new(1.8, 0.5, 1.8) * sc,
			SPOT_WHITE,
			nil,
			true
		)
		box(
			"MushSpotB",
			CFrame.new(wx + side * 2.4 * sc, py + 11.6 * sc, pz + 2.4 * sc),
			Vector3.new(1.8, 0.5, 1.8) * sc,
			SPOT_WHITE,
			nil,
			true
		)
	end

	addToadstool(21, 5.0, -length * 0.34, 1.0, CAP_RED)
	addToadstool(20, 5.0, length * 0.32, 0.85, CAP_PURPLE)
	addToadstool(102, 5.0, length * 0.34, 1.15, CAP_RED)
	addToadstool(122, 22.0, -length * 0.18, 1.35, CAP_PURPLE)
	addToadstool(143, 39.0, length * 0.22, 1.5, CAP_RED)
	addToadstool(164, 58.0, -length * 0.22, 1.55, CAP_PURPLE)

	-- Cascata dourada de esporos luminosos
	local fallZ = length * 0.16 * side
	box(
		"SporeFall2",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.6, 17.6, 6.8),
		SPORE_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"SporeFall1",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.6, 17.4, 6.8),
		SPORE_GLOW,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
