--!strict
-- Margem temática da área Galáxia / Cosmic (pedra lunar, crateras, asteroides e monólitos estelares).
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

local SHORE = Color3.fromHex("#455A64")
local SPACE_A = Color3.fromHex("#28194A")
local SPACE_B = Color3.fromHex("#1E123B")
local SPACE_C = Color3.fromHex("#140B2B")
local LUNAR_A = Color3.fromHex("#B0BEC5")
local LUNAR_B = Color3.fromHex("#90A4AE")
local LUNAR_C = Color3.fromHex("#78909C")
local NEON_GOLD = Color3.fromHex("#FFD54F")
local NEON_CYAN = Color3.fromHex("#00E5FF")
local NEON_VIOLET = Color3.fromHex("#B388FF")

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
	model.Name = "Bank_cosmic"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = SPACE_A,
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
	cap("TerraceTop", 13.4, 112.4, 5.0, 1.2, LUNAR_A)
	slab("Hill1Body", 112, 132, 20.6, SPACE_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, LUNAR_A)
	slab("Hill2Body", 132, 153, 37.6, SPACE_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, LUNAR_B)
	slab("Hill3Body", 153, 178, 56.6, SPACE_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, LUNAR_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, SPACE_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, SPACE_C, length + 0.8, false)

	-- Cascata estelar brilhante
	local fallZ = -length * 0.18 * side
	box(
		"StarFall2",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 7.6),
		NEON_VIOLET,
		Enum.Material.Neon,
		true
	)
	box(
		"StarFall1",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 7.6),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)

	-- Crateras lunares na borda + monólitos galácticos + asteroides flutuantes
	box("CraterRim", CFrame.new(side * 22, 5.6, length * 0.30), Vector3.new(8.5, 1.2, 8.5), LUNAR_C)
	box("CraterCore", CFrame.new(side * 22, 5.9, length * 0.30), Vector3.new(5.0, 0.7, 5.0), SPACE_B)

	for i, sp in
		{
			{ x = 20, y = 5.0, z = -length * 0.34, h = 15, col = NEON_GOLD },
			{ x = 103, y = 5.0, z = length * 0.32, h = 17, col = NEON_CYAN },
			{ x = 122, y = 22.0, z = length * 0.20, h = 21, col = NEON_VIOLET },
			{ x = 143, y = 39.0, z = -length * 0.24, h = 24, col = NEON_GOLD },
		}
	do
		box(
			"StarMonolith_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h * 0.5, sp.z),
			Vector3.new(4.2, sp.h, 4.2),
			SPACE_A
		)
		box(
			"StarBand_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h * 0.7, sp.z),
			Vector3.new(4.8, 1.6, 4.8),
			sp.col,
			Enum.Material.Neon,
			true
		)
		box(
			"StarGem_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h + 2.4, sp.z) * CFrame.Angles(math.rad(45), math.rad(45), 0),
			Vector3.new(3.0, 3.0, 3.0),
			sp.col,
			Enum.Material.Neon,
			true
		)
	end

	-- Asteroides flutuando sobre os picos galácticos
	box(
		"AsteroidA",
		CFrame.new(side * 150, 74, length * 0.16) * CFrame.Angles(math.rad(20), math.rad(35), 0),
		Vector3.new(9, 7, 8),
		LUNAR_B
	)
	box(
		"AsteroidRing",
		CFrame.new(side * 150, 74, length * 0.16) * CFrame.Angles(math.rad(18), 0, math.rad(-14)),
		Vector3.new(15, 1.2, 15),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)
	box(
		"AsteroidB",
		CFrame.new(side * 168, 82, -length * 0.20) * CFrame.Angles(math.rad(30), math.rad(15), 0),
		Vector3.new(7, 6, 7),
		LUNAR_C
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
