--!strict
-- Marco temático da área Caverna de Cristais (remodelado do zero em estilo LEGO/voxel):
-- Geodo colossal de ametista aberto para o canal (-X), explodindo com torres de cristal
-- Neon anguladas em lilás, magenta, ciano e núcleo prismático flutuante.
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

local ROCK_A = Color3.fromHex("#2E223D")
local ROCK_B = Color3.fromHex("#3D2B56")
local ROCK_C = Color3.fromHex("#4A3269")
local CRYS_LILAC = Color3.fromHex("#CE93D8")
local CRYS_MAGENTA = Color3.fromHex("#EA80FC")
local CRYS_CYAN = Color3.fromHex("#80D8FF")
local CRYS_PALE = Color3.fromHex("#E1BEE7")
local CRYS_WHITE = Color3.fromHex("#FFFFFF")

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
	model.Name = "Landmark_crystal"

	local base = addPart(model, nil, {
		Name = "GeodeBase",
		Size = Vector3.new(64, 6.0, 64),
		CFrame = CFrame.new(0, 3.0, 0),
		Color = ROCK_A,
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

	-- Casca rochosa do geodo aberto em concha voltada para o canal (-X)
	box("GeodeShellMid", CFrame.new(8, 14.0, 0), Vector3.new(44, 18, 50), ROCK_B, nil, false, true)
	box("GeodeShellBack", CFrame.new(16, 26.0, 0), Vector3.new(28, 18, 38), ROCK_C, nil, false, true)
	box("GeodeArchTop", CFrame.new(8, 38.0, 0), Vector3.new(26, 8, 32), ROCK_B)

	-- Torres de cristal Neon anguladas brotando em leque do geodo!
	local crystals = {
		{
			pos = Vector3.new(-4, 24, 0),
			size = Vector3.new(11, 44, 11),
			rot = Vector3.new(0, 20, 14),
			col = CRYS_LILAC,
		},
		{
			pos = Vector3.new(6, 30, -13),
			size = Vector3.new(9.5, 38, 9.5),
			rot = Vector3.new(-18, 45, 10),
			col = CRYS_MAGENTA,
		},
		{
			pos = Vector3.new(4, 28, 14),
			size = Vector3.new(9.5, 36, 9.5),
			rot = Vector3.new(20, 30, 8),
			col = CRYS_CYAN,
		},
		{
			pos = Vector3.new(-16, 15, -11),
			size = Vector3.new(7.2, 24, 7.2),
			rot = Vector3.new(-14, 15, 24),
			col = CRYS_PALE,
		},
		{
			pos = Vector3.new(-15, 14, 12),
			size = Vector3.new(6.8, 22, 6.8),
			rot = Vector3.new(16, 40, 22),
			col = CRYS_MAGENTA,
		},
		{
			pos = Vector3.new(-22, 9, 0),
			size = Vector3.new(5.2, 14, 5.2),
			rot = Vector3.new(0, 45, 28),
			col = CRYS_WHITE,
		},
		{
			pos = Vector3.new(-10, 16, -24),
			size = Vector3.new(6.0, 20, 6.0),
			rot = Vector3.new(-24, 20, 12),
			col = CRYS_CYAN,
		},
		{
			pos = Vector3.new(-10, 16, 24),
			size = Vector3.new(6.0, 20, 6.0),
			rot = Vector3.new(24, 35, 12),
			col = CRYS_LILAC,
		},
	}
	for i, c in crystals do
		box(
			"CrystalSpire_" .. i,
			CFrame.new(c.pos) * CFrame.Angles(math.rad(c.rot.X), math.rad(c.rot.Y), math.rad(c.rot.Z)),
			c.size,
			c.col,
			Enum.Material.Neon,
			true,
			i <= 3
		)
	end

	-- Fragmentos prismáticos flutuantes
	box(
		"FloatPrismA",
		CFrame.new(-14, 34, -8) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		Vector3.new(4.5, 4.5, 4.5),
		CRYS_WHITE,
		Enum.Material.Neon,
		true
	)
	box(
		"FloatPrismB",
		CFrame.new(-12, 30, 10) * CFrame.Angles(math.rad(35), math.rad(25), 0),
		Vector3.new(4.0, 4.0, 4.0),
		CRYS_CYAN,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
