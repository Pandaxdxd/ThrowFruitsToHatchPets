--!strict
-- Marco temático da área Vulcão (remodelado do zero em estilo LEGO/voxel):
-- Vulcão assimétrico em camadas de obsidiana, borda de cratera denteada, poço de lava fervendo,
-- rios incandescentes descendo para o canal (-X), brasas e pluma de fumaça voxel.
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

local ROCK_1 = Color3.fromHex("#3E2723")
local ROCK_2 = Color3.fromHex("#2F201D")
local ROCK_3 = Color3.fromHex("#261A18")
local ROCK_4 = Color3.fromHex("#1E1514")
local ROCK_5 = Color3.fromHex("#171110")
local LAVA_RED = Color3.fromHex("#FF5722")
local LAVA_ORANGE = Color3.fromHex("#FF6D00")
local LAVA_AMBER = Color3.fromHex("#FF9100")
local LAVA_CORE = Color3.fromHex("#FFF176")
local SMOKE_A = Color3.fromHex("#546E7A")
local SMOKE_B = Color3.fromHex("#78909C")
local SMOKE_C = Color3.fromHex("#90A4AE")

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
	model.Name = "Landmark_volcano"

	local base = addPart(model, nil, {
		Name = "VolcanoBase",
		Size = Vector3.new(72, 8, 72),
		CFrame = CFrame.new(0, 4, 0),
		Color = ROCK_1,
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

	-- Cone vulcânico escalonado assimétrico
	box("ConeTier2", CFrame.new(2, 12.5, -2), Vector3.new(58, 10, 56), ROCK_2, nil, false, true)
	box("ConeTier3", CFrame.new(-2, 21.5, 2), Vector3.new(46, 11, 46), ROCK_3, nil, false, true)
	box("ConeTier4", CFrame.new(1, 31.5, -1), Vector3.new(34, 11, 34), ROCK_4, nil, false, true)
	box("ConeTier5", CFrame.new(0, 40.5, 0), Vector3.new(24, 9, 24), ROCK_5, nil, false, true)

	-- Borda denteada da cratera
	local teeth = {
		{ x = -11, z = 0, h = 5.0 },
		{ x = 11, z = 0, h = 6.2 },
		{ x = 0, z = -11, h = 4.4 },
		{ x = 0, z = 11, h = 5.8 },
		{ x = -8, z = -8, h = 4.8 },
		{ x = 8, z = 8, h = 5.4 },
		{ x = -8, z = 8, h = 4.2 },
		{ x = 8, z = -8, h = 5.0 },
	}
	for i, th in teeth do
		box("CraterTooth_" .. i, CFrame.new(th.x, 45.0 + th.h * 0.5, th.z), Vector3.new(7, th.h, 7), ROCK_3)
	end

	-- Caldeira de lava incandescente + rios de lava escorrendo em direção ao canal (-X)
	box(
		"CalderaLava",
		CFrame.new(0, 45.2, 0),
		Vector3.new(16, 2.4, 16),
		LAVA_ORANGE,
		Enum.Material.Neon,
		true
	)
	box(
		"CalderaCore",
		CFrame.new(0, 47.0, 0),
		Vector3.new(9.5, 2.2, 9.5),
		LAVA_CORE,
		Enum.Material.Neon,
		true
	)

	box("LavaFlow1", CFrame.new(-13, 39.8, 0), Vector3.new(5.2, 7.5, 7.2), LAVA_RED, Enum.Material.Neon, true)
	box(
		"LavaFlow2",
		CFrame.new(-20, 31.2, 1),
		Vector3.new(7.2, 11.2, 8.2),
		LAVA_ORANGE,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaFlow3",
		CFrame.new(-26, 20.6, -2),
		Vector3.new(8.2, 12.2, 10.2),
		LAVA_RED,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaFlow4",
		CFrame.new(-32, 10.6, -1),
		Vector3.new(9.2, 10.2, 12.2),
		LAVA_AMBER,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaDelta",
		CFrame.new(-36, 2.0, 0),
		Vector3.new(14.5, 3.6, 16.5),
		LAVA_ORANGE,
		Enum.Material.Neon,
		true
	)

	-- Segundo veio lateral de lava
	box(
		"LavaSideA",
		CFrame.new(2, 26.5, -20),
		Vector3.new(7.0, 16.0, 5.2),
		LAVA_RED,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaSideB",
		CFrame.new(4, 12.0, -28),
		Vector3.new(10.0, 12.5, 6.2),
		LAVA_AMBER,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaSidePool",
		CFrame.new(4, 1.5, -34),
		Vector3.new(14.0, 2.6, 10.0),
		LAVA_ORANGE,
		Enum.Material.Neon,
		true
	)

	-- Rochas de obsidiana + fumaça voxel e brasas flutuando acima da cratera
	box("ObsidianShardA", CFrame.new(-24, 6.0, 22), Vector3.new(7, 12, 7), ROCK_5)
	box("ObsidianShardB", CFrame.new(26, 7.5, 20), Vector3.new(8, 15, 8), ROCK_4)
	box("Smoke1", CFrame.new(-2, 53.0, 2), Vector3.new(10, 7, 10), SMOKE_A)
	box("Smoke2", CFrame.new(4, 60.0, -3), Vector3.new(14, 8, 13), SMOKE_B)
	box("Smoke3", CFrame.new(-4, 67.5, 1), Vector3.new(11, 6, 11), SMOKE_C)
	box(
		"EmberA",
		CFrame.new(-8, 50.5, -6) * CFrame.Angles(math.rad(30), math.rad(45), 0),
		Vector3.new(3.2, 3.2, 3.2),
		LAVA_AMBER,
		Enum.Material.Neon,
		true
	)
	box(
		"EmberB",
		CFrame.new(9, 54.5, 5) * CFrame.Angles(math.rad(20), math.rad(45), 0),
		Vector3.new(2.6, 2.6, 2.6),
		LAVA_ORANGE,
		Enum.Material.Neon,
		true
	)
	box(
		"EmberC",
		CFrame.new(0, 56.5, -9) * CFrame.Angles(math.rad(45), math.rad(35), 0),
		Vector3.new(2.2, 2.2, 2.2),
		LAVA_CORE,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
