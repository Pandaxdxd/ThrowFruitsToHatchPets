--!strict
-- Marco temático da área Cogumelos (remodelado do zero em estilo LEGO/voxel):
-- Torre-Cogumelo Gigante vermelha com pintas brancas, chapéus laterais em espiral,
-- lamelas bioluminescentes, porta aconchegante (-X) e jardim de cogumelos brilhantes.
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

local GRASS = Color3.fromHex("#7CB342")
local STEM = Color3.fromHex("#FFF3E0")
local STEM_SHADE = Color3.fromHex("#F5DFC4")
local CAP_RED = Color3.fromHex("#E53935")
local CAP_DARK = Color3.fromHex("#C62828")
local CAP_PURPLE = Color3.fromHex("#AB47BC")
local SPOT_WHITE = Color3.fromHex("#FFFFFF")
local GILL_GLOW = Color3.fromHex("#FFE082")
local SPORE_CYAN = Color3.fromHex("#80F7FF")
local DOOR_WOOD = Color3.fromHex("#6D4C41")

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
	model.Name = "Landmark_mushroom"

	local base = addPart(model, nil, {
		Name = "GladeBase",
		Size = Vector3.new(62, 1.8, 62),
		CFrame = CFrame.new(0, 0.9, 0),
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

	-- Torre-Cogumelo colossal central
	box("MainStemBase", CFrame.new(4, 6.0, 0), Vector3.new(18, 9.0, 18), STEM_SHADE, nil, false, true)
	box("MainStemMid", CFrame.new(4, 17.5, 0), Vector3.new(15, 14.5, 15), STEM, nil, false, true)
	box("MainDoor", CFrame.new(-5.2, 5.2, 0), Vector3.new(0.8, 6.8, 5.2), DOOR_WOOD)
	box(
		"MainWindow1",
		CFrame.new(-3.7, 15.0, 0),
		Vector3.new(0.6, 3.8, 3.8),
		GILL_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"MainWindow2",
		CFrame.new(4, 15.0, -7.7),
		Vector3.new(3.8, 3.8, 0.6),
		GILL_GLOW,
		Enum.Material.Neon,
		true
	)

	-- Lamelas brilhantes + grande chapéu vermelho pintado de branco
	box("MainGills", CFrame.new(4, 25.4, 0), Vector3.new(28, 2.4, 28), GILL_GLOW, Enum.Material.Neon, true)
	box("MainCap1", CFrame.new(4, 29.2, 0), Vector3.new(36, 5.4, 36), CAP_RED, nil, false, true)
	box("MainCap2", CFrame.new(4, 34.4, 0), Vector3.new(26, 5.0, 26), CAP_RED)
	box("MainCap3", CFrame.new(4, 38.8, 0), Vector3.new(15, 3.8, 15), CAP_DARK)
	for _, sp in
		{
			Vector3.new(-10, 32.1, -9),
			Vector3.new(-10, 32.1, 10),
			Vector3.new(16, 32.1, -10),
			Vector3.new(17, 32.1, 9),
			Vector3.new(-4, 37.1, 6),
			Vector3.new(10, 37.1, -6),
			Vector3.new(4, 40.9, 0),
		}
	do
		box("CapSpot", CFrame.new(sp), Vector3.new(4.8, 0.8, 4.8), SPOT_WHITE, nil, true)
	end

	-- 3 Cogumelos satélites ao redor + esporos brilhantes flutuantes
	local minis = {
		{ x = -16, z = -16, h = 12, cap = 15, col = CAP_PURPLE, glow = SPORE_CYAN },
		{ x = -16, z = 16, h = 14, cap = 16, col = CAP_RED, glow = GILL_GLOW },
		{ x = 18, z = -20, h = 17, cap = 18, col = CAP_PURPLE, glow = SPORE_CYAN },
	}
	for i, m in minis do
		box(
			"MiniStem_" .. i,
			CFrame.new(m.x, 1.8 + m.h * 0.5, m.z),
			Vector3.new(5.5, m.h, 5.5),
			STEM,
			nil,
			false,
			true
		)
		box(
			"MiniGill_" .. i,
			CFrame.new(m.x, 1.8 + m.h + 0.5, m.z),
			Vector3.new(m.cap - 3, 1.4, m.cap - 3),
			m.glow,
			Enum.Material.Neon,
			true
		)
		box("MiniCap_" .. i, CFrame.new(m.x, 1.8 + m.h + 2.8, m.z), Vector3.new(m.cap, 3.4, m.cap), m.col)
		box(
			"MiniTop_" .. i,
			CFrame.new(m.x, 1.8 + m.h + 5.2, m.z),
			Vector3.new(m.cap * 0.58, 2.2, m.cap * 0.58),
			m.col
		)
		box(
			"MiniSpot_" .. i,
			CFrame.new(m.x - 2.4, 1.8 + m.h + 4.7, m.z + 2.0),
			Vector3.new(2.6, 0.6, 2.6),
			SPOT_WHITE,
			nil,
			true
		)
	end

	box(
		"SporeOrbA",
		CFrame.new(-12, 24, -4),
		Vector3.new(2.2, 2.2, 2.2),
		SPORE_CYAN,
		Enum.Material.Neon,
		true
	)
	box("SporeOrbB", CFrame.new(-8, 21, 10), Vector3.new(1.8, 1.8, 1.8), GILL_GLOW, Enum.Material.Neon, true)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
