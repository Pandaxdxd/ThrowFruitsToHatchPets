--!strict
-- Marco temático da área Cidade Neon (remodelado do zero em estilo LEGO/voxel):
-- Torres gêmeas cyberpunk com faixas Neon ciano/magenta, ponte aérea iluminada,
-- antenas luminosas e grande arco holográfico voltado para o canal (-X).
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

local BASE_DARK = Color3.fromHex("#1A1033")
local TOWER_A = Color3.fromHex("#241447")
local TOWER_B = Color3.fromHex("#1E103D")
local TOWER_TOP = Color3.fromHex("#311B92")
local BRIDGE_DARK = Color3.fromHex("#160B2E")
local NEON_CYAN = Color3.fromHex("#00E5FF")
local NEON_PINK = Color3.fromHex("#E040FB")
local NEON_YELLOW = Color3.fromHex("#FFF59D")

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
	model.Name = "Landmark_neon"

	local base = addPart(model, nil, {
		Name = "CyberPlinth",
		Size = Vector3.new(62, 2.4, 62),
		CFrame = CFrame.new(0, 1.2, 0),
		Color = BASE_DARK,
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

	box(
		"PlinthNeonTrim",
		CFrame.new(0, 2.6, 0),
		Vector3.new(58, 0.5, 58),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)

	-- Torre principal (esquerda, Z = -14)
	box("TowerMain", CFrame.new(4, 24, -14), Vector3.new(22, 44, 22), TOWER_A, nil, false, true)
	for i, ly in { 10, 18, 26, 34, 42 } do
		local col = if i % 2 == 1 then NEON_CYAN else NEON_PINK
		box(
			"MainStripeF",
			CFrame.new(-7.3, ly, -14),
			Vector3.new(0.6, 2.4, 18),
			col,
			Enum.Material.Neon,
			true
		)
		box(
			"MainStripeS",
			CFrame.new(4, ly, -25.3),
			Vector3.new(18, 2.4, 0.6),
			NEON_PINK,
			Enum.Material.Neon,
			true
		)
	end
	box("TowerMainCrown", CFrame.new(4, 48, -14), Vector3.new(16, 4.4, 16), TOWER_TOP)
	box(
		"TowerMainSpire",
		CFrame.new(4, 57, -14),
		Vector3.new(1.8, 14, 1.8),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)
	box(
		"TowerMainOrb",
		CFrame.new(4, 65, -14),
		Vector3.new(3.6, 3.6, 3.6),
		NEON_YELLOW,
		Enum.Material.Neon,
		true
	)

	-- Segunda torre (direita, Z = +15)
	box("TowerSide", CFrame.new(8, 18, 15), Vector3.new(20, 32, 20), TOWER_B, nil, false, true)
	for i, ly in { 8, 16, 24, 30 } do
		local col = if i % 2 == 0 then NEON_CYAN else NEON_PINK
		box("SideStripeF", CFrame.new(-2.3, ly, 15), Vector3.new(0.6, 2.2, 16), col, Enum.Material.Neon, true)
		box(
			"SideStripeS",
			CFrame.new(8, ly, 25.3),
			Vector3.new(16, 2.2, 0.6),
			NEON_CYAN,
			Enum.Material.Neon,
			true
		)
	end
	box(
		"TowerSideCrown",
		CFrame.new(8, 36.5, 15),
		Vector3.new(14, 5.0, 14),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)
	box(
		"TowerSideAntenna",
		CFrame.new(8, 43.5, 15),
		Vector3.new(1.5, 9.0, 1.5),
		NEON_PINK,
		Enum.Material.Neon,
		true
	)

	-- Ponte aérea conectando as duas torres
	box("Skybridge", CFrame.new(6, 24, 0.5), Vector3.new(10, 4.6, 12), BRIDGE_DARK, nil, false, true)
	box(
		"SkybridgeWindow",
		CFrame.new(0.8, 24, 0.5),
		Vector3.new(0.6, 3.0, 11),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)
	box(
		"SkybridgeTop",
		CFrame.new(6, 26.8, 0.5),
		Vector3.new(11, 0.8, 12),
		NEON_PINK,
		Enum.Material.Neon,
		true
	)

	-- Grande arco holográfico frontal (-X) + totem luminoso
	box(
		"HoloArchL",
		CFrame.new(-18, 13.5, -12),
		Vector3.new(3.0, 22, 3.0),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)
	box(
		"HoloArchR",
		CFrame.new(-18, 13.5, 12),
		Vector3.new(3.0, 22, 3.0),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)
	box(
		"HoloArchTop",
		CFrame.new(-18, 24.5, 0),
		Vector3.new(3.2, 3.2, 27),
		NEON_PINK,
		Enum.Material.Neon,
		true
	)
	box(
		"HoloPanel",
		CFrame.new(-18, 17.5, 0),
		Vector3.new(1.2, 7.6, 14),
		NEON_YELLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"HoloPillarL",
		CFrame.new(-24, 7.0, -20),
		Vector3.new(2.8, 10, 2.8),
		NEON_PINK,
		Enum.Material.Neon,
		true
	)
	box(
		"HoloPillarR",
		CFrame.new(-24, 7.0, 20),
		Vector3.new(2.8, 10, 2.8),
		NEON_PINK,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
