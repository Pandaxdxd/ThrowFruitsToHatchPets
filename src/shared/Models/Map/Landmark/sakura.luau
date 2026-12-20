--!strict
-- Marco temático da área Sakura (remodelado do zero em estilo LEGO/voxel):
-- Jardim zen com lagoa, ponte vermelha, grande Torii com Kasagi curvo, lanternas de pedra,
-- santuário iluminado e duas cerejeiras ancestrais.
-- Pivô na base (y = 0), frente para o canal = -X local, área <= 90x90, <= 150 peças.

local Landmark = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local GRASS = Color3.fromHex("#7CD957")
local POND = Color3.fromHex("#5FD3F7")
local WOOD_BRIDGE = Color3.fromHex("#C79663")
local TORII_RED = Color3.fromHex("#E53935")
local TORII_DARK = Color3.fromHex("#B71C1C")
local SLATE = Color3.fromHex("#263238")
local SLATE_MID = Color3.fromHex("#37474F")
local STONE = Color3.fromHex("#B8B2A6")
local STONE_DARK = Color3.fromHex("#757575")
local WALL_CREAM = Color3.fromHex("#FFF8EE")
local GOLD_GLOW = Color3.fromHex("#FFD54F")
local LAMP_GLOW = Color3.fromHex("#FFE082")
local BARK = Color3.fromHex("#6D4C41")
local PINK_A = Color3.fromHex("#FF8FC0")
local PINK_B = Color3.fromHex("#FFB7D5")
local PINK_C = Color3.fromHex("#FF6FB5")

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

function Landmark.build(_params: { [string]: any }?): Model
	local model = Instance.new("Model")
	model.Name = "Landmark_sakura"

	local base = addPart(model, nil, {
		Name = "GardenBase",
		Size = Vector3.new(64, 1.2, 64),
		CFrame = CFrame.new(0, 0.6, 0),
		Color = GRASS,
		Collide = true,
	})
	model.PrimaryPart = base

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		col: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, base, {
			Name = name,
			CFrame = cf,
			Size = size,
			Color = col,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- 1) Lagoa zen com pétalas + ponte vermelha de madeira cruzando no eixo -X/+X
	box("ZenPond", CFrame.new(-4, 1.28, 0), Vector3.new(24, 0.45, 42), POND, nil, true)
	box("BridgeDeck", CFrame.new(-4, 2.0, 0), Vector3.new(26, 0.8, 10), WOOD_BRIDGE, nil, false, true)
	for _, bz in { -4.6, 4.6 } do
		box("BridgeRail", CFrame.new(-4, 3.6, bz), Vector3.new(26, 0.7, 0.7), TORII_RED, nil, false, true)
		for _, bx in { -14, -4, 6 } do
			box(
				"BridgePost",
				CFrame.new(bx, 3.2, bz),
				Vector3.new(1.2, 2.8, 1.2),
				TORII_DARK,
				nil,
				false,
				true
			)
		end
	end

	-- 2) Grande Torii tradicional virado para o canal (-X) com teto Kasagi arrebitado!
	for _, tz in { -14, 14 } do
		box("ToriiPlinth", CFrame.new(-16, 2.2, tz), Vector3.new(6.2, 3.2, 6.2), SLATE, nil, false, true)
		box(
			"ToriiPillar",
			CFrame.new(-16, 16.5, tz),
			Vector3.new(3.8, 26.5, 3.8),
			TORII_RED,
			nil,
			false,
			true
		)
		box("ToriiCollar", CFrame.new(-16, 28.5, tz), Vector3.new(4.6, 1.6, 4.6), SLATE, nil, false)
	end
	box("ToriiNuki", CFrame.new(-16, 23.0, 0), Vector3.new(2.8, 2.4, 35.0), TORII_RED)
	box("ToriiTabletFrame", CFrame.new(-16, 26.2, 0), Vector3.new(3.2, 4.4, 5.2), SLATE)
	box(
		"ToriiTabletGold",
		CFrame.new(-17.8, 26.2, 0),
		Vector3.new(0.5, 3.4, 4.0),
		GOLD_GLOW,
		Enum.Material.Neon,
		true
	)
	box("ToriiKasagiRed", CFrame.new(-16, 29.6, 0), Vector3.new(5.0, 2.6, 36.0), TORII_RED)
	box("ToriiKasagiTop", CFrame.new(-16, 31.6, 0), Vector3.new(6.4, 1.8, 40.0), SLATE)
	box(
		"ToriiTipL",
		CFrame.new(-16, 33.4, -20.5) * CFrame.Angles(math.rad(-20), 0, 0),
		Vector3.new(6.4, 2.0, 6.5),
		SLATE
	)
	box(
		"ToriiTipR",
		CFrame.new(-16, 33.4, 20.5) * CFrame.Angles(math.rad(20), 0, 0),
		Vector3.new(6.4, 2.0, 6.5),
		SLATE
	)

	-- 3) Pavilhão Santuário atrás do Torii + 2 lanternas de pedra Toro na frente
	box("ShrineBase", CFrame.new(14, 2.2, 0), Vector3.new(22, 3.0, 24), STONE, nil, false, true)
	box("ShrineWalls", CFrame.new(14, 9.0, 0), Vector3.new(16, 11.0, 18), WALL_CREAM, nil, false, true)
	box("ShrineBand", CFrame.new(14, 9.0, 0), Vector3.new(16.6, 1.6, 18.6), TORII_RED)
	box(
		"ShrineDoor",
		CFrame.new(5.8, 7.6, 0),
		Vector3.new(0.6, 6.8, 5.6),
		LAMP_GLOW,
		Enum.Material.Neon,
		true
	)
	box("ShrineRoof1", CFrame.new(14, 15.8, 0), Vector3.new(22, 2.4, 24), SLATE_MID, nil, false, true)
	box("ShrineRoof2", CFrame.new(14, 18.4, 0), Vector3.new(16, 2.4, 18), SLATE)
	box("ShrineRoof3", CFrame.new(14, 20.8, 0), Vector3.new(10, 2.0, 12), TORII_RED)
	box(
		"ShrineFinial",
		CFrame.new(14, 22.8, 0),
		Vector3.new(2.4, 2.4, 2.4),
		GOLD_GLOW,
		Enum.Material.Neon,
		true
	)

	for _, lz in { -18, 18 } do
		box("ToroPillar", CFrame.new(-24, 2.6, lz), Vector3.new(3.4, 3.8, 3.4), STONE, nil, false, true)
		box(
			"ToroLamp",
			CFrame.new(-24, 6.0, lz),
			Vector3.new(2.6, 2.4, 2.6),
			LAMP_GLOW,
			Enum.Material.Neon,
			true
		)
		box("ToroRoof", CFrame.new(-24, 7.9, lz), Vector3.new(4.4, 1.4, 4.4), STONE_DARK)
	end

	-- 4) Duas cerejeiras ancestrais abraçando o santuário
	local function addTree(tx: number, tz: number, sc: number)
		box(
			"TreeTrunk",
			CFrame.new(tx, 1.2 + 4.8 * sc, tz),
			Vector3.new(2.4, 9.6, 2.4) * sc,
			BARK,
			nil,
			false,
			true
		)
		box("TreeCanopy1", CFrame.new(tx, 1.2 + 11.2 * sc, tz), Vector3.new(9.6, 4.2, 9.2) * sc, PINK_A)
		box(
			"TreeCanopy2",
			CFrame.new(tx - 3.0 * sc, 1.2 + 10.2 * sc, tz - 1.6 * sc),
			Vector3.new(6.0, 3.4, 5.6) * sc,
			PINK_B
		)
		box(
			"TreeCanopy3",
			CFrame.new(tx + 3.2 * sc, 1.2 + 10.8 * sc, tz + 1.8 * sc),
			Vector3.new(5.8, 3.4, 5.4) * sc,
			PINK_C
		)
		box("TreeTop", CFrame.new(tx, 1.2 + 14.0 * sc, tz), Vector3.new(6.0, 2.6, 5.8) * sc, PINK_B)
	end
	addTree(16, -20, 1.55)
	addTree(14, 20, 1.35)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
