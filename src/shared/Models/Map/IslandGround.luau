--!strict
-- Chão principal da ilha compacta, praia de areia até Z = -60 e montanhas voxel em degraus
-- coladas na área inicial dos 12 cercados (|X|=191, Z=162) e ligadas SEM FRESTAS às margens
-- do canal em Z = -92 (mesmo perfil exato de X e Y da margem Sakura).
-- Pivô em (0, 0, 0), posicionado pelo Layout em (0, 0.2, 0). Limite <= 150 peças.

local IslandGround = {}

export type Params = {
	CanalHalfWidth: number?,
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

local GRASS_MAIN = Color3.fromHex("#78D64B")
local GRASS_LIP = Color3.fromHex("#8BE05C")
local GRASS_TIER1 = Color3.fromHex("#7BD458")
local GRASS_TIER2 = Color3.fromHex("#5BBF56")
local GRASS_TIER3 = Color3.fromHex("#43A047")
local GRASS_OUTCROP = Color3.fromHex("#85DE63")
local SAND_DRY = Color3.fromHex("#F6DE9B")
local SAND_WET = Color3.fromHex("#DEC27A")
local DIRT_A = Color3.fromHex("#8D5B3E")
local DIRT_B = Color3.fromHex("#7A4E35")
local DIRT_C = Color3.fromHex("#6D4C41")
local STONE_CLIFF = Color3.fromHex("#9E988E")
local WATER_FALL = Color3.fromHex("#64E3FF")
local WATER_FOAM = Color3.fromHex("#9BF3FF")
local POOL_BLUE = Color3.fromHex("#5FD3F7")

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

function IslandGround.build(params: Params?): Model
	local halfW = if params and type(params.CanalHalfWidth) == "number"
		then math.clamp(params.CanalHalfWidth, 60, 120)
		else 60

	-- Diferença entre nível da água (0.9) e topo da grama da ilha (0.2) = +0.7 local
	local wy = 0.7
	local bottomY = wy - 12.0 -- -11.3 local (fundo abaixo do leito do canal)

	local model = Instance.new("Model")
	model.Name = "IslandGround"

	-- Chão principal da ilha (topo em y = 0 -> mundo 0.2; cobre X = -194..+194 e Z = -34..+164)
	local grassBase = addPart(model, nil, {
		Name = "MainGrass",
		Size = Vector3.new(388, 2.0, 198),
		CFrame = CFrame.new(0, -1.0, 65),
		Color = GRASS_MAIN,
		Collide = true,
	})
	model.PrimaryPart = grassBase

	local function box(
		name: string,
		pos: Vector3,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, grassBase, {
			Name = name,
			Size = size,
			CFrame = CFrame.new(pos),
			Color = color,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	local function slab(
		name: string,
		x0: number,
		x1: number,
		z0: number,
		z1: number,
		topY: number,
		col: Color3,
		collide: boolean
	)
		local w = math.abs(x1 - x0)
		local d = math.abs(z1 - z0)
		local h = topY - bottomY
		box(
			name,
			Vector3.new((x0 + x1) * 0.5, (topY + bottomY) * 0.5, (z0 + z1) * 0.5),
			Vector3.new(w, h, d),
			col,
			nil,
			false,
			collide
		)
	end

	local function cap(
		name: string,
		x0: number,
		x1: number,
		z0: number,
		z1: number,
		topY: number,
		thick: number,
		col: Color3,
		collide: boolean
	)
		local w = math.abs(x1 - x0)
		local d = math.abs(z1 - z0)
		box(
			name,
			Vector3.new((x0 + x1) * 0.5, topY - thick * 0.5, (z0 + z1) * 0.5),
			Vector3.new(w, thick, d),
			col,
			nil,
			false,
			collide
		)
	end

	-- 1) Subsolo de terra sob a ilha + praia de areia até Z = -60 + faixa molhada na linha d'água
	box(
		"IslandEarthBed",
		Vector3.new(0, (bottomY - 2.0) * 0.5, 65),
		Vector3.new(392, math.abs(bottomY + 2.0), 202),
		DIRT_A,
		nil,
		false,
		true
	)
	box(
		"BeachSand",
		Vector3.new(0, -1.05, -46.5),
		Vector3.new(halfW * 2 + 32, 2.0, 27.0),
		SAND_DRY,
		nil,
		false,
		true
	)
	box(
		"BeachBed",
		Vector3.new(0, -6.7, -47.0),
		Vector3.new(halfW * 2 + 32, 9.4, 28.0),
		DIRT_B,
		nil,
		false,
		true
	)
	box(
		"BeachWetSand",
		Vector3.new(0, -0.55, -59.5),
		Vector3.new(halfW * 2 + 28, 1.0, 7.0),
		SAND_WET,
		nil,
		false,
		true
	)
	box(
		"GrassBeachLip",
		Vector3.new(0, 0.08, -34.2),
		Vector3.new(halfW * 2 + 30, 0.35, 2.2),
		GRASS_LIP,
		nil,
		false,
		false
	)

	-- 2) MONTANHAS LATERAIS COLADAS NOS 12 CERCADOS (|X|=191) E EMENDADAS SEM FRESTAS NA MARGEM SAKURA (Z=-92)!
	-- Perfil exato das margens Bank/* em Z = -92:
	--   Shore:   halfW .. halfW+14   (topo wy + 0.6)
	--   Plateau: halfW+14 .. halfW+112 (topo wy + 5.0)
	--   Hill 1:  halfW+112 .. halfW+132 (topo wy + 22.0)
	--   Hill 2:  halfW+132 .. halfW+153 (topo wy + 39.0)
	--   Hill 3:  halfW+153 .. halfW+178 (topo wy + 58.0)
	local xShoreIn = halfW
	local xShoreOut = halfW + 14
	local xPlatOut = halfW + 112
	local xHill1Out = math.max(halfW + 132, 192)
	local xHill2Out = xHill1Out + 21
	local xHill3Out = xHill2Out + 25
	local xPenT2Out = xHill2Out + 23 -- 236
	local xPenT3Out = xPenT2Out + 24 -- 260

	local platTop = wy + 5.0 -- 5.7 local (= 5.9 mundo)
	local hill1Top = wy + 22.0 -- 22.7 local (= 22.9 mundo)
	local hill2Top = wy + 39.0 -- 39.7 local (= 39.9 mundo)
	local hill3Top = wy + 58.0 -- 58.7 local (= 58.9 mundo)

	for _, s in { -1, 1 } do
		local function sx(v: number): number
			return s * v
		end

		-- Faixa de areia costeira na boca do canal (Z = -92 .. -58)
		slab("CoastShore", sx(xShoreIn), sx(xShoreOut), -92, -58, wy + 0.6, SAND_DRY, true)

		-- Patamar baixo abraçando a lateral da praça e das lojas (Z = -92 .. +50), 100% flush com Bank/sakura!
		slab("PlazaWingDirt", sx(xShoreOut), sx(xPlatOut), -92, 50, platTop - 1.2, DIRT_A, true)
		cap(
			"PlazaWingGrass",
			sx(xShoreOut - 0.5),
			sx(xPlatOut + 0.5),
			-92,
			50.5,
			platTop,
			1.2,
			GRASS_TIER1,
			true
		)

		-- Saliência orgânica fofa ao lado das barracas (quebrando a linha reta!)
		slab("PlazaOutcropDirt", sx(xShoreOut - 6), sx(xShoreOut + 2), -8, 26, platTop - 1.0, DIRT_B, true)
		cap(
			"PlazaOutcropGrass",
			sx(xShoreOut - 6.4),
			sx(xShoreOut + 2.4),
			-8.4,
			26.4,
			platTop + 0.1,
			1.2,
			GRASS_OUTCROP,
			true
		)

		-- Degraus 1, 2 e 3 da ala costeira (Z = -92 .. +52) -> 100% flush com Bank/sakura em Z = -92!
		slab("WingHill1Dirt", sx(xPlatOut), sx(xHill1Out), -92, 52, hill1Top - 1.4, DIRT_A, true)
		cap(
			"WingHill1Grass",
			sx(xPlatOut - 0.5),
			sx(xHill1Out + 0.5),
			-92,
			52.5,
			hill1Top,
			1.4,
			GRASS_TIER1,
			true
		)

		slab("WingHill2Dirt", sx(xHill1Out), sx(xHill2Out), -92, 52, hill2Top - 1.5, DIRT_B, true)
		cap(
			"WingHill2Grass",
			sx(xHill1Out - 0.5),
			sx(xHill2Out + 0.5),
			-92,
			52.5,
			hill2Top,
			1.5,
			GRASS_TIER2,
			true
		)

		slab("WingHill3Dirt", sx(xHill2Out), sx(xHill3Out), -92, 52, hill3Top - 1.6, DIRT_C, true)
		cap(
			"WingHill3Grass",
			sx(xHill2Out - 0.5),
			sx(xHill3Out + 0.5),
			-92,
			52.5,
			hill3Top,
			1.6,
			GRASS_TIER3,
			true
		)

		-- 3 Degraus suaves COLADOS aos 12 cercados (|X| = 191 .. 260, Z = +50 .. +230) — ZERO FRESTA!
		slab("PenSideTier1Dirt", sx(191), sx(xHill2Out), 50, 184, 15.0, DIRT_A, true)
		cap("PenSideTier1Grass", sx(190.5), sx(xHill2Out + 0.5), 49.5, 184.5, 16.4, 1.4, GRASS_TIER1, true)

		slab("PenSideTier2Dirt", sx(xHill2Out), sx(xPenT2Out), 50, 206, hill2Top - 1.5, DIRT_B, true)
		cap(
			"PenSideTier2Grass",
			sx(xHill2Out - 0.5),
			sx(xPenT2Out + 0.5),
			49.5,
			206.5,
			hill2Top,
			1.5,
			GRASS_TIER2,
			true
		)

		slab("PenSideTier3Dirt", sx(xPenT2Out), sx(xPenT3Out), 50, 230, hill3Top - 1.6, DIRT_C, true)
		cap(
			"PenSideTier3Grass",
			sx(xPenT2Out - 0.5),
			sx(xPenT3Out + 0.5),
			49.5,
			230.5,
			hill3Top,
			1.6,
			GRASS_TIER3,
			true
		)

		-- Afloramentos rochosos decorativos na base do paredão lateral
		box(
			"SideRock",
			Vector3.new(sx(189.2), 1.6, 116),
			Vector3.new(3.6, 3.2, 6.2),
			STONE_CLIFF,
			nil,
			false,
			false
		)
	end

	-- 3) MONTANHA TRASEIRA COLADA LOGO ATRÁS DOS 12 CERCADOS (Z = 162, apenas 4 studs das cercas em Z = 158!)
	-- Emenda sem fresta nos cantos com PenSideTier1/2/3!
	slab("BackTier1Dirt", -xHill2Out, xHill2Out, 162, 184, 14.2, DIRT_A, true)
	cap("BackTier1Grass", -xHill2Out - 0.5, xHill2Out + 0.5, 161.5, 184.5, 15.6, 1.4, GRASS_TIER1, true)

	slab("BackTier2Dirt", -xPenT2Out, xPenT2Out, 184, 206, 31.0, DIRT_B, true)
	cap("BackTier2Grass", -xPenT2Out - 0.5, xPenT2Out + 0.5, 183.5, 206.5, 32.5, 1.5, GRASS_TIER2, true)

	slab("BackTier3Dirt", -xPenT3Out, xPenT3Out, 206, 230, 50.0, DIRT_C, true)
	cap("BackTier3Grass", -xPenT3Out - 0.5, xPenT3Out + 0.5, 205.5, 230.5, 51.6, 1.6, GRASS_TIER3, true)

	-- Saliências orgânicas coladas nos corredores entre os cercados atrás!
	for _, ox in { -132, -66, 66, 132 } do
		box(
			"BackOutcropDirt",
			Vector3.new(ox, 4.8, 160.6),
			Vector3.new(15, 9.6, 4.6),
			DIRT_B,
			nil,
			false,
			true
		)
		box(
			"BackOutcropGrass",
			Vector3.new(ox, 10.2, 160.6),
			Vector3.new(16, 1.2, 5.4),
			GRASS_OUTCROP,
			nil,
			false,
			true
		)
	end

	-- 4) Cachoeira Voxel central descendo a montanha traseira atrás da avenida dos cercados!
	box(
		"WaterfallUpper",
		Vector3.new(0, 41.5, 205.0),
		Vector3.new(14, 18.5, 2.6),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"WaterfallMidPool",
		Vector3.new(0, 32.7, 195.0),
		Vector3.new(15, 1.0, 22.0),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"WaterfallMid",
		Vector3.new(0, 24.0, 183.0),
		Vector3.new(14, 17.0, 2.6),
		WATER_FALL,
		Enum.Material.Neon,
		true
	)
	box(
		"WaterfallLowPool",
		Vector3.new(0, 15.8, 173.0),
		Vector3.new(16, 1.0, 22.0),
		WATER_FOAM,
		Enum.Material.Neon,
		true
	)
	box(
		"WaterfallLower",
		Vector3.new(0, 8.0, 161.2),
		Vector3.new(13, 15.6, 2.4),
		WATER_FOAM,
		Enum.Material.Neon,
		true
	)
	box("WaterfallSplashPool", Vector3.new(0, 0.35, 159.4), Vector3.new(20, 0.7, 6.2), POOL_BLUE, nil, true)
	box(
		"WaterfallRimLeft",
		Vector3.new(-10.5, 1.1, 159.8),
		Vector3.new(3.2, 2.2, 5.2),
		STONE_CLIFF,
		nil,
		false,
		true
	)
	box(
		"WaterfallRimRight",
		Vector3.new(10.5, 1.1, 159.8),
		Vector3.new(3.2, 2.2, 5.2),
		STONE_CLIFF,
		nil,
		false,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return IslandGround
