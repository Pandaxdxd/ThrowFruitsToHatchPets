--!strict
-- Doca única larga de tábuas voxel (da areia Z local +20 até a ponta Z local -20).
-- Pivô em (0, 0, 0) no nível da água (no mundo: 0, Zones.WaterLevel, -72).
-- Peças obrigatórias:
--   "Deck" (PrimaryPart, Collide = true, topo em y local 1.5 -> mundo 2.4)
--   "CastLine" (faixa amarela fina atravessando toda a largura perto da ponta, sem colisão)
-- Frente (-Z) sem guarda-corpo para o lançamento. Limite <= 150 peças.

local Dock = {}

export type Params = {
	Width: number?,
}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local WOOD_DECK = Color3.fromHex("#C79663")
local WOOD_RUNNER = Color3.fromHex("#E3B886")
local WOOD_SEAM = Color3.fromHex("#9C6B3D")
local WOOD_STEP = Color3.fromHex("#B07D4F")
local WOOD_BEAM = Color3.fromHex("#6D4C41")
local WOOD_POST = Color3.fromHex("#5D4037")
local WOOD_PILING = Color3.fromHex("#4E342E")
local WOOD_RAIL = Color3.fromHex("#8D5B3E")
local WOOD_CRATE = Color3.fromHex("#A67346")
local DARK_IRON = Color3.fromHex("#3E2723")
local BRASS = Color3.fromHex("#D4A24C")
local BUOY_RED = Color3.fromHex("#E53935")
local BUOY_WHITE = Color3.fromHex("#FFFFFF")
local BUCKET_BLUE = Color3.fromHex("#1E88E5")
local CAST_YELLOW = Color3.fromHex("#FFD600")
local LANTERN_GLOW = Color3.fromHex("#FFE082")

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

function Dock.build(params: Params?): Model
	local width = if params and type(params.Width) == "number" then math.clamp(params.Width, 60, 260) else 120
	local halfW = width * 0.5

	local model = Instance.new("Model")
	model.Name = "Dock"

	-- 1) Deck principal (PrimaryPart, topo em y = 1.5 -> no mundo 0.9 + 1.5 = 2.4)
	local deck = addPart(model, nil, {
		Name = "Deck",
		Size = Vector3.new(width, 1.0, 40),
		CFrame = CFrame.new(0, 1.0, 0),
		Color = WOOD_DECK,
		Collide = true,
	})
	model.PrimaryPart = deck

	local function box(
		name: string,
		pos: Vector3,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, deck, {
			Name = name,
			Size = size,
			CFrame = CFrame.new(pos),
			Color = color,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- 2) Passarela central clara + viga frontal reforçada + frisos de tábuas
	box("CenterRunner", Vector3.new(0, 1.54, 1.5), Vector3.new(22, 0.1, 36), WOOD_RUNNER, nil, false, false)
	box(
		"FrontBeam",
		Vector3.new(0, 1.05, -20.3),
		Vector3.new(width + 1, 1.2, 1.0),
		WOOD_BEAM,
		nil,
		false,
		true
	)
	box("RearBeam", Vector3.new(0, 1.05, 20.3), Vector3.new(width + 1, 1.1, 0.8), WOOD_BEAM, nil, false, true)

	for i = 0, 7 do
		local pz = 17 - i * 4.6
		box(
			"PlankSeam",
			Vector3.new(0, 1.52, pz),
			Vector3.new(width - 2, 0.06, 0.45),
			WOOD_SEAM,
			nil,
			true,
			false
		)
	end

	-- 3) LINHA AMARELA obrigatória (CastLine) atravessando toda a ponta da doca (sem colisão!)
	box(
		"CastLine",
		Vector3.new(0, 1.58, -14),
		Vector3.new(width - 1.6, 0.14, 1.8),
		CAST_YELLOW,
		Enum.Material.Neon,
		true
	)

	-- 4) Escada / rampa de blocos descendo da doca (y=1.5) até a areia (y=-0.7) no lado +Z
	local stairWidth = math.min(30, width * 0.4)
	for step = 1, 3 do
		local frac = step / 3
		local h = 2.2 * frac
		local yCenter = -0.7 + h * 0.5
		local zPos = 26.2 - step * 1.9
		box(
			"Stair_" .. step,
			Vector3.new(0, yCenter, zPos),
			Vector3.new(stairWidth, h, 2.1),
			if step % 2 == 0 then WOOD_DECK else WOOD_STEP,
			nil,
			false,
			true
		)
	end

	-- 5) Guarda-corpos laterais (-X e +X), boias salva-vidas, caixotes e baldes de isca (frente -Z aberta!)
	for _, side in { -1, 1 } do
		local rx = side * (halfW - 1.1)
		box(
			"SideRailTop",
			Vector3.new(rx, 3.7, 1.0),
			Vector3.new(0.85, 0.65, 37.5),
			WOOD_BEAM,
			nil,
			false,
			true
		)
		box(
			"SideRailMid",
			Vector3.new(rx, 2.55, 1.0),
			Vector3.new(0.65, 0.45, 37.5),
			WOOD_RAIL,
			nil,
			false,
			true
		)
		for _, pz in { 18.5, 9.0, -0.5, -10.0, -17.0 } do
			box(
				"RailPost",
				Vector3.new(rx, 2.9, pz),
				Vector3.new(1.25, 2.9, 1.25),
				WOOD_POST,
				nil,
				false,
				true
			)
		end

		-- Boia salva-vidas vermelha e branca no guarda-corpo
		local bx = side * (halfW - 2.0)
		box("LifeBuoyRing", Vector3.new(bx, 2.8, 0), Vector3.new(0.7, 2.5, 2.5), BUOY_RED, nil, true, false)
		box(
			"LifeBuoyCore",
			Vector3.new(bx - side * 0.08, 2.8, 0),
			Vector3.new(0.8, 1.1, 1.1),
			BUOY_WHITE,
			nil,
			true,
			false
		)

		-- Caixotes de pesca e balde azul nos cantos perto da entrada (+Z)
		box(
			"FishingCrateBig",
			Vector3.new(side * (halfW - 7.2), 2.6, 13.8),
			Vector3.new(4.2, 2.2, 4.2),
			WOOD_CRATE,
			nil,
			false,
			true
		)
		box(
			"FishingCrateSmall",
			Vector3.new(side * (halfW - 11.6), 2.3, 14.8),
			Vector3.new(3.0, 1.6, 3.0),
			WOOD_RAIL,
			nil,
			false,
			true
		)
		box(
			"BaitBucket",
			Vector3.new(side * (halfW - 7.0), 4.3, 13.8),
			Vector3.new(1.4, 1.2, 1.4),
			BUCKET_BLUE,
			nil,
			false,
			false
		)
	end

	-- 6) 8 Postes de lanterna acolhedores (nas 4 pontas laterais + corredor central)
	local lanternCoords = {
		Vector3.new(-(halfW - 2.8), 1.5, 17.5),
		Vector3.new(halfW - 2.8, 1.5, 17.5),
		Vector3.new(-(halfW - 2.8), 1.5, -13.0),
		Vector3.new(halfW - 2.8, 1.5, -13.0),
		Vector3.new(-11.5, 1.5, 17.5),
		Vector3.new(11.5, 1.5, 17.5),
		Vector3.new(-11.5, 1.5, -13.0),
		Vector3.new(11.5, 1.5, -13.0),
	}
	for _, base in lanternCoords do
		box(
			"LanternBase",
			base + Vector3.new(0, 0.45, 0),
			Vector3.new(1.7, 0.9, 1.7),
			WOOD_BEAM,
			nil,
			false,
			true
		)
		box(
			"LanternPole",
			base + Vector3.new(0, 3.9, 0),
			Vector3.new(0.7, 6.2, 0.7),
			WOOD_PILING,
			nil,
			false,
			true
		)
		box(
			"LanternLamp",
			base + Vector3.new(0, 7.6, 0),
			Vector3.new(1.5, 1.6, 1.5),
			LANTERN_GLOW,
			Enum.Material.Neon,
			true,
			false
		)
		box(
			"LanternCap",
			base + Vector3.new(0, 8.65, 0),
			Vector3.new(2.2, 0.5, 2.2),
			DARK_IRON,
			nil,
			false,
			false
		)
		box("LanternTip", base + Vector3.new(0, 9.1, 0), Vector3.new(1.0, 0.4, 1.0), BRASS, nil, false, false)
	end

	-- 7) Pilares de madeira mergulhando sob a doca até o fundo do canal
	local pilingCols = 6
	for i = 0, pilingCols - 1 do
		local frac = i / (pilingCols - 1)
		local px = -(halfW - 5) + frac * (width - 10)
		box(
			"PilingFront",
			Vector3.new(px, -2.5, -18.5),
			Vector3.new(2.0, 7.0, 2.0),
			WOOD_PILING,
			nil,
			false,
			false
		)
		box(
			"PilingMid",
			Vector3.new(px, -2.5, 2.0),
			Vector3.new(2.0, 7.0, 2.0),
			WOOD_PILING,
			nil,
			false,
			false
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Dock
