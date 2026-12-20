--!strict
-- Moldura do Placar Troféu da praça em estilo LEGO/voxel.
-- Pivô no centro da base no chão (y = 0), frente virada para -Z.
-- Peça obrigatória: "Board" (16x18x1, face -Z lisa, sem pinos; backend coloca o ranking).
-- Limite <= 150 peças.

local Leaderboard = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local STONE_BASE = Color3.fromHex("#B8B2A6")
local STONE_TOP = Color3.fromHex("#D5C7B2")
local WOOD_PILLAR = Color3.fromHex("#5D4037")
local WOOD_BACK = Color3.fromHex("#7D5236")
local WOOD_CAP = Color3.fromHex("#4E342E")
local GOLD = Color3.fromHex("#FFD23F")
local GOLD_GLOW = Color3.fromHex("#FFD54F")
local LANTERN_GLOW = Color3.fromHex("#FFE082")
local BOARD_BG = Color3.fromHex("#1A2540")
local DARK_IRON = Color3.fromHex("#3E2723")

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

function Leaderboard.build(_params: { [string]: any }?): Model
	local model = Instance.new("Model")
	model.Name = "Leaderboard"

	local base = addPart(model, nil, {
		Name = "PodiumBase",
		Size = Vector3.new(24.0, 1.6, 6.6),
		CFrame = CFrame.new(0, 0.8, 0),
		Color = STONE_BASE,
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

	-- Segundo degrau de pedra + pilares laterais + painel traseiro de madeira
	box("PodiumStep", CFrame.new(0, 2.05, 0), Vector3.new(21.2, 1.0, 5.2), STONE_TOP, nil, false, true)
	box("PillarLeft", CFrame.new(-9.8, 12.2, 0), Vector3.new(2.4, 20.6, 2.6), WOOD_PILLAR, nil, false, true)
	box("PillarRight", CFrame.new(9.8, 12.2, 0), Vector3.new(2.4, 20.6, 2.6), WOOD_PILLAR, nil, false, true)
	box("FrameBack", CFrame.new(0, 12.2, 0.45), Vector3.new(18.6, 19.8, 1.6), WOOD_BACK, nil, false, true)
	box("FrameGoldBottom", CFrame.new(0, 2.75, -0.35), Vector3.new(18.0, 0.7, 1.4), GOLD, nil, false, false)
	box("FrameGoldTop", CFrame.new(0, 21.65, -0.35), Vector3.new(18.0, 0.7, 1.4), GOLD, nil, false, false)

	-- Peça obrigatória: Board (16x18x1, face -Z lisa e livre!)
	box(
		"Board",
		CFrame.new(0, 12.2, -0.75),
		Vector3.new(16.0, 18.0, 1.0),
		BOARD_BG,
		Enum.Material.Plastic,
		true,
		true
	)

	-- Telhado protetor + coroa dourada + troféu losango Neon + 2 lanternas nos pilares
	box("RoofMain", CFrame.new(0, 23.2, 0), Vector3.new(23.6, 2.0, 4.4), WOOD_PILLAR, nil, false, false)
	box("RoofTrim", CFrame.new(0, 24.6, 0), Vector3.new(16.4, 1.2, 3.0), GOLD, nil, false, false)
	box("RoofCap", CFrame.new(0, 25.5, 0), Vector3.new(11.0, 0.8, 2.4), WOOD_CAP, nil, false, false)
	box(
		"TrophyDiamond",
		CFrame.new(0, 28.0, 0) * CFrame.Angles(0, 0, math.rad(45)),
		Vector3.new(4.2, 4.2, 1.8),
		GOLD_GLOW,
		Enum.Material.Neon,
		true
	)

	for _, sx in { -9.8, 9.8 } do
		box("PillarCap", CFrame.new(sx, 22.8, 0), Vector3.new(3.0, 0.8, 3.2), GOLD, nil, false)
		box("LanternArm", CFrame.new(sx, 24.4, -1.2), Vector3.new(0.7, 0.7, 1.8), DARK_IRON, nil, false)
		box(
			"Lantern",
			CFrame.new(sx, 23.6, -2.0),
			Vector3.new(1.6, 1.8, 1.6),
			LANTERN_GLOW,
			Enum.Material.Neon,
			true
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Leaderboard
