--!strict
-- Fonte escultural octogonal do Ovo Dourado no centro da praça, com 4 jatos d'água Neon.
-- Pivô no centro da base no chão (y = 0), frente para -Z. Limite <= 150 peças.

local Fountain = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local STONE_A = Color3.fromHex("#D5C7B2")
local STONE_B = Color3.fromHex("#E2D6BE")
local STONE_CREAM = Color3.fromHex("#F2EBDC")
local WATER_MAIN = Color3.fromHex("#3BC8F2")
local WATER_GLOW = Color3.fromHex("#8CEEFF")
local EGG_GOLD = Color3.fromHex("#FFC107")
local EGG_LIGHT = Color3.fromHex("#FFD54F")
local EGG_GLOW = Color3.fromHex("#FFF59D")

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

function Fountain.build(_params: { [string]: any }?): Model
	local model = Instance.new("Model")
	model.Name = "Fountain"

	local base = addPart(model, nil, {
		Name = "BaseStepA",
		Size = Vector3.new(18.0, 1.2, 18.0),
		CFrame = CFrame.new(0, 0.6, 0),
		Color = STONE_A,
		Collide = true,
	})
	model.PrimaryPart = base

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, base, {
			Name = name,
			Size = size,
			CFrame = cf,
			Color = color,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- Base octogonal em dois blocos rotacionados + bacia inferior com água turquesa
	box(
		"BaseStepB",
		CFrame.new(0, 0.6, 0) * CFrame.Angles(0, math.rad(45), 0),
		Vector3.new(18.0, 1.2, 18.0),
		STONE_A,
		nil,
		false,
		true
	)
	box("RimA", CFrame.new(0, 1.7, 0), Vector3.new(15.4, 1.2, 15.4), STONE_CREAM, nil, false, true)
	box(
		"RimB",
		CFrame.new(0, 1.7, 0) * CFrame.Angles(0, math.rad(45), 0),
		Vector3.new(15.4, 1.2, 15.4),
		STONE_CREAM,
		nil,
		false,
		true
	)
	box("LowerWater", CFrame.new(0, 2.0, 0), Vector3.new(13.2, 0.75, 13.2), WATER_MAIN, nil, true, false)
	box(
		"LowerWaterGlow",
		CFrame.new(0, 2.2, 0) * CFrame.Angles(0, math.rad(45), 0),
		Vector3.new(10.0, 0.5, 10.0),
		WATER_GLOW,
		Enum.Material.Neon,
		true
	)

	-- Pedestal central + segunda bacia elevada
	box("Pedestal", CFrame.new(0, 4.2, 0), Vector3.new(5.8, 4.2, 5.8), STONE_B, nil, false, true)
	box("UpperBowl", CFrame.new(0, 6.2, 0), Vector3.new(9.2, 1.2, 9.2), STONE_CREAM, nil, false, true)
	box("UpperWater", CFrame.new(0, 6.65, 0), Vector3.new(7.4, 0.55, 7.4), WATER_MAIN, nil, true, false)

	-- 4 Jatos d'água luminosos caindo da bacia superior para a inferior
	for i = 0, 3 do
		local a = i * math.pi * 0.5
		local cx, cz = math.cos(a) * 4.7, math.sin(a) * 4.7
		box(
			"WaterJet_" .. i,
			CFrame.new(cx, 4.3, cz),
			Vector3.new(1.1, 4.0, 1.1),
			WATER_GLOW,
			Enum.Material.Neon,
			true
		)
		box(
			"SplashRing_" .. i,
			CFrame.new(cx, 2.5, cz),
			Vector3.new(2.2, 0.35, 2.2),
			WATER_GLOW,
			Enum.Material.Neon,
			true
		)
	end

	-- Pedestal do topo + Ovo Dourado voxel escultural!
	box("EggPlinth", CFrame.new(0, 7.2, 0), Vector3.new(4.4, 1.0, 4.4), STONE_B, nil, false, false)
	box("EggCore", CFrame.new(0, 9.8, 0), Vector3.new(4.0, 4.6, 4.0), EGG_GOLD, nil, false, false)
	box("EggMidX", CFrame.new(0, 9.6, 0), Vector3.new(4.8, 3.0, 3.0), EGG_LIGHT, nil, false, false)
	box("EggMidZ", CFrame.new(0, 9.6, 0), Vector3.new(3.0, 3.0, 4.8), EGG_LIGHT, nil, false, false)
	box("EggCrown", CFrame.new(0, 12.6, 0), Vector3.new(2.6, 1.4, 2.6), EGG_GLOW, Enum.Material.Neon, true)
	box(
		"EggSpark",
		CFrame.new(0, 13.7, 0) * CFrame.Angles(0, math.rad(45), 0),
		Vector3.new(1.2, 1.2, 1.2),
		EGG_GLOW,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Fountain
