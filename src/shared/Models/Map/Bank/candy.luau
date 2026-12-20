--!strict
-- Margem temática da área Mundo dos Doces (glacê pastel, bengalas doces e pirulitos gigantes).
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

local SHORE = Color3.fromHex("#FFF3E0")
local WAFER_A = Color3.fromHex("#F5C396")
local WAFER_B = Color3.fromHex("#E8AE7D")
local WAFER_C = Color3.fromHex("#D69966")
local FROST_A = Color3.fromHex("#F8BBD0")
local FROST_B = Color3.fromHex("#F48FB1")
local FROST_C = Color3.fromHex("#FF80AB")
local WHITE = Color3.fromHex("#FFFFFF")
local MINT = Color3.fromHex("#80CBC4")
local CHERRY = Color3.fromHex("#FF4081")
local LEMON = Color3.fromHex("#FFF176")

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
	model.Name = "Bank_candy"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = WAFER_A,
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
	cap("TerraceTop", 13.4, 112.4, 5.0, 1.2, FROST_A)
	slab("Hill1Body", 112, 132, 20.6, WAFER_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, WHITE)
	slab("Hill2Body", 132, 153, 37.6, WAFER_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, FROST_B)
	slab("Hill3Body", 153, 178, 56.6, WAFER_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, FROST_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, WAFER_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, WAFER_C, length + 0.8, false)

	-- Cascata de calda rosa brilhante
	local fallZ = -length * 0.2 * side
	box(
		"SyrupFall2",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 8.2),
		CHERRY,
		Enum.Material.Neon,
		true
	)
	box(
		"SyrupShelf",
		CFrame.new(cx(111.5, 132.5), 22.35, fallZ),
		Vector3.new(21.0, 0.9, 8.6),
		CHERRY,
		Enum.Material.Neon,
		true
	)
	box(
		"SyrupFall1",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 8.2),
		CHERRY,
		Enum.Material.Neon,
		true
	)

	-- Pirulitos gigantes e bengalas doces
	local function addLollipop(px: number, py: number, pz: number, sc: number, col: Color3)
		local wx = side * px
		box("Stick", CFrame.new(wx, py + 5.5 * sc, pz), Vector3.new(1.1, 11, 1.1) * sc, WHITE)
		box("CandyDisc", CFrame.new(wx, py + 12.8 * sc, pz), Vector3.new(2.2, 7.0, 7.0) * sc, col)
		box("CandySwirl", CFrame.new(wx, py + 12.8 * sc, pz), Vector3.new(2.6, 3.4, 3.4) * sc, WHITE)
	end

	local function addCandyCane(px: number, py: number, pz: number, sc: number)
		local wx = side * px
		box("CaneA", CFrame.new(wx, py + 3.0 * sc, pz), Vector3.new(2.2, 6.0, 2.2) * sc, CHERRY)
		box("CaneB", CFrame.new(wx, py + 9.0 * sc, pz), Vector3.new(2.2, 6.0, 2.2) * sc, WHITE)
		box(
			"CaneHook",
			CFrame.new(wx - side * 2.2 * sc, py + 12.5 * sc, pz),
			Vector3.new(6.6, 2.2, 2.2) * sc,
			CHERRY
		)
		box(
			"CaneTip",
			CFrame.new(wx - side * 4.4 * sc, py + 10.4 * sc, pz),
			Vector3.new(2.2, 2.6, 2.2) * sc,
			WHITE
		)
	end

	addLollipop(21, 5.0, -length * 0.34, 1.0, CHERRY)
	addCandyCane(21, 5.0, length * 0.32, 1.0)
	addLollipop(103, 5.0, length * 0.34, 1.15, MINT)
	addCandyCane(122, 22.0, length * 0.22, 1.3)
	addLollipop(143, 39.0, -length * 0.24, 1.4, LEMON)
	addLollipop(164, 58.0, length * 0.18, 1.5, CHERRY)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
