--!strict
-- Muralha e cenário épico de fim do canal (depois da área Galáxia / Cosmic).
-- Fecha completamente o horizonte de margem a margem (>= 100 studs de altura),
-- unindo penhascos cósmicos, portal estelar Neon, fenda vulcânica à esquerda e torres neon à direita.
-- Pivô em (0, 0, 0) no centro ao nível da água. Limite <= 150 peças.

local CanalEnd = {}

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

local ROCK_DEEP = Color3.fromHex("#1A0D3D")
local ROCK_MID = Color3.fromHex("#281459")
local ROCK_LIGHT = Color3.fromHex("#3B1F78")
local OBSIDIAN = Color3.fromHex("#1F181E")
local VOLCANO_STONE = Color3.fromHex("#382320")
local LAVA_ORANGE = Color3.fromHex("#FF5722")
local LAVA_GOLD = Color3.fromHex("#FFAB00")
local CYBER_DARK = Color3.fromHex("#181233")
local NEON_CYAN = Color3.fromHex("#00E5FF")
local NEON_MAGENTA = Color3.fromHex("#E040FB")
local NEON_GOLD = Color3.fromHex("#FFD54F")
local STAR_WHITE = Color3.fromHex("#FFF8E1")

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

function CanalEnd.build(params: Params?): Model
	local width = if params and type(params.Width) == "number" then math.clamp(params.Width, 60, 260) else 120
	local totalW = width + 360 -- cobre canal + duas margens de 178 studs sem brechas!

	local model = Instance.new("Model")
	model.Name = "CanalEnd"

	local baseWall = addPart(model, nil, {
		Name = "EndBaseWall",
		Size = Vector3.new(totalW, 56, 36),
		CFrame = CFrame.new(0, 14, -18),
		Color = ROCK_DEEP,
		Collide = true,
	})
	model.PrimaryPart = baseWall

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, baseWall, {
			Name = name,
			Size = size,
			CFrame = cf,
			Color = color,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- 1) Penhasco cósmico em 3 degraus monumentais escondendo 100% do horizonte (>= 95 studs)
	box("CliffTier2", CFrame.new(0, 48, -32), Vector3.new(totalW + 24, 62, 30), ROCK_MID, nil, false, true)
	box("CliffTier3", CFrame.new(0, 68, -48), Vector3.new(totalW + 48, 80, 28), ROCK_LIGHT, nil, false, true)
	box("WaterRim", CFrame.new(0, 1.5, 2), Vector3.new(totalW, 6, 10), OBSIDIAN, nil, false, true)
	box(
		"NebulaRibbon",
		CFrame.new(0, 42, -0.2),
		Vector3.new(totalW - 20, 2.4, 2.0),
		NEON_MAGENTA,
		Enum.Material.Neon,
		true
	)

	-- 2) Grande Portal Galáctico Central (anel octogonal Neon + núcleo estelar + obeliscos gêmeos)
	box("PortalPedestal", CFrame.new(0, 14, 4), Vector3.new(78, 28, 22), ROCK_MID, nil, false, true)
	box("PortalSteps", CFrame.new(0, 4, 16), Vector3.new(60, 8, 10), ROCK_LIGHT, nil, false, true)

	local ringR = 34
	local ringCenterY = 58
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		local rx = math.cos(a) * ringR
		local ry = math.sin(a) * ringR
		local ringCol = if i % 2 == 0 then NEON_CYAN else NEON_MAGENTA
		box(
			"GalaxyRing_" .. i,
			CFrame.new(rx, ringCenterY + ry, 4) * CFrame.Angles(0, 0, a + math.pi * 0.5),
			Vector3.new(28, 5.2, 5.2),
			ringCol,
			Enum.Material.Neon,
			true
		)
	end
	box("PortalCore", CFrame.new(0, ringCenterY, -1), Vector3.new(44, 44, 2.4), ROCK_DEEP, nil, true)
	box(
		"CoreStarA",
		CFrame.new(0, ringCenterY, 2) * CFrame.Angles(0, 0, math.rad(45)),
		Vector3.new(18, 18, 4),
		NEON_GOLD,
		Enum.Material.Neon,
		true
	)
	box(
		"CoreStarB",
		CFrame.new(0, ringCenterY, 3),
		Vector3.new(12, 12, 5),
		STAR_WHITE,
		Enum.Material.Neon,
		true
	)

	for _, side in { -1, 1 } do
		local ox = side * 52
		box("Obelisk", CFrame.new(ox, 44, 8), Vector3.new(14, 88, 14), ROCK_LIGHT, nil, false, true)
		box("ObeliskBand", CFrame.new(ox, 38, 8), Vector3.new(15, 3, 15), NEON_CYAN, Enum.Material.Neon, true)
		box(
			"ObeliskBand2",
			CFrame.new(ox, 66, 8),
			Vector3.new(15, 3, 15),
			NEON_GOLD,
			Enum.Material.Neon,
			true
		)
		box(
			"ObeliskCrystal",
			CFrame.new(ox, 96, 8) * CFrame.Angles(math.rad(45), math.rad(45), 0),
			Vector3.new(9, 9, 9),
			NEON_GOLD,
			Enum.Material.Neon,
			true
		)
	end

	-- 3) Horizonte esquerdo: Vulcão Titânico com rios de lava Neon descendo para o mar
	local vx = -(width * 0.5 + 88)
	box("VolcanoTier1", CFrame.new(vx, 24, -8), Vector3.new(112, 48, 54), VOLCANO_STONE, nil, false, false)
	box("VolcanoTier2", CFrame.new(vx, 58, -14), Vector3.new(84, 34, 44), OBSIDIAN, nil, false, false)
	box("VolcanoTier3", CFrame.new(vx, 86, -18), Vector3.new(56, 28, 34), VOLCANO_STONE, nil, false, false)
	box(
		"VolcanoCrater",
		CFrame.new(vx, 102, -18),
		Vector3.new(34, 6, 22),
		LAVA_ORANGE,
		Enum.Material.Neon,
		true
	)
	box("VolcanoCore", CFrame.new(vx, 106, -18), Vector3.new(20, 5, 14), LAVA_GOLD, Enum.Material.Neon, true)
	box(
		"LavaFallHigh",
		CFrame.new(vx + 8, 72, 10),
		Vector3.new(10, 48, 5),
		LAVA_ORANGE,
		Enum.Material.Neon,
		true
	)
	box(
		"LavaFallLow",
		CFrame.new(vx + 16, 26, 18),
		Vector3.new(14, 52, 6),
		LAVA_GOLD,
		Enum.Material.Neon,
		true
	)

	-- 4) Horizonte direito: Cidadela Neon com torres iluminadas e antenas
	local nx = width * 0.5 + 78
	local towers = {
		{ dx = -24, h = 84, w = 24, col = NEON_CYAN },
		{ dx = 8, h = 108, w = 28, col = NEON_MAGENTA },
		{ dx = 42, h = 76, w = 22, col = NEON_GOLD },
	}
	for idx, tw in towers do
		local tx = nx + tw.dx
		box(
			"CyberTower_" .. idx,
			CFrame.new(tx, tw.h * 0.5, -6),
			Vector3.new(tw.w, tw.h, 24),
			CYBER_DARK,
			nil,
			false,
			false
		)
		for row = 1, 3 do
			box(
				"CyberStripe",
				CFrame.new(tx, row * 22, 6.4),
				Vector3.new(tw.w - 4, 3.0, 1.0),
				tw.col,
				Enum.Material.Neon,
				true
			)
		end
		box(
			"CyberSpire",
			CFrame.new(tx, tw.h + 10, -6),
			Vector3.new(2.6, 20, 2.6),
			tw.col,
			Enum.Material.Neon,
			true
		)
	end

	-- 5) Cristais e estrelas flutuantes sobre a muralha
	local stars = {
		Vector3.new(-88, 92, 8),
		Vector3.new(-38, 102, 10),
		Vector3.new(40, 104, 10),
		Vector3.new(92, 96, 8),
	}
	for i, sp in stars do
		box(
			"HorizonStar_" .. i,
			CFrame.new(sp) * CFrame.Angles(math.rad(35), math.rad(45), 0),
			Vector3.new(6.5, 6.5, 6.5),
			if i % 2 == 0 then NEON_CYAN else NEON_GOLD,
			Enum.Material.Neon,
			true
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return CanalEnd
