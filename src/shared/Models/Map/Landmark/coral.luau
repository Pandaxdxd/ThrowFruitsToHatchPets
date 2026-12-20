--!strict
-- Marco temático da área Corais (remodelado do zero em estilo LEGO/voxel):
-- Concha gigante aberta com pérola luminosa central, arco de corais coloridos,
-- anêmonas brilhantes e baú do tesouro submerso.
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

local SAND = Color3.fromHex("#FFE0B2")
local SAND_DARK = Color3.fromHex("#E6BE8A")
local SHELL_PINK = Color3.fromHex("#FF8A80")
local SHELL_DEEP = Color3.fromHex("#FF5252")
local SHELL_CREAM = Color3.fromHex("#FFF3E0")
local CORAL_ORANGE = Color3.fromHex("#FF8A3D")
local CORAL_TEAL = Color3.fromHex("#26C6DA")
local CORAL_PURPLE = Color3.fromHex("#BA68C8")
local PEARL_GLOW = Color3.fromHex("#E0F7FA")
local GOLD_GLOW = Color3.fromHex("#FFD54F")
local CHEST_WOOD = Color3.fromHex("#6D4C41")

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
	model.Name = "Landmark_coral"

	local base = addPart(model, nil, {
		Name = "ReefMound",
		Size = Vector3.new(62, 2.4, 62),
		CFrame = CFrame.new(0, 1.2, 0),
		Color = SAND,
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

	box("ReefTier2", CFrame.new(4, 3.6, 0), Vector3.new(44, 2.4, 46), SAND_DARK, nil, false, true)

	-- Concha gigante aberta virada para o canal (-X) guardando uma pérola colossal!
	box("ClamBottom", CFrame.new(4, 6.2, 0), Vector3.new(26, 2.8, 30), SHELL_PINK, nil, false, true)
	box("ClamBed", CFrame.new(2, 7.8, 0), Vector3.new(20, 1.0, 24), SHELL_CREAM)
	box(
		"ClamBack",
		CFrame.new(16, 17.0, 0) * CFrame.Angles(0, 0, math.rad(16)),
		Vector3.new(3.2, 24, 30),
		SHELL_PINK,
		nil,
		false,
		true
	)
	box(
		"ClamTopHood",
		CFrame.new(8, 28.0, 0) * CFrame.Angles(0, 0, math.rad(-22)),
		Vector3.new(20, 3.2, 28),
		SHELL_DEEP
	)
	for _, rz in { -10, -5, 0, 5, 10 } do
		box(
			"ShellRib",
			CFrame.new(17.8, 17.5, rz) * CFrame.Angles(0, 0, math.rad(16)),
			Vector3.new(1.4, 22, 2.2),
			SHELL_DEEP
		)
	end

	-- Pérola colossal Neon no centro da concha
	box("GiantPearl", CFrame.new(2, 13.8, 0), Vector3.new(10, 10, 10), PEARL_GLOW, Enum.Material.Neon, true)
	box("PearlHaloX", CFrame.new(2, 13.8, 0), Vector3.new(12, 7, 7), PEARL_GLOW, Enum.Material.Neon, true)
	box("PearlHaloZ", CFrame.new(2, 13.8, 0), Vector3.new(7, 7, 12), PEARL_GLOW, Enum.Material.Neon, true)

	-- Grande arco de corais coloridos emoldurando a concha
	local function addCoralTree(cx: number, cz: number, col: Color3, h: number)
		box("CoralTrunk", CFrame.new(cx, 2.4 + h * 0.5, cz), Vector3.new(3.4, h, 3.4), col)
		box("CoralCross", CFrame.new(cx, 2.4 + h * 0.65, cz), Vector3.new(3.0, 2.6, 11.0), col)
		box("CoralTipA", CFrame.new(cx, 2.4 + h * 0.92, cz - 4.6), Vector3.new(2.8, h * 0.45, 2.8), col)
		box("CoralTipB", CFrame.new(cx, 2.4 + h * 0.85, cz + 4.6), Vector3.new(2.8, h * 0.4, 2.8), col)
	end
	addCoralTree(-14, -22, CORAL_ORANGE, 18)
	addCoralTree(-14, 22, CORAL_TEAL, 20)
	addCoralTree(12, -24, CORAL_PURPLE, 24)
	addCoralTree(12, 24, CORAL_ORANGE, 22)

	-- Baú do tesouro aberto na frente (-X) transbordando ouro Neon!
	box("ChestBase", CFrame.new(-19, 4.4, 0), Vector3.new(7, 4.0, 11), CHEST_WOOD, nil, false, true)
	box(
		"ChestLid",
		CFrame.new(-15.2, 7.6, 0) * CFrame.Angles(0, 0, math.rad(-35)),
		Vector3.new(5.5, 1.4, 11),
		CHEST_WOOD
	)
	box("ChestGold", CFrame.new(-19, 6.8, 0), Vector3.new(5.4, 1.8, 9.2), GOLD_GLOW, Enum.Material.Neon, true)
	box(
		"AnemoneL",
		CFrame.new(-22, 3.8, -10),
		Vector3.new(4.2, 2.8, 4.2),
		CORAL_PURPLE,
		Enum.Material.Neon,
		true
	)
	box(
		"AnemoneR",
		CFrame.new(-22, 3.8, 10),
		Vector3.new(4.2, 2.8, 4.2),
		CORAL_TEAL,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
