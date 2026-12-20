--!strict
-- Margem temática da área Bambu (sem frestas entre trechos).
-- Pivô na beira da água (X local 0), no nível da água (y = 0), meio do comprimento Length.
-- Limite <= 150 peças.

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

local SHORE = Color3.fromHex("#D7C39A")
local DIRT_A = Color3.fromHex("#6D4C41")
local DIRT_B = Color3.fromHex("#5A3E35")
local DIRT_C = Color3.fromHex("#4A322B")
local TOP_A = Color3.fromHex("#43A047")
local TOP_B = Color3.fromHex("#388E3C")
local TOP_C = Color3.fromHex("#2E7D32")
local BAMBOO_A = Color3.fromHex("#66BB6A")
local BAMBOO_B = Color3.fromHex("#4CAF50")
local BAMBOO_NODE = Color3.fromHex("#C5E1A5")
local LEAF_DARK = Color3.fromHex("#1B5E20")
local ROCK = Color3.fromHex("#757575")
local WATER_FALL = Color3.fromHex("#4DD0E1")
local LANTERN_GLOW = Color3.fromHex("#FFF59D")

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
	model.Name = "Bank_bamboo"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = DIRT_A,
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
	slab("Hill1Body", 112, 132, 20.6, DIRT_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, TOP_A)
	slab("Hill2Body", 132, 153, 37.6, DIRT_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, TOP_B)
	slab("Hill3Body", 153, 178, 56.6, DIRT_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, TOP_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, DIRT_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, DIRT_C, length + 0.8, false)

	-- Saliência + cascata jade
	local outcropZ = -length * 0.24 * side
	box(
		"HillOutcrop",
		CFrame.new(cx(104, 113), 8.2, outcropZ),
		Vector3.new(9, 15, length * 0.32),
		DIRT_B,
		nil,
		false,
		true
	)
	box(
		"HillOutcropTop",
		CFrame.new(cx(103.5, 113.5), 16.3, outcropZ),
		Vector3.new(10, 1.3, length * 0.33),
		TOP_B,
		nil,
		false,
		true
	)

	local fallZ = length * 0.2 * side
	box(
		"JadeFallTop",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 7.6),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"JadeFallShelf",
		CFrame.new(cx(111.5, 132.5), 22.35, fallZ),
		Vector3.new(21.0, 0.9, 8.0),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"JadeFallLow",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 7.6),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)

	-- Touceiras de bambu articuladas nos degraus e bordas
	local function addBambooClump(px: number, py: number, pz: number, sc: number)
		local wx = side * px
		local stalks = {
			{ dx = -1.8, dz = -1.4, h = 18, col = BAMBOO_A },
			{ dx = 1.8, dz = 1.2, h = 23, col = BAMBOO_B },
			{ dx = 0.2, dz = -1.6, h = 15, col = BAMBOO_A },
		}
		for _, st in stalks do
			local sx = wx + side * st.dx * sc
			local sz = pz + st.dz * sc
			local h = st.h * sc
			box("BambooStalk", CFrame.new(sx, py + h * 0.5, sz), Vector3.new(1.2 * sc, h, 1.2 * sc), st.col)
			box(
				"BambooNode",
				CFrame.new(sx, py + h * 0.45, sz),
				Vector3.new(1.55 * sc, 0.5 * sc, 1.55 * sc),
				BAMBOO_NODE
			)
			box(
				"BambooLeaf",
				CFrame.new(sx, py + h + 0.8 * sc, sz),
				Vector3.new(4.4 * sc, 1.8 * sc, 4.4 * sc),
				LEAF_DARK
			)
		end
	end

	addBambooClump(22, 5.0, -length * 0.34, 1.05)
	addBambooClump(102, 5.0, length * 0.34, 1.15)
	addBambooClump(122, 22.0, -length * 0.14, 1.2)
	addBambooClump(143, 39.0, length * 0.22, 1.3)
	addBambooClump(164, 58.0, -length * 0.22, 1.35)

	-- Pedras musgosas e lanterna zen
	box("ZenRock", CFrame.new(side * 19, 6.3, length * 0.28), Vector3.new(6.0, 2.8, 6.2), ROCK)
	box("ZenRockCap", CFrame.new(side * 19, 7.9, length * 0.28), Vector3.new(5.4, 0.7, 5.6), TOP_A)
	box("BambooLanternBase", CFrame.new(side * 20, 6.6, -length * 0.08), Vector3.new(2.2, 3.2, 2.2), ROCK)
	box(
		"BambooLanternGlow",
		CFrame.new(side * 20, 9.0, -length * 0.08),
		Vector3.new(1.6, 1.8, 1.6),
		LANTERN_GLOW,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
