--!strict
-- Margem temática da área Caverna de Cristais (rocha ametista e torres de cristal Neon anguladas).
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

local SHORE = Color3.fromHex("#3D2B56")
local ROCK_A = Color3.fromHex("#2E223D")
local ROCK_B = Color3.fromHex("#241933")
local ROCK_C = Color3.fromHex("#1B1229")
local TOP_A = Color3.fromHex("#4A3B6B")
local TOP_B = Color3.fromHex("#3E2E5E")
local TOP_C = Color3.fromHex("#332452")
local CRYS_LILAC = Color3.fromHex("#CE93D8")
local CRYS_MAGENTA = Color3.fromHex("#EA80FC")
local CRYS_CYAN = Color3.fromHex("#80D8FF")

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
	model.Name = "Bank_crystal"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = ROCK_A,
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
	slab("Hill1Body", 112, 132, 20.6, ROCK_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, TOP_A)
	slab("Hill2Body", 132, 153, 37.6, ROCK_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, TOP_B)
	slab("Hill3Body", 153, 178, 56.6, ROCK_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, TOP_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, ROCK_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, ROCK_C, length + 0.8, false)

	-- Cachoeira prismática lilás/ciano
	local fallZ = length * 0.18 * side
	box(
		"PrismFall2",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 7.2),
		CRYS_CYAN,
		Enum.Material.Neon,
		true
	)
	box(
		"PrismFall1",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 7.2),
		CRYS_MAGENTA,
		Enum.Material.Neon,
		true
	)

	-- Aglomerados de cristais Neon inclinados brotando dos degraus
	local function addCrystalCluster(px: number, py: number, pz: number, sc: number)
		local wx = side * px
		box(
			"CrystalMain",
			CFrame.new(wx, py + 7.5 * sc, pz) * CFrame.Angles(0, math.rad(25), math.rad(14 * side)),
			Vector3.new(4.2, 16, 4.2) * sc,
			CRYS_MAGENTA,
			Enum.Material.Neon,
			true
		)
		box(
			"CrystalSubA",
			CFrame.new(wx - side * 2.4 * sc, py + 5.2 * sc, pz - 2.6 * sc)
				* CFrame.Angles(math.rad(-14), math.rad(40), math.rad(22 * side)),
			Vector3.new(3.0, 11, 3.0) * sc,
			CRYS_LILAC,
			Enum.Material.Neon,
			true
		)
		box(
			"CrystalSubB",
			CFrame.new(wx + side * 2.2 * sc, py + 4.8 * sc, pz + 2.8 * sc)
				* CFrame.Angles(math.rad(16), math.rad(15), math.rad(-10 * side)),
			Vector3.new(2.8, 10, 2.8) * sc,
			CRYS_CYAN,
			Enum.Material.Neon,
			true
		)
	end

	addCrystalCluster(21, 5.0, -length * 0.34, 0.9)
	addCrystalCluster(20, 5.0, length * 0.32, 0.8)
	addCrystalCluster(103, 5.0, length * 0.32, 1.05)
	addCrystalCluster(122, 22.0, -length * 0.18, 1.25)
	addCrystalCluster(143, 39.0, length * 0.24, 1.4)
	addCrystalCluster(164, 58.0, -length * 0.22, 1.55)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
