--!strict
-- Margem temática da área Sakura (sem frestas entre trechos).
-- Pivô na beira da água (X local 0), no nível da água (y = 0), meio do comprimento Length.
-- Cresce para fora em X * Side (largura total 178 studs, topo do patamar y = 5, morro até y = 58).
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

local SHORE = Color3.fromHex("#F6DE9B")
local SHORE_WET = Color3.fromHex("#E6C980")
local DIRT_A = Color3.fromHex("#8D5B3E")
local DIRT_B = Color3.fromHex("#7A4E35")
local DIRT_C = Color3.fromHex("#6D4C41")
local TOP_A = Color3.fromHex("#8CD662")
local TOP_B = Color3.fromHex("#72C74B")
local TOP_C = Color3.fromHex("#5BB44C")
local ROCK = Color3.fromHex("#9E988E")
local BARK = Color3.fromHex("#6D4C41")
local PINK_A = Color3.fromHex("#FF8FC0")
local PINK_B = Color3.fromHex("#FFB7D5")
local PINK_C = Color3.fromHex("#FF6FB5")
local WATER_FALL = Color3.fromHex("#80E8FF")
local LANTERN_GLOW = Color3.fromHex("#FFE082")
local STONE_DARK = Color3.fromHex("#546E7A")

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
	model.Name = "Bank_sakura"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	-- Patamar principal (PrimaryPart, 14..112)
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

	-- 1) Perfil padronizado SEM FRESTAS (idêntico em todas as 14 margens e na ilha!)
	slab("Shore", 0, 14, 0.6, SHORE, length, true)
	cap("TerraceTop", 13.4, 112.4, 5.0, 1.2, TOP_A)
	slab("Hill1Body", 112, 132, 20.6, DIRT_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, TOP_A)
	slab("Hill2Body", 132, 153, 37.6, DIRT_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, TOP_B)
	slab("Hill3Body", 153, 178, 56.6, DIRT_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, TOP_C)

	-- Núcleo interno anti-fresta (recuado 0.3 em X/Y, estende length + 0.8 sem Z-fighting!)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, DIRT_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, DIRT_C, length + 0.8, false)

	-- 2) Saliências orgânicas + cachoeira clara descendo o paredão
	local outcropZ = length * 0.22 * side
	box(
		"HillOutcrop",
		CFrame.new(cx(103, 113), 8.2, outcropZ),
		Vector3.new(10, 15, length * 0.34),
		DIRT_B,
		nil,
		false,
		true
	)
	box(
		"HillOutcropTop",
		CFrame.new(cx(102.5, 113.5), 16.3, outcropZ),
		Vector3.new(11, 1.3, length * 0.35),
		TOP_B,
		nil,
		false,
		true
	)
	box(
		"ShoreStrip",
		CFrame.new(cx(1.5, 6.5), 0.9, -length * 0.2),
		Vector3.new(5, 0.9, length * 0.32),
		SHORE_WET
	)

	local fallZ = -length * 0.22 * side
	box(
		"WaterfallTop",
		CFrame.new(cx(130.5, 133.2), 30.8, fallZ),
		Vector3.new(2.8, 17.6, 8.2),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"WaterfallShelf",
		CFrame.new(cx(111.5, 132.5), 22.35, fallZ),
		Vector3.new(21.0, 0.9, 8.6),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"WaterfallLow",
		CFrame.new(cx(110.5, 113.2), 13.6, fallZ),
		Vector3.new(2.8, 17.4, 8.2),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)

	-- 3) Cerejeiras esculpidas nas bordas e degraus (miolo 32..96 livre para marcos/casas!)
	local function addSakura(px: number, py: number, pz: number, sc: number)
		local wx = side * px
		box("SakuraTrunk", CFrame.new(wx, py + 4.4 * sc, pz), Vector3.new(2.3, 8.8, 2.3) * sc, BARK)
		box("SakuraCanopyA", CFrame.new(wx, py + 10.2 * sc, pz), Vector3.new(9.2, 4.0, 8.8) * sc, PINK_A)
		box(
			"SakuraCanopyB",
			CFrame.new(wx - side * 2.8 * sc, py + 9.4 * sc, pz - 1.4 * sc),
			Vector3.new(5.6, 3.2, 5.2) * sc,
			PINK_B
		)
		box(
			"SakuraCanopyC",
			CFrame.new(wx + side * 2.8 * sc, py + 9.8 * sc, pz + 1.6 * sc),
			Vector3.new(5.4, 3.2, 5.0) * sc,
			PINK_C
		)
		box("SakuraTop", CFrame.new(wx, py + 13.0 * sc, pz), Vector3.new(5.8, 2.6, 5.6) * sc, PINK_B)
	end

	addSakura(22, 5.0, -length * 0.34, 1.05)
	addSakura(102, 5.0, length * 0.34, 1.15)
	addSakura(122, 22.0, -length * 0.04, 1.2)
	addSakura(143, 39.0, length * 0.24, 1.35)
	addSakura(164, 58.0, -length * 0.24, 1.4)

	-- 4) Pedras costeiras, arbusto florido e lanterna de pedra na borda
	box("CoastRockA", CFrame.new(side * 18, 6.1, length * 0.34), Vector3.new(5.2, 2.4, 6.0), ROCK)
	box("CoastRockB", CFrame.new(side * 22, 5.7, length * 0.31), Vector3.new(3.4, 1.6, 3.6), ROCK)
	box("BlossomBush", CFrame.new(side * 19, 6.2, length * 0.02), Vector3.new(5.4, 2.6, 5.4), PINK_A)
	box("ToroBase", CFrame.new(side * 19, 6.6, -length * 0.16), Vector3.new(2.4, 3.2, 2.4), STONE_DARK)
	box(
		"ToroGlow",
		CFrame.new(side * 19, 9.0, -length * 0.16),
		Vector3.new(1.8, 1.8, 1.8),
		LANTERN_GLOW,
		Enum.Material.Neon,
		true
	)
	box("ToroCap", CFrame.new(side * 19, 10.3, -length * 0.16), Vector3.new(3.4, 0.9, 3.4), STONE_DARK)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
