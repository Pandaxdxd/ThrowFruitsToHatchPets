--!strict
-- Margem temática da área Deserto (dunas douradas, cânion de arenito, cactos e colunas).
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

local SHORE = Color3.fromHex("#FFE0A3")
local MESA_A = Color3.fromHex("#D99B4E")
local MESA_B = Color3.fromHex("#C47D3B")
local MESA_C = Color3.fromHex("#A8602D")
local TOP_A = Color3.fromHex("#FFD27F")
local TOP_B = Color3.fromHex("#F5BE62")
local TOP_C = Color3.fromHex("#E6A44B")
local CACTUS = Color3.fromHex("#388E3C")
local CACTUS_FLOWER = Color3.fromHex("#FF5252")
local RUIN_SAND = Color3.fromHex("#EBD2A0")
local GOLD_ACCENT = Color3.fromHex("#FFD54F")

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
	model.Name = "Bank_desert"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = MESA_A,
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
	slab("Hill1Body", 112, 132, 20.6, MESA_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, TOP_A)
	slab("Hill2Body", 132, 153, 37.6, MESA_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, TOP_B)
	slab("Hill3Body", 153, 178, 56.6, MESA_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, TOP_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, MESA_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, MESA_C, length + 0.8, false)

	-- Faixas de arenito estratificado nos paredões do cânion
	box("MesaStripe1", CFrame.new(side * 111.8, 12.5, 0), Vector3.new(0.8, 3.0, length), MESA_C)
	box("MesaStripe2", CFrame.new(side * 131.8, 30.0, 0), Vector3.new(0.8, 3.2, length), TOP_C)

	-- Cactos saguaro voxel com braços e flor no topo
	local function addCactus(px: number, py: number, pz: number, sc: number)
		local wx = side * px
		box("CactusStem", CFrame.new(wx, py + 4.8 * sc, pz), Vector3.new(2.0, 9.6, 2.0) * sc, CACTUS)
		box(
			"CactusArmL",
			CFrame.new(wx, py + 5.6 * sc, pz - 2.2 * sc),
			Vector3.new(1.5, 1.5, 2.6) * sc,
			CACTUS
		)
		box(
			"CactusUpL",
			CFrame.new(wx, py + 7.4 * sc, pz - 3.0 * sc),
			Vector3.new(1.5, 3.8, 1.5) * sc,
			CACTUS
		)
		box(
			"CactusArmR",
			CFrame.new(wx, py + 4.4 * sc, pz + 2.2 * sc),
			Vector3.new(1.5, 1.5, 2.6) * sc,
			CACTUS
		)
		box(
			"CactusUpR",
			CFrame.new(wx, py + 6.4 * sc, pz + 3.0 * sc),
			Vector3.new(1.5, 4.0, 1.5) * sc,
			CACTUS
		)
		box("CactusBloom", CFrame.new(wx, py + 10.0 * sc, pz), Vector3.new(1.2, 1.0, 1.2) * sc, CACTUS_FLOWER)
	end

	addCactus(21, 5.0, -length * 0.34, 1.0)
	addCactus(103, 5.0, length * 0.32, 1.15)
	addCactus(122, 22.0, -length * 0.16, 1.25)
	addCactus(143, 39.0, length * 0.24, 1.3)

	-- Pilares antigos de arenito + mini pirâmide no topo do cânion
	box("RuinPillarA", CFrame.new(side * 20, 10.5, length * 0.30), Vector3.new(3.4, 11, 3.4), RUIN_SAND)
	box("RuinPillarB", CFrame.new(side * 20, 8.5, length * 0.18), Vector3.new(3.4, 7, 3.4), RUIN_SAND)
	box("MiniPyr1", CFrame.new(side * 164, 62, -length * 0.18), Vector3.new(18, 8, 18), TOP_A)
	box("MiniPyr2", CFrame.new(side * 164, 69, -length * 0.18), Vector3.new(11, 6, 11), TOP_B)
	box(
		"MiniPyrTip",
		CFrame.new(side * 164, 74, -length * 0.18),
		Vector3.new(4, 4, 4),
		GOLD_ACCENT,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
