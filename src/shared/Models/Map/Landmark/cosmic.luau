--!strict
-- Marco temático da área Galáxia / Cosmic (remodelado do zero em estilo LEGO/voxel):
-- Observatório estelar em degraus com 4 obeliscos de ouro, planeta galáctico flutuante
-- cercado por anéis de Saturno conectados em octógono Neon e luas orbitando.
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

local OBS_1 = Color3.fromHex("#1A0D4F")
local OBS_2 = Color3.fromHex("#2B1266")
local OBS_3 = Color3.fromHex("#311B92")
local OBELISK = Color3.fromHex("#26125C")
local PLANET_A = Color3.fromHex("#4527A0")
local PLANET_B = Color3.fromHex("#5E35B1")
local NEON_PINK = Color3.fromHex("#E040FB")
local NEON_CYAN = Color3.fromHex("#00E5FF")
local NEON_GOLD = Color3.fromHex("#FFD54F")
local MOON_PALE = Color3.fromHex("#FFF59D")
local MOON_BLUE = Color3.fromHex("#80D8FF")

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
	model.Name = "Landmark_cosmic"

	local base = addPart(model, nil, {
		Name = "ObservatoryTier1",
		Size = Vector3.new(60, 4.0, 60),
		CFrame = CFrame.new(0, 2.0, 0),
		Color = OBS_1,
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

	-- Degraus do observatório estelar
	box("ObservatoryTier2", CFrame.new(0, 6.2, 0), Vector3.new(44, 4.6, 44), OBS_2, nil, false, true)
	box("ObservatoryTier3", CFrame.new(0, 10.6, 0), Vector3.new(28, 4.4, 28), OBS_3, nil, false, true)
	box(
		"StarPortalPad",
		CFrame.new(0, 13.0, 0),
		Vector3.new(18, 0.7, 18),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)

	-- 4 Obeliscos estelares cercando o planeta
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			box(
				"StarObelisk",
				CFrame.new(sx * 20, 15.5, sz * 20),
				Vector3.new(5.5, 24, 5.5),
				OBELISK,
				nil,
				false,
				true
			)
			box(
				"ObeliskStripe",
				CFrame.new(sx * 20, 18.0, sz * 20),
				Vector3.new(6.0, 1.8, 6.0),
				NEON_CYAN,
				Enum.Material.Neon,
				true
			)
			box(
				"ObeliskGem",
				CFrame.new(sx * 20, 29.8, sz * 20) * CFrame.Angles(math.rad(45), math.rad(45), 0),
				Vector3.new(4.2, 4.2, 4.2),
				NEON_GOLD,
				Enum.Material.Neon,
				true
			)
		end
	end

	-- Planeta Galáctico voxel flutuando no centro
	local planetCenter = Vector3.new(0, 30, 0)
	box("PlanetCore", CFrame.new(planetCenter), Vector3.new(18, 18, 18), PLANET_A)
	box("PlanetBulgeX", CFrame.new(planetCenter), Vector3.new(21, 12, 12), PLANET_B)
	box("PlanetBulgeZ", CFrame.new(planetCenter), Vector3.new(12, 12, 21), PLANET_B)
	box("PlanetBulgeY", CFrame.new(planetCenter), Vector3.new(12, 21, 12), PLANET_B)
	box(
		"PlanetEquator",
		CFrame.new(planetCenter),
		Vector3.new(22, 2.6, 14),
		NEON_PINK,
		Enum.Material.Neon,
		true
	)

	-- Anéis de Saturno inclinados em octógono perfeitamente conectado no mesmo plano orbital!
	local ringTilt = CFrame.new(planetCenter) * CFrame.Angles(math.rad(22), 0, math.rad(-14))
	local ringR = 19.5
	local ringCols = { NEON_CYAN, NEON_PINK, NEON_GOLD, MOON_BLUE }
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		local localCF = CFrame.new(math.cos(a) * ringR, 0, math.sin(a) * ringR)
			* CFrame.Angles(0, -a + math.pi * 0.5, 0)
		box(
			"SaturnRing_" .. i,
			ringTilt * localCF,
			Vector3.new(16.4, 1.8, 2.8),
			ringCols[(i % 4) + 1],
			Enum.Material.Neon,
			true
		)
	end

	-- Duas luas orbitando o planeta
	box(
		"MoonGold",
		CFrame.new(-16, 44, -12) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		Vector3.new(5.0, 5.0, 5.0),
		MOON_PALE,
		Enum.Material.Neon,
		true
	)
	box(
		"MoonCyan",
		CFrame.new(18, 20, 14) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		Vector3.new(4.2, 4.2, 4.2),
		MOON_BLUE,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
