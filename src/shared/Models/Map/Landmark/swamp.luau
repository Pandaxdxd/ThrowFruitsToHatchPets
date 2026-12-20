--!strict
-- Marco temático da área Pântano (remodelado do zero em estilo LEGO/voxel):
-- Grande Árvore-Salgueiro Ancestral sobre ilha musgosa com raízes em arco, cipós Neon,
-- cabana sobre palafitas e caldeirão luminoso virados para o canal (-X).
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

local MUD = Color3.fromHex("#3E2D23")
local MOSS_A = Color3.fromHex("#557A3B")
local MOSS_B = Color3.fromHex("#466630")
local BARK = Color3.fromHex("#4E342E")
local BARK_DARK = Color3.fromHex("#3E2723")
local BAYOU_WATER = Color3.fromHex("#4E6B3A")
local LIME_GLOW = Color3.fromHex("#B2FF59")
local HUT_WOOD = Color3.fromHex("#6D4C41")
local HUT_ROOF = Color3.fromHex("#827717")
local IRON = Color3.fromHex("#263238")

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
	model.Name = "Landmark_swamp"

	local base = addPart(model, nil, {
		Name = "BayouMound",
		Size = Vector3.new(62, 2.0, 62),
		CFrame = CFrame.new(0, 1.0, 0),
		Color = MUD,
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

	-- Lagoa pantanosa + colina musgosa da árvore colossal
	box("BayouPool", CFrame.new(-10, 2.1, 0), Vector3.new(34, 0.5, 44), BAYOU_WATER, nil, true)
	box("MossMound", CFrame.new(10, 3.6, 0), Vector3.new(30, 3.2, 34), MOSS_A, nil, false, true)

	-- Grande Salgueiro Ancestral com raízes retorcidas e copa pendente com cipós Neon
	box("GiantTrunk", CFrame.new(10, 16.5, 0), Vector3.new(11, 24, 11), BARK, nil, false, true)
	for _, r in
		{
			Vector3.new(-8, 4.5, -8),
			Vector3.new(-8, 4.5, 8),
			Vector3.new(8, 4.5, -8),
			Vector3.new(8, 4.5, 8),
		}
	do
		box(
			"GiantRoot",
			CFrame.new(Vector3.new(10, 0, 0) + r) * CFrame.Angles(0, math.rad(45), math.rad(20)),
			Vector3.new(4.5, 9, 4.5),
			BARK_DARK
		)
	end
	box("WillowCanopyMain", CFrame.new(8, 30, 0), Vector3.new(34, 9, 36), MOSS_B)
	box("WillowCanopyTop", CFrame.new(10, 36.5, 0), Vector3.new(22, 6, 24), MOSS_A)
	box("WillowCanopyFront", CFrame.new(-8, 26.5, 0), Vector3.new(14, 7, 22), MOSS_A)

	-- Cipós luminosos pendurados da copa
	for _, v in
		{
			Vector3.new(-12, 18, -8),
			Vector3.new(-12, 17, 8),
			Vector3.new(-4, 19, -15),
			Vector3.new(-4, 18, 15),
			Vector3.new(14, 20, -17),
			Vector3.new(14, 19, 17),
		}
	do
		box("GlowVine", CFrame.new(v), Vector3.new(1.2, 12.5, 1.2), LIME_GLOW, Enum.Material.Neon, true)
	end

	-- Cabana de palafitas na frente (-X) + passarela + caldeirão borbulhando Neon!
	box("HutDeck", CFrame.new(-14, 6.2, -12), Vector3.new(14, 1.0, 14), HUT_WOOD, nil, false, true)
	for _, sx in { -20, -8 } do
		for _, sz in { -18, -6 } do
			box("HutStilt", CFrame.new(sx, 3.6, sz), Vector3.new(1.4, 5.2, 1.4), BARK_DARK, nil, false, true)
		end
	end
	box("HutWalls", CFrame.new(-14, 10.2, -12), Vector3.new(10.5, 7.2, 10.5), HUT_WOOD, nil, false, true)
	box(
		"HutWindow",
		CFrame.new(-19.5, 10.6, -12),
		Vector3.new(0.5, 2.8, 3.4),
		LIME_GLOW,
		Enum.Material.Neon,
		true
	)
	box("HutRoof1", CFrame.new(-14, 14.8, -12), Vector3.new(14, 2.2, 14), HUT_ROOF)
	box("HutRoof2", CFrame.new(-14, 17.0, -12), Vector3.new(9, 2.2, 9), MOSS_A)

	box("Cauldron", CFrame.new(-16, 4.2, 12), Vector3.new(7.5, 4.4, 7.5), IRON, nil, false, true)
	box(
		"CauldronBrew",
		CFrame.new(-16, 6.6, 12),
		Vector3.new(5.8, 0.9, 5.8),
		LIME_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"BrewBubble",
		CFrame.new(-16, 9.2, 12),
		Vector3.new(2.2, 2.2, 2.2),
		LIME_GLOW,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
