--!strict
-- Marco temático da área Reino das Nuvens (remodelado do zero em estilo LEGO/voxel):
-- Templo Solar de Mármore e Ouro pousado sobre nuvens esculpidas em degraus,
-- colunata clássica, grande emblema solar alado Neon (-X) e cascata celeste.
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

local CLOUD_WHITE = Color3.fromHex("#FFFFFF")
local CLOUD_BLUE = Color3.fromHex("#D6ECFF")
local MARBLE = Color3.fromHex("#F5F7FA")
local MARBLE_TRIM = Color3.fromHex("#CFD8DC")
local SKY_BLUE = Color3.fromHex("#64B5F6")
local GOLD = Color3.fromHex("#FFC107")
local SUN_GLOW = Color3.fromHex("#FFF176")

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
	model.Name = "Landmark_sky"

	local base = addPart(model, nil, {
		Name = "CloudBed",
		Size = Vector3.new(64, 4.0, 64),
		CFrame = CFrame.new(0, 2.0, 0),
		Color = CLOUD_WHITE,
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

	-- Nuvens fofas em camadas + degraus de mármore branco e ouro
	box("CloudRimL", CFrame.new(-16, 4.5, -24), Vector3.new(20, 5, 18), CLOUD_BLUE)
	box("CloudRimR", CFrame.new(-16, 4.5, 24), Vector3.new(20, 5, 18), CLOUD_BLUE)
	box("TempleStep1", CFrame.new(4, 5.5, 0), Vector3.new(44, 3.0, 46), MARBLE_TRIM, nil, false, true)
	box("TempleStep2", CFrame.new(4, 8.2, 0), Vector3.new(38, 2.4, 40), MARBLE, nil, false, true)

	-- 8 Colunas clássicas de mármore com capitel dourado
	for _, px in { -12, 20 } do
		for _, pz in { -16, -6, 6, 16 } do
			box("Column", CFrame.new(px, 20.4, pz), Vector3.new(3.8, 22.0, 3.8), MARBLE, nil, false, true)
			box("ColumnCap", CFrame.new(px, 31.8, pz), Vector3.new(4.8, 1.4, 4.8), GOLD)
		end
	end

	-- Entablamento + frontão triangular escalonado + emblema solar alado Neon (-X)!
	box("Architrave", CFrame.new(4, 34.2, 0), Vector3.new(38, 3.6, 40), MARBLE)
	box("GoldFrieze", CFrame.new(4, 36.6, 0), Vector3.new(39, 1.4, 41), GOLD)
	box("Pediment1", CFrame.new(4, 39.2, 0), Vector3.new(35, 3.6, 32), SKY_BLUE)
	box("Pediment2", CFrame.new(4, 42.6, 0), Vector3.new(35, 3.2, 20), MARBLE)
	box("Pediment3", CFrame.new(4, 45.6, 0), Vector3.new(35, 2.8, 9), GOLD)

	-- Grande Sol Alado brilhando no centro do templo e no topo!
	box("SunAltar", CFrame.new(4, 13.0, 0), Vector3.new(10, 7.0, 10), MARBLE_TRIM, nil, false, true)
	box(
		"SunCore",
		CFrame.new(4, 21.5, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		Vector3.new(8.5, 8.5, 8.5),
		SUN_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"SunCrest",
		CFrame.new(-14.5, 41.5, 0) * CFrame.Angles(math.rad(45), 0, 0),
		Vector3.new(2.0, 8.0, 8.0),
		SUN_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"WingL",
		CFrame.new(-14.5, 41.5, -10.5) * CFrame.Angles(math.rad(16), 0, 0),
		Vector3.new(1.6, 4.2, 11.0),
		GOLD,
		Enum.Material.Neon,
		true
	)
	box(
		"WingR",
		CFrame.new(-14.5, 41.5, 10.5) * CFrame.Angles(math.rad(-16), 0, 0),
		Vector3.new(1.6, 4.2, 11.0),
		GOLD,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
