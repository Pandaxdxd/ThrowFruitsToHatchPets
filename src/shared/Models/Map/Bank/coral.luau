--!strict
-- Margem temática da área Recife de Corais (areia dourada, recifes coloridos e pérolas).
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

local SHORE = Color3.fromHex("#FFE8B6")
local SAND_A = Color3.fromHex("#E6C387")
local SAND_B = Color3.fromHex("#D4AF72")
local SAND_C = Color3.fromHex("#C29B5E")
local TOP_A = Color3.fromHex("#FFE0B2")
local TOP_B = Color3.fromHex("#FFD19A")
local TOP_C = Color3.fromHex("#FFBE80")
local CORAL_PINK = Color3.fromHex("#FF6F61")
local CORAL_ORANGE = Color3.fromHex("#FF9E40")
local CORAL_TEAL = Color3.fromHex("#26C6DA")
local CORAL_PURPLE = Color3.fromHex("#BA68C8")
local PEARL_GLOW = Color3.fromHex("#E0F7FA")
local AQUA_FALL = Color3.fromHex("#4DD0E1")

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
	model.Name = "Bank_coral"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = SAND_A,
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
	slab("Hill1Body", 112, 132, 20.6, SAND_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, TOP_A)
	slab("Hill2Body", 132, 153, 37.6, SAND_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, TOP_B)
	slab("Hill3Body", 153, 178, 56.6, SAND_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, TOP_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, SAND_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, SAND_C, length + 0.8, false)

	-- Cascata cristalina de recife
	local fallZ = -length * 0.18 * side
	box(
		"ReefFall2",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 8.0),
		AQUA_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"ReefShelf",
		CFrame.new(cx(111.5, 132.5), 22.35, fallZ),
		Vector3.new(21.0, 0.9, 8.4),
		AQUA_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"ReefFall1",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 8.0),
		AQUA_FALL,
		Enum.Material.Neon,
		true
	)

	-- Corais ramificados voxel em 4 cores vivas
	local function addCoral(px: number, py: number, pz: number, col: Color3, sc: number)
		local wx = side * px
		box("CoralStem", CFrame.new(wx, py + 3.2 * sc, pz), Vector3.new(2.2, 6.4, 2.2) * sc, col)
		box("CoralArmL", CFrame.new(wx, py + 5.8 * sc, pz - 2.4 * sc), Vector3.new(1.8, 4.8, 1.8) * sc, col)
		box("CoralArmR", CFrame.new(wx, py + 6.4 * sc, pz + 2.4 * sc), Vector3.new(1.8, 5.4, 1.8) * sc, col)
		box("CoralBar", CFrame.new(wx, py + 4.0 * sc, pz), Vector3.new(1.8, 1.6, 6.2) * sc, col)
	end

	addCoral(21, 5.0, -length * 0.34, CORAL_PINK, 1.1)
	addCoral(20, 5.0, length * 0.32, CORAL_TEAL, 1.0)
	addCoral(103, 5.0, length * 0.32, CORAL_ORANGE, 1.25)
	addCoral(122, 22.0, length * 0.22, CORAL_PURPLE, 1.4)
	addCoral(143, 39.0, -length * 0.24, CORAL_PINK, 1.55)
	addCoral(164, 58.0, length * 0.18, CORAL_TEAL, 1.6)

	-- Concha com pérola brilhante na praia
	box("ShellBase", CFrame.new(side * 8, 1.1, length * 0.12), Vector3.new(5.2, 1.4, 5.2), CORAL_PINK)
	box(
		"PearlOrb",
		CFrame.new(side * 8, 2.5, length * 0.12),
		Vector3.new(2.2, 2.2, 2.2),
		PEARL_GLOW,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
