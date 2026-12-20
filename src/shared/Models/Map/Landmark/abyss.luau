--!strict
-- Marco temático da área Abismo (remodelado do zero em estilo LEGO/voxel):
-- Templo Submerso Atlante com colunas rúnicas quebradas, arcos gigantes de costelas
-- abissais emoldurando o altar central e núcleo bioluminescente ciano Neon (-X).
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

local ABYSS_BASE = Color3.fromHex("#0D1538")
local SLATE_A = Color3.fromHex("#1A237E")
local SLATE_B = Color3.fromHex("#283593")
local STONE_RUIN = Color3.fromHex("#3949AB")
local CYAN_GLOW = Color3.fromHex("#00E5FF")
local BLUE_GLOW = Color3.fromHex("#448AFF")
local WHITE_GLOW = Color3.fromHex("#E0F7FA")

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
	model.Name = "Landmark_abyss"

	local base = addPart(model, nil, {
		Name = "AbyssalPlatform",
		Size = Vector3.new(64, 3.0, 64),
		CFrame = CFrame.new(0, 1.5, 0),
		Color = ABYSS_BASE,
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

	-- Degraus rúnicos do templo atlante
	box("RuneStep", CFrame.new(2, 4.5, 0), Vector3.new(44, 3.0, 44), SLATE_A, nil, false, true)
	box(
		"RuneChannel",
		CFrame.new(-10, 6.2, 0),
		Vector3.new(34, 0.6, 5.0),
		CYAN_GLOW,
		Enum.Material.Neon,
		true
	)

	-- 3 Arcos colossais de costelas abissais curvando sobre o corredor central!
	for i, ax in { -14, 2, 18 } do
		local h = 26 + i * 5
		box(
			"ArchL_" .. i,
			CFrame.new(ax, 6 + h * 0.45, -18) * CFrame.Angles(math.rad(-14), 0, 0),
			Vector3.new(4.2, h, 4.2),
			SLATE_B,
			nil,
			false,
			true
		)
		box(
			"ArchR_" .. i,
			CFrame.new(ax, 6 + h * 0.45, 18) * CFrame.Angles(math.rad(14), 0, 0),
			Vector3.new(4.2, h, 4.2),
			SLATE_B,
			nil,
			false,
			true
		)
		box("ArchTop_" .. i, CFrame.new(ax, 6 + h * 0.92, 0), Vector3.new(4.8, 3.6, 26), STONE_RUIN)
		box(
			"ArchGlow_" .. i,
			CFrame.new(ax - 2.2, 6 + h * 0.92, 0),
			Vector3.new(0.8, 1.6, 22),
			CYAN_GLOW,
			Enum.Material.Neon,
			true
		)
	end

	-- Tridente/Orbe Abissal bioluminescente flutuando no santuário!
	box("AltarPedestal", CFrame.new(6, 9.5, 0), Vector3.new(12, 7.0, 12), STONE_RUIN, nil, false, true)
	box(
		"AbyssCore",
		CFrame.new(6, 20.0, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		Vector3.new(10, 10, 10),
		CYAN_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"AbyssInner",
		CFrame.new(6, 20.0, 0),
		Vector3.new(6.0, 6.0, 6.0),
		WHITE_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"CoreRing",
		CFrame.new(6, 20.0, 0) * CFrame.Angles(math.rad(25), 0, math.rad(-20)),
		Vector3.new(18, 1.6, 18),
		BLUE_GLOW,
		Enum.Material.Neon,
		true
	)

	-- Pilares frontais quebrados + algas brilhantes
	for _, pz in { -24, 24 } do
		box("FrontPillar", CFrame.new(-24, 12, pz), Vector3.new(6, 18, 6), SLATE_B, nil, false, true)
		box(
			"FrontRune",
			CFrame.new(-24, 14, pz),
			Vector3.new(6.5, 2.2, 6.5),
			CYAN_GLOW,
			Enum.Material.Neon,
			true
		)
		box(
			"FrontLamp",
			CFrame.new(-24, 22.5, pz),
			Vector3.new(3.4, 3.4, 3.4),
			CYAN_GLOW,
			Enum.Material.Neon,
			true
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
