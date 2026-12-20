--!strict
-- Piso em mosaico da praça central + avenidas ligando a doca e os 12 cercados.
-- Pivô em (0, 0, 0), posicionado pelo Layout em (0, 0.2, 0).
-- Peça obrigatória: "SpawnPad" (onde o jogador nasce; backend posiciona o SpawnLocation em cima).
-- Limite <= 150 peças.

local Plaza = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local STONE_CURB = Color3.fromHex("#D5C3A3")
local STONE_PAVE = Color3.fromHex("#EFE2C8")
local STONE_MOSAIC = Color3.fromHex("#E0CCA8")
local STONE_ACCENT = Color3.fromHex("#F7EFE0")
local GOLD_BORDER = Color3.fromHex("#FFD54F")
local SPAWN_COLOR = Color3.fromHex("#FFF8EE")
local PATH_BORDER = Color3.fromHex("#C8B38F")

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

function Plaza.build(_params: { [string]: any }?): Model
	local model = Instance.new("Model")
	model.Name = "Plaza"

	-- Base da praça (PrimaryPart, Z = -25 .. +57, X = -49 .. +49)
	local base = addPart(model, nil, {
		Name = "PlazaCurb",
		Size = Vector3.new(98, 0.28, 82),
		CFrame = CFrame.new(0, 0.14, 16),
		Color = STONE_CURB,
		Collide = true,
	})
	model.PrimaryPart = base

	local function box(
		name: string,
		pos: Vector3,
		size: Vector3,
		color: Color3,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, base, {
			Name = name,
			Size = size,
			CFrame = CFrame.new(pos),
			Color = color,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- Piso principal da praça + ladrilhos em mosaico
	box("PlazaFloor", Vector3.new(0, 0.20, 16), Vector3.new(92, 0.24, 76), STONE_PAVE, false, true)
	for _, mx in { -36, -18, 0, 18, 36 } do
		for _, mz in { -14, 4, 22, 40 } do
			if not (mx == 0 and (mz == 4 or mz == 22 or mz == 40)) then
				box(
					"MosaicTile",
					Vector3.new(mx, 0.24, mz),
					Vector3.new(9.0, 0.22, 9.0),
					STONE_MOSAIC,
					false,
					false
				)
			end
		end
	end

	-- Peça obrigatória: SpawnPad (centro de nascimento em Z = 10) + moldura dourada
	box("SpawnRim", Vector3.new(0, 0.27, 10), Vector3.new(15.6, 0.24, 15.6), GOLD_BORDER, false, true)
	box("SpawnPad", Vector3.new(0, 0.31, 10), Vector3.new(12.6, 0.24, 12.6), SPAWN_COLOR, true, true)
	box("SpawnInnerRing", Vector3.new(0, 0.32, 10), Vector3.new(8.2, 0.25, 8.2), STONE_ACCENT, true, false)

	-- Avenida da praça até a doca (Z = -52 .. -22)
	box("DockPathCurb", Vector3.new(0, 0.13, -37), Vector3.new(20.6, 0.26, 32), PATH_BORDER, false, true)
	box("DockPath", Vector3.new(0, 0.18, -37), Vector3.new(18.0, 0.28, 32), STONE_PAVE, false, true)

	-- Avenida central da praça até os cercados e a cachoeira (Z = 54 .. 158)
	box("CenterPathCurb", Vector3.new(0, 0.13, 106), Vector3.new(20.6, 0.26, 106), PATH_BORDER, false, true)
	box("CenterPath", Vector3.new(0, 0.18, 106), Vector3.new(18.0, 0.28, 106), STONE_PAVE, false, true)

	-- Duas alamedas transversais atendendo as duas fileiras dos 12 cercados (Z = 65 e Z = 116)
	box("PenRow1Curb", Vector3.new(0, 0.12, 65), Vector3.new(362, 0.24, 13.6), PATH_BORDER, false, true)
	box("PenRow1Path", Vector3.new(0, 0.16, 65), Vector3.new(358, 0.26, 11.4), STONE_PAVE, false, true)
	box("PenRow2Curb", Vector3.new(0, 0.12, 116), Vector3.new(362, 0.24, 11.6), PATH_BORDER, false, true)
	box("PenRow2Path", Vector3.new(0, 0.16, 116), Vector3.new(358, 0.26, 9.4), STONE_PAVE, false, true)

	-- Pedras de travessia em frente aos 12 portões
	for _, px in { -165, -99, -33, 33, 99, 165 } do
		box(
			"GatePadFront",
			Vector3.new(px, 0.17, 72.2),
			Vector3.new(12, 0.26, 4.4),
			STONE_ACCENT,
			false,
			false
		)
		box(
			"GatePadBack",
			Vector3.new(px, 0.17, 121.4),
			Vector3.new(12, 0.26, 3.6),
			STONE_ACCENT,
			false,
			false
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Plaza
