--!strict
-- Margem temática da área Gelo (neve, penhascos glaciais, estalagmites e pinheiros nevados).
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

local SHORE = Color3.fromHex("#B3E5FC")
local ICE_A = Color3.fromHex("#81D4FA")
local ICE_B = Color3.fromHex("#4FC3F7")
local ICE_C = Color3.fromHex("#29B6F6")
local SNOW_A = Color3.fromHex("#FFFFFF")
local SNOW_B = Color3.fromHex("#EAF7FF")
local SNOW_C = Color3.fromHex("#D7F0FF")
local AURORA = Color3.fromHex("#80F7FF")
local PINE_WOOD = Color3.fromHex("#5D4037")
local PINE_GREEN = Color3.fromHex("#2E7D6F")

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
	model.Name = "Bank_ice"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = ICE_A,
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
	cap("TerraceTop", 13.4, 112.4, 5.0, 1.2, SNOW_A)
	slab("Hill1Body", 112, 132, 20.6, ICE_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, SNOW_A)
	slab("Hill2Body", 132, 153, 37.6, ICE_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, SNOW_B)
	slab("Hill3Body", 153, 178, 56.6, ICE_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, SNOW_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, ICE_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, ICE_C, length + 0.8, false)

	-- Cachoeira congelada brilhante
	local fallZ = length * 0.2 * side
	box(
		"IceFall2",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 8.2),
		AURORA,
		Enum.Material.Neon,
		true
	)
	box(
		"IceFall1",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 8.2),
		AURORA,
		Enum.Material.Neon,
		true
	)

	-- Pinheiros nevados + cristais de gelo
	local function addSnowPine(px: number, py: number, pz: number, sc: number)
		local wx = side * px
		box("PineTrunk", CFrame.new(wx, py + 2.8 * sc, pz), Vector3.new(2.0, 5.6, 2.0) * sc, PINE_WOOD)
		box("PineTier1", CFrame.new(wx, py + 6.4 * sc, pz), Vector3.new(7.4, 2.6, 7.4) * sc, PINE_GREEN)
		box("PineSnow1", CFrame.new(wx, py + 7.9 * sc, pz), Vector3.new(6.8, 0.8, 6.8) * sc, SNOW_A)
		box("PineTier2", CFrame.new(wx, py + 9.4 * sc, pz), Vector3.new(5.2, 2.4, 5.2) * sc, PINE_GREEN)
		box("PineSnow2", CFrame.new(wx, py + 11.4 * sc, pz), Vector3.new(3.4, 2.0, 3.4) * sc, SNOW_A)
	end

	addSnowPine(22, 5.0, -length * 0.34, 1.1)
	addSnowPine(102, 5.0, length * 0.34, 1.2)
	addSnowPine(122, 22.0, -length * 0.16, 1.3)
	addSnowPine(143, 39.0, length * 0.24, 1.4)

	-- Espigões glaciais de gelo cristalino
	for i, sp in
		{
			{ x = 20, y = 5.0, z = length * 0.28, h = 11 },
			{ x = 144, y = 39.0, z = -length * 0.24, h = 18 },
			{ x = 165, y = 58.0, z = length * 0.18, h = 22 },
		}
	do
		box(
			"IceSpire_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h * 0.5, sp.z)
				* CFrame.Angles(0, math.rad(25 * i), math.rad(-8 * side)),
			Vector3.new(4.8, sp.h, 4.8),
			AURORA,
			Enum.Material.Neon,
			true
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
