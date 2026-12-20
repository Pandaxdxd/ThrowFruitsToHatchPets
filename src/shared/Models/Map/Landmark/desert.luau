--!strict
-- Marco temático da área Deserto (remodelado do zero em estilo LEGO/voxel):
-- Grande Pirâmide dourada em degraus com escadaria central (-X), topo Neon solar,
-- obeliscos gêmeos, lagoa de oásis turquesa e tamareiras.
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

local SAND_BASE = Color3.fromHex("#F5CA78")
local PYR_A = Color3.fromHex("#E6B35C")
local PYR_B = Color3.fromHex("#D49B44")
local PYR_C = Color3.fromHex("#C28430")
local STONE_OB = Color3.fromHex("#EBD2A0")
local BLUE_TRIM = Color3.fromHex("#1E88E5")
local GOLD_GLOW = Color3.fromHex("#FFD54F")
local OASIS_WATER = Color3.fromHex("#26C6DA")
local PALM_TRUNK = Color3.fromHex("#7D5236")
local PALM_LEAF = Color3.fromHex("#43A047")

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
	model.Name = "Landmark_desert"

	local base = addPart(model, nil, {
		Name = "DesertPlinth",
		Size = Vector3.new(68, 2.0, 68),
		CFrame = CFrame.new(0, 1.0, 0),
		Color = SAND_BASE,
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

	-- Pirâmide escalonada de 7 camadas com capitel dourado Neon
	for i = 0, 6 do
		local w = 52 - i * 6.8
		local y = 4.5 + i * 5.2
		local col = if i % 3 == 0 then PYR_A elseif i % 3 == 1 then PYR_B else PYR_C
		box("PyrTier_" .. i, CFrame.new(6, y, 0), Vector3.new(w, 5.2, w), col, nil, false, true)
	end
	box(
		"PyrCapstone",
		CFrame.new(6, 42.5, 0),
		Vector3.new(7.5, 5.0, 7.5),
		GOLD_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"PyrSunOrb",
		CFrame.new(6, 48.0, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		Vector3.new(4.5, 4.5, 4.5),
		GOLD_GLOW,
		Enum.Material.Neon,
		true
	)

	-- Escadaria monumental e portal do faraó voltado para o canal (-X)
	for s = 0, 4 do
		box(
			"GrandStair_" .. s,
			CFrame.new(-19 + s * 3.4, 3.2 + s * 2.4, 0),
			Vector3.new(4.0, 2.4, 12.0),
			STONE_OB,
			nil,
			false,
			true
		)
	end
	box("PortalFrame", CFrame.new(-15, 10.0, 0), Vector3.new(4.0, 14.0, 15.0), BLUE_TRIM)
	box(
		"PortalGlow",
		CFrame.new(-17.1, 9.2, 0),
		Vector3.new(0.6, 10.0, 9.0),
		GOLD_GLOW,
		Enum.Material.Neon,
		true
	)

	-- Obeliscos gêmeos na frente (-X) com faixas azul-lápis e pontas de ouro
	for _, oz in { -18, 18 } do
		box("ObeliskBase", CFrame.new(-25, 4.0, oz), Vector3.new(7.5, 4.0, 7.5), PYR_C, nil, false, true)
		box(
			"ObeliskShaft",
			CFrame.new(-25, 15.5, oz),
			Vector3.new(4.8, 19.0, 4.8),
			STONE_OB,
			nil,
			false,
			true
		)
		box("ObeliskBand", CFrame.new(-25, 18.0, oz), Vector3.new(5.2, 2.2, 5.2), BLUE_TRIM)
		box(
			"ObeliskTip",
			CFrame.new(-25, 27.0, oz),
			Vector3.new(3.6, 4.2, 3.6),
			GOLD_GLOW,
			Enum.Material.Neon,
			true
		)
	end

	-- Oásis com água turquesa e 2 palmeiras ao lado da entrada
	box("OasisPool", CFrame.new(-27, 2.2, 0), Vector3.new(12, 0.7, 22), OASIS_WATER, nil, true)
	for _, pz in { -28, 28 } do
		box("OasisTrunk", CFrame.new(-14, 7.0, pz), Vector3.new(2.0, 10.0, 2.0), PALM_TRUNK)
		box("OasisLeafX", CFrame.new(-14, 12.6, pz), Vector3.new(9.0, 1.4, 2.8), PALM_LEAF)
		box("OasisLeafZ", CFrame.new(-14, 12.6, pz), Vector3.new(2.8, 1.4, 9.0), PALM_LEAF)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
