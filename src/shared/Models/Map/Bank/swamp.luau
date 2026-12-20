--!strict
-- Margem temática da área Pântano (barro escuro, musgo, árvores retorcidas e cipós luminosos).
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

local SHORE = Color3.fromHex("#4E3B2C")
local MUD_A = Color3.fromHex("#3E2D23")
local MUD_B = Color3.fromHex("#32241C")
local MUD_C = Color3.fromHex("#261B15")
local MOSS_A = Color3.fromHex("#557A3B")
local MOSS_B = Color3.fromHex("#466630")
local MOSS_C = Color3.fromHex("#385226")
local BARK = Color3.fromHex("#3E2723")
local VINE_GLOW = Color3.fromHex("#B2FF59")
local SWAMP_FALL = Color3.fromHex("#76FF03")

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
	model.Name = "Bank_swamp"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = MUD_A,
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
	cap("TerraceTop", 13.4, 112.4, 5.0, 1.2, MOSS_A)
	slab("Hill1Body", 112, 132, 20.6, MUD_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, MOSS_A)
	slab("Hill2Body", 132, 153, 37.6, MUD_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, MOSS_B)
	slab("Hill3Body", 153, 178, 56.6, MUD_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, MOSS_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, MUD_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, MUD_C, length + 0.8, false)

	-- Cascata bioluminescente de pântano
	local fallZ = -length * 0.18 * side
	box(
		"SwampFall2",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 7.6),
		SWAMP_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"SwampFall1",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 7.6),
		SWAMP_FALL,
		Enum.Material.Neon,
		true
	)

	-- Árvores retorcidas de pântano com cipós Neon
	local function addSwampTree(px: number, py: number, pz: number, sc: number)
		local wx = side * px
		box("SwampRoot", CFrame.new(wx, py + 1.2 * sc, pz), Vector3.new(4.2, 2.4, 4.2) * sc, BARK)
		box("SwampTrunk", CFrame.new(wx, py + 5.6 * sc, pz), Vector3.new(2.4, 7.8, 2.4) * sc, BARK)
		box("SwampCanopy", CFrame.new(wx, py + 10.6 * sc, pz), Vector3.new(10.0, 3.4, 9.6) * sc, MOSS_B)
		box("SwampTop", CFrame.new(wx, py + 13.0 * sc, pz), Vector3.new(6.2, 2.2, 6.0) * sc, MOSS_A)
		box(
			"VineA",
			CFrame.new(wx - side * 3.8 * sc, py + 6.4 * sc, pz - 2.6 * sc),
			Vector3.new(0.8, 5.2, 0.8) * sc,
			VINE_GLOW,
			Enum.Material.Neon,
			true
		)
		box(
			"VineB",
			CFrame.new(wx + side * 3.6 * sc, py + 6.0 * sc, pz + 2.8 * sc),
			Vector3.new(0.8, 5.6, 0.8) * sc,
			VINE_GLOW,
			Enum.Material.Neon,
			true
		)
	end

	addSwampTree(21, 5.0, -length * 0.34, 1.05)
	addSwampTree(103, 5.0, length * 0.34, 1.15)
	addSwampTree(122, 22.0, length * 0.22, 1.25)
	addSwampTree(143, 39.0, -length * 0.24, 1.35)
	addSwampTree(164, 58.0, length * 0.16, 1.4)

	-- Orbes vagalume flutuando sobre a beira do pântano
	box(
		"FireflyA",
		CFrame.new(side * 16, 8.2, length * 0.12),
		Vector3.new(1.4, 1.4, 1.4),
		VINE_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"FireflyB",
		CFrame.new(side * 22, 9.5, -length * 0.10),
		Vector3.new(1.2, 1.2, 1.2),
		VINE_GLOW,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
