--!strict
-- Margem temática da área Vulcão (rocha vulcânica, obsidiana e cascatas de lava Neon).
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

local SHORE = Color3.fromHex("#4E342E")
local ROCK_A = Color3.fromHex("#2B201E")
local ROCK_B = Color3.fromHex("#1F1716")
local ROCK_C = Color3.fromHex("#171110")
local TOP_A = Color3.fromHex("#3E2723")
local TOP_B = Color3.fromHex("#2F1E1B")
local TOP_C = Color3.fromHex("#241715")
local BASALT = Color3.fromHex("#212121")
local LAVA_A = Color3.fromHex("#FF5722")
local LAVA_B = Color3.fromHex("#FF9100")
local LAVA_HOT = Color3.fromHex("#FFF176")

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
	model.Name = "Bank_volcano"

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

	-- Cascata de lava Neon descendo todos os 3 degraus até uma poça no patamar!
	local fallZ = -length * 0.18 * side
	box(
		"LavaFall3",
		CFrame.new(cx(151.5, 154.2), 48.6, fallZ),
		Vector3.new(2.8, 19.2, 8.6),
		LAVA_A,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaShelf2",
		CFrame.new(cx(131.5, 153.5), 39.35, fallZ),
		Vector3.new(22.0, 0.9, 9.0),
		LAVA_B,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaFall2",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 8.6),
		LAVA_A,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaShelf1",
		CFrame.new(cx(111.5, 132.5), 22.35, fallZ),
		Vector3.new(21.0, 0.9, 9.0),
		LAVA_B,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaFall1",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 8.6),
		LAVA_A,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaPool",
		CFrame.new(cx(100, 111), 5.2, fallZ),
		Vector3.new(11, 0.6, 13),
		LAVA_HOT,
		Enum.Material.Neon,
		true
	)

	-- Espigões de basalto vulcânico e fissuras incandescentes
	local spires = {
		{ x = 21, y = 5.0, z = -length * 0.34, h = 12, w = 5.2 },
		{ x = 24, y = 5.0, z = length * 0.34, h = 9, w = 4.6 },
		{ x = 104, y = 5.0, z = length * 0.30, h = 14, w = 6.2 },
		{ x = 122, y = 22.0, z = length * 0.24, h = 16, w = 7.4 },
		{ x = 143, y = 39.0, z = -length * 0.30, h = 20, w = 8.4 },
		{ x = 165, y = 58.0, z = length * 0.26, h = 22, w = 9.4 },
	}
	for i, sp in spires do
		box(
			"BasaltSpire_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h * 0.5, sp.z),
			Vector3.new(sp.w, sp.h, sp.w),
			BASALT
		)
		box(
			"MagmaTip_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h + 1.0, sp.z),
			Vector3.new(sp.w * 0.5, 2.0, sp.w * 0.5),
			LAVA_B,
			Enum.Material.Neon,
			true
		)
	end

	-- Fissuras de lava na praia e na borda do patamar
	box(
		"MagmaCrackA",
		CFrame.new(side * 18, 5.15, length * 0.04),
		Vector3.new(4.2, 0.45, length * 0.24),
		LAVA_A,
		Enum.Material.Neon,
		true
	)
	box(
		"ShoreGlow",
		CFrame.new(side * 6, 0.85, -length * 0.25),
		Vector3.new(4.0, 0.5, length * 0.26),
		LAVA_B,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
