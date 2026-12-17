--!strict
-- Modelo LEGO/voxel do cercado dos pets (aparece 12 vezes na ilha inicial).
-- Pivô no centro da base no chão (y = 0), com o portão e a placa virados para -Z (praça).
-- Peças obrigatórias: "Floor" (PrimaryPart, 42x25 livre de decorações) e "PenSign" (12x4.4x0.6, frente -Z lisa).
-- Peças que bloqueiam o jogador levam o atributo Collide = true para o backend ativar a colisão.

local Pen = {}

local BASE_W = 46
local BASE_D = 36
local BASE_H = 0.3

local FLOOR_W = 42
local FLOOR_H = 0.4
local FLOOR_D = 25
local FLOOR_Y = 0.35 -- topo em y = 0.55 (sobe 0.25 sobre a base)
local FLOOR_Z = -3.5 -- ocupa Z de -16.0 até +9.0 (sem nenhuma decoração em cima)

local FENCE_X = 22.4
local FENCE_Z_FRONT = -17.4
local FENCE_Z_BACK = 17.4
local GATE_POST_X = 6.5 -- abertura livre de 11 studs entre as bases dos pilares (-5.5 a +5.5)

local COLOR_BASE = Color3.fromHex("#C8A882")
local COLOR_FLOOR = Color3.fromHex("#8CD662")
local COLOR_PAVER_A = Color3.fromHex("#E6DAC8")
local COLOR_PAVER_B = Color3.fromHex("#D5C7B2")

local COLOR_STONE = Color3.fromHex("#B8B2A6")
local COLOR_STONE_DARK = Color3.fromHex("#9E988E")
local COLOR_STONE_LIGHT = Color3.fromHex("#C8C2B8")

local COLOR_WOOD = Color3.fromHex("#8D5B3E")
local COLOR_WOOD_DARK = Color3.fromHex("#6B422C")
local COLOR_WOOD_MID = Color3.fromHex("#7A4E35")
local COLOR_RAIL = Color3.fromHex("#FAF5EC")
local COLOR_RAIL_SHADE = Color3.fromHex("#E8DFD1")

local COLOR_SIGN = Color3.fromHex("#5D4037")
local COLOR_GOLD = Color3.fromHex("#FFC93C")
local COLOR_HONEY = Color3.fromHex("#D4A359")
local COLOR_IRON = Color3.fromHex("#3E3A37")
local COLOR_GLOW = Color3.fromHex("#FFE082")

local COLOR_BARN_DEFAULT = Color3.fromHex("#D94E48")
local COLOR_ROOF_DEFAULT = Color3.fromHex("#5D4037")
local COLOR_ROOF_DARK = Color3.fromHex("#4A3228")
local COLOR_ROOF_RIDGE = Color3.fromHex("#3B261E")
local COLOR_TRIM = Color3.fromHex("#FFF8EE")
local COLOR_BRICK = Color3.fromHex("#B7473E")
local COLOR_SMOKE = Color3.fromHex("#F5F5F5")
local COLOR_STEP = Color3.fromHex("#A67C52")

local COLOR_HAY_A = Color3.fromHex("#F2C94C")
local COLOR_HAY_B = Color3.fromHex("#E5B53B")
local COLOR_HAY_C = Color3.fromHex("#F7D76E")
local COLOR_TWINE = Color3.fromHex("#B0842A")

local COLOR_WATER = Color3.fromHex("#3BC8F2")
local COLOR_SHIMMER = Color3.fromHex("#A6EEFF")
local COLOR_LILY_A = Color3.fromHex("#5CB85C")
local COLOR_LILY_B = Color3.fromHex("#66BB6A")
local COLOR_LOTUS = Color3.fromHex("#FF80AB")
local COLOR_REED = Color3.fromHex("#558B2F")

local COLOR_HEDGE = Color3.fromHex("#4CAF50")
local COLOR_BUSH_A = Color3.fromHex("#3FA34D")
local COLOR_BUSH_B = Color3.fromHex("#66BB44")

type BlockSpec = {
	Name: string,
	Size: Vector3,
	Position: Vector3,
	Color: Color3,
	Material: Enum.Material?,
	SmoothTop: boolean?,
	Collide: boolean?,
}

local function makePart(parent: Model, root: BasePart?, spec: BlockSpec): Part
	local part = Instance.new("Part")
	part.Name = spec.Name
	part.Size = spec.Size
	part.CFrame = CFrame.new(spec.Position)
	part.Color = spec.Color
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true

	local material = spec.Material or Enum.Material.Plastic
	part.Material = material
	if material == Enum.Material.Plastic and not spec.SmoothTop then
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

	part.Parent = parent
	if root and part ~= root then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	return part
end

local function buildGround(model: Model): Part
	-- Floor é a PrimaryPart: plana, reta, sem decorações em cima. PivotOffset ajusta o pivô do Model para (0, 0, 0).
	local floor = makePart(model, nil, {
		Name = "Floor",
		Size = Vector3.new(FLOOR_W, FLOOR_H, FLOOR_D),
		Position = Vector3.new(0, FLOOR_Y, FLOOR_Z),
		Color = COLOR_FLOOR,
		Collide = true,
	})
	floor.PivotOffset = CFrame.new(0, -FLOOR_Y, -FLOOR_Z)
	model.PrimaryPart = floor

	makePart(model, floor, {
		Name = "PenBase",
		Size = Vector3.new(BASE_W, BASE_H, BASE_D),
		Position = Vector3.new(0, BASE_H / 2, 0),
		Color = COLOR_BASE,
		Collide = true,
	})

	-- Pedras de entrada no vão do portão (todas em Z <= -16.20, fora do Floor)
	local pavers = {
		{ x = -2.2, z = -17.5, color = COLOR_PAVER_A },
		{ x = 2.2, z = -17.5, color = COLOR_PAVER_B },
		{ x = -1.6, z = -16.55, color = COLOR_PAVER_B },
		{ x = 1.6, z = -16.55, color = COLOR_PAVER_A },
	}
	for i, paver in pavers do
		makePart(model, floor, {
			Name = "EntryPaver" .. i,
			Size = Vector3.new(2.6, 0.12, 0.7),
			Position = Vector3.new(paver.x, BASE_H + 0.06, paver.z),
			Color = paver.color,
		})
	end

	return floor
end

local function buildGateAndSign(model: Model, floor: Part, accentColor: Color3)
	for _, side in { -1, 1 } do
		local px = side * GATE_POST_X
		makePart(model, floor, {
			Name = "GatePlinth",
			Size = Vector3.new(2.0, 1.3, 1.6),
			Position = Vector3.new(px, BASE_H + 0.65, FENCE_Z_FRONT),
			Color = COLOR_STONE,
			Collide = true,
		})
		makePart(model, floor, {
			Name = "GatePost",
			Size = Vector3.new(1.5, 6.5, 1.5),
			Position = Vector3.new(px, BASE_H + 1.3 + 3.25, FENCE_Z_FRONT),
			Color = COLOR_WOOD,
			Collide = true,
		})
		makePart(model, floor, {
			Name = "GateFinial",
			Size = Vector3.new(1.3, 0.5, 1.6),
			Position = Vector3.new(side * 7.35, 9.25, FENCE_Z_FRONT),
			Color = COLOR_WOOD_DARK,
		})
		makePart(model, floor, {
			Name = "GateBracket",
			Size = Vector3.new(1.2, 1.2, 1.0),
			Position = Vector3.new(side * 5.15, 7.5, FENCE_Z_FRONT),
			Color = COLOR_WOOD_DARK,
		})
		-- Lanterna pendurada do lado de fora de cada pilar do portão
		makePart(model, floor, {
			Name = "LanternArm",
			Size = Vector3.new(1.3, 0.35, 0.35),
			Position = Vector3.new(side * 7.8, 7.1, FENCE_Z_FRONT),
			Color = COLOR_IRON,
		})
		makePart(model, floor, {
			Name = "LanternCap",
			Size = Vector3.new(1.1, 0.3, 1.1),
			Position = Vector3.new(side * 8.2, 6.85, FENCE_Z_FRONT),
			Color = COLOR_IRON,
		})
		local lamp = makePart(model, floor, {
			Name = "GateLantern",
			Size = Vector3.new(0.85, 1.15, 0.85),
			Position = Vector3.new(side * 8.2, 6.15, FENCE_Z_FRONT),
			Color = COLOR_GLOW,
			Material = Enum.Material.Neon,
		})
		local light = Instance.new("PointLight")
		light.Color = COLOR_GLOW
		light.Range = 12
		light.Brightness = 0.8
		light.Parent = lamp
	end

	-- Viga superior do portão (vão livre de 7.8 studs de altura abaixo dela)
	makePart(model, floor, {
		Name = "GateBeam",
		Size = Vector3.new(16.0, 0.9, 1.4),
		Position = Vector3.new(0, 8.55, FENCE_Z_FRONT),
		Color = COLOR_WOOD_DARK,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "GateArchTrim",
		Size = Vector3.new(13.2, 0.35, 1.1),
		Position = Vector3.new(0, 9.175, FENCE_Z_FRONT),
		Color = COLOR_HONEY,
	})

	-- PenSign obrigatória: 12 x 4.4 x 0.6, face da frente (-Z) totalmente lisa e desobstruída
	makePart(model, floor, {
		Name = "PenSign",
		Size = Vector3.new(12, 4.4, 0.6),
		Position = Vector3.new(0, 11.75, -17.45),
		Color = COLOR_SIGN,
		SmoothTop = true,
		Collide = true,
	})
	-- Moldura atrás da placa (frente da moldura em Z = -17.30, 0.45 studs atrás da face -Z da PenSign)
	makePart(model, floor, {
		Name = "PenSignFrame",
		Size = Vector3.new(12.8, 5.0, 0.5),
		Position = Vector3.new(0, 11.75, -17.05),
		Color = COLOR_GOLD,
	})
	makePart(model, floor, {
		Name = "SignCrestBase",
		Size = Vector3.new(7.6, 0.45, 0.7),
		Position = Vector3.new(0, 14.475, -17.05),
		Color = accentColor,
	})
	makePart(model, floor, {
		Name = "SignCrestTop",
		Size = Vector3.new(4.0, 0.45, 0.7),
		Position = Vector3.new(0, 14.925, -17.05),
		Color = COLOR_GOLD,
	})
end

local function buildFenceSegment(model: Model, floor: Part, alongX: boolean, center: Vector3, length: number)
	local curbSize = if alongX then Vector3.new(length, 0.8, 0.85) else Vector3.new(0.85, 0.8, length)
	local lowSize = if alongX then Vector3.new(length, 0.45, 0.45) else Vector3.new(0.45, 0.45, length)
	local topSize = if alongX then Vector3.new(length, 0.55, 0.55) else Vector3.new(0.55, 0.55, length)

	makePart(model, floor, {
		Name = "FenceCurb",
		Size = curbSize,
		Position = Vector3.new(center.X, BASE_H + 0.4, center.Z),
		Color = COLOR_STONE_LIGHT,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "FenceRailLow",
		Size = lowSize,
		Position = Vector3.new(center.X, BASE_H + 1.55, center.Z),
		Color = COLOR_RAIL,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "FenceRailTop",
		Size = topSize,
		Position = Vector3.new(center.X, BASE_H + 2.75, center.Z),
		Color = COLOR_RAIL,
		Collide = true,
	})
end

local function buildFence(model: Model, floor: Part)
	-- 4 pilares de canto com base de pedra, corpo de madeira e chapéu em degrau
	local corners = {
		{ x = -FENCE_X, z = FENCE_Z_FRONT, front = true },
		{ x = FENCE_X, z = FENCE_Z_FRONT, front = true },
		{ x = -FENCE_X, z = FENCE_Z_BACK, front = false },
		{ x = FENCE_X, z = FENCE_Z_BACK, front = false },
	}
	for _, corner in corners do
		makePart(model, floor, {
			Name = "CornerBase",
			Size = Vector3.new(1.6, 1.1, 1.6),
			Position = Vector3.new(corner.x, BASE_H + 0.55, corner.z),
			Color = COLOR_STONE,
			Collide = true,
		})
		makePart(model, floor, {
			Name = "CornerPost",
			Size = Vector3.new(1.2, 3.1, 1.2),
			Position = Vector3.new(corner.x, BASE_H + 1.1 + 1.55, corner.z),
			Color = COLOR_WOOD,
			Collide = true,
		})
		makePart(model, floor, {
			Name = "CornerCap",
			Size = Vector3.new(1.6, 0.45, 1.6),
			Position = Vector3.new(corner.x, BASE_H + 4.425, corner.z),
			Color = COLOR_WOOD_DARK,
		})
		if corner.front then
			makePart(model, floor, {
				Name = "CornerGlow",
				Size = Vector3.new(0.8, 0.5, 0.8),
				Position = Vector3.new(corner.x, BASE_H + 4.9, corner.z),
				Color = COLOR_GLOW,
				Material = Enum.Material.Neon,
			})
		end
	end

	-- 5 segmentos da cerca (frente esquerda, frente direita, esquerda, direita e fundo)
	-- Os comprimentos entram levemente nos pilares (mais largos) para encaixe sólido sem frestas.
	buildFenceSegment(model, floor, true, Vector3.new(-14.525, 0, FENCE_Z_FRONT), 14.6)
	buildFenceSegment(model, floor, true, Vector3.new(14.525, 0, FENCE_Z_FRONT), 14.6)
	buildFenceSegment(model, floor, false, Vector3.new(-FENCE_X, 0, 0), FENCE_Z_BACK * 2 - 1.0)
	buildFenceSegment(model, floor, false, Vector3.new(FENCE_X, 0, 0), FENCE_Z_BACK * 2 - 1.0)
	buildFenceSegment(model, floor, true, Vector3.new(0, 0, FENCE_Z_BACK), FENCE_X * 2 - 1.0)

	-- Postes intermediários ao longo da cerca
	local midPosts = {
		{ x = -14.525, z = FENCE_Z_FRONT, cap = true },
		{ x = 14.525, z = FENCE_Z_FRONT, cap = true },
		{ x = -FENCE_X, z = -8.7, cap = false },
		{ x = -FENCE_X, z = 0, cap = false },
		{ x = -FENCE_X, z = 8.7, cap = false },
		{ x = FENCE_X, z = -8.7, cap = false },
		{ x = FENCE_X, z = 0, cap = false },
		{ x = FENCE_X, z = 8.7, cap = false },
		{ x = -7.5, z = FENCE_Z_BACK, cap = false },
		{ x = 7.5, z = FENCE_Z_BACK, cap = false },
	}
	for _, post in midPosts do
		makePart(model, floor, {
			Name = "FencePost",
			Size = Vector3.new(1.0, 3.6, 1.0),
			Position = Vector3.new(post.x, BASE_H + 1.8, post.z),
			Color = COLOR_WOOD_MID,
			Collide = true,
		})
		if post.cap then
			makePart(model, floor, {
				Name = "FencePostCap",
				Size = Vector3.new(1.35, 0.35, 1.35),
				Position = Vector3.new(post.x, BASE_H + 3.775, post.z),
				Color = COLOR_WOOD_DARK,
			})
		end
	end

	-- Detalhes verticais decorativos nos vãos da cerca da frente (visíveis da praça)
	for _, sx in { -18.4, -10.5, 10.5, 18.4 } do
		makePart(model, floor, {
			Name = "FrontPicketAccent",
			Size = Vector3.new(0.75, 2.25, 0.65),
			Position = Vector3.new(sx, BASE_H + 2.0, FENCE_Z_FRONT),
			Color = COLOR_RAIL_SHADE,
		})
	end
end

local function buildCottage(model: Model, floor: Part, barnColor: Color3, roofColor: Color3)
	-- Casinha/celeiro voxel no canto esquerdo do fundo (toda em Z >= +9.50, fora do Floor)
	local bx = -15.2
	local bz = 13.4

	makePart(model, floor, {
		Name = "BarnFoundation",
		Size = Vector3.new(10.8, 0.8, 6.4),
		Position = Vector3.new(bx, BASE_H + 0.4, bz),
		Color = COLOR_STONE_DARK,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "BarnWall",
		Size = Vector3.new(10.0, 5.4, 5.8),
		Position = Vector3.new(bx, BASE_H + 0.8 + 2.7, bz),
		Color = barnColor,
		Collide = true,
	})

	-- 4 quinas brancas em destaque
	for _, dx in { -5.0, 5.0 } do
		for _, dz in { -2.9, 2.9 } do
			makePart(model, floor, {
				Name = "BarnCornerTrim",
				Size = Vector3.new(0.65, 5.4, 0.65),
				Position = Vector3.new(bx + dx, BASE_H + 3.5, bz + dz),
				Color = COLOR_TRIM,
			})
		end
	end

	-- Entrada da casinha (virada para -Z, olhando para a área dos pets)
	makePart(model, floor, {
		Name = "BarnStep",
		Size = Vector3.new(4.4, 0.45, 0.9),
		Position = Vector3.new(bx, BASE_H + 0.225, 9.95),
		Color = COLOR_STEP,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "BarnDoorFrame",
		Size = Vector3.new(4.0, 4.3, 0.16),
		Position = Vector3.new(bx, BASE_H + 2.95, 10.42),
		Color = COLOR_TRIM,
	})
	makePart(model, floor, {
		Name = "BarnDoor",
		Size = Vector3.new(3.2, 3.8, 0.24),
		Position = Vector3.new(bx, BASE_H + 2.7, 10.38),
		Color = COLOR_WOOD_MID,
	})
	makePart(model, floor, {
		Name = "BarnDoorBar",
		Size = Vector3.new(3.3, 0.3, 0.16),
		Position = Vector3.new(bx, BASE_H + 2.7, 10.18),
		Color = COLOR_TRIM,
	})
	makePart(model, floor, {
		Name = "BarnAwning",
		Size = Vector3.new(4.8, 0.4, 0.9),
		Position = Vector3.new(bx, BASE_H + 5.3, 10.05),
		Color = COLOR_WOOD_DARK,
	})

	-- Duas janelas iluminadas na frente com peitoril de madeira
	for _, dx in { -3.2, 3.2 } do
		makePart(model, floor, {
			Name = "BarnWindowFrame",
			Size = Vector3.new(2.0, 2.0, 0.16),
			Position = Vector3.new(bx + dx, BASE_H + 3.5, 10.42),
			Color = COLOR_TRIM,
		})
		makePart(model, floor, {
			Name = "BarnWindowGlow",
			Size = Vector3.new(1.4, 1.4, 0.16),
			Position = Vector3.new(bx + dx, BASE_H + 3.5, 10.30),
			Color = COLOR_GLOW,
			Material = Enum.Material.Neon,
		})
		makePart(model, floor, {
			Name = "BarnWindowSill",
			Size = Vector3.new(2.2, 0.35, 0.5),
			Position = Vector3.new(bx + dx, BASE_H + 2.35, 10.25),
			Color = COLOR_WOOD_DARK,
		})
	end

	-- Janela lateral virada para o centro do cercado (+X)
	makePart(model, floor, {
		Name = "BarnSideWindowFrame",
		Size = Vector3.new(0.16, 2.0, 2.0),
		Position = Vector3.new(bx + 5.08, BASE_H + 3.5, bz),
		Color = COLOR_TRIM,
	})
	makePart(model, floor, {
		Name = "BarnSideWindowGlow",
		Size = Vector3.new(0.16, 1.4, 1.4),
		Position = Vector3.new(bx + 5.2, BASE_H + 3.5, bz),
		Color = COLOR_GLOW,
		Material = Enum.Material.Neon,
	})

	-- Telhado em degraus voxel (5 camadas + cumeeira)
	local roofTiers = {
		{ w = 11.4, h = 0.8, y = BASE_H + 6.6, d = 6.6, color = COLOR_ROOF_DARK, collide = true },
		{ w = 9.2, h = 0.8, y = BASE_H + 7.4, d = 6.6, color = roofColor, collide = false },
		{ w = 7.0, h = 0.8, y = BASE_H + 8.2, d = 6.6, color = COLOR_ROOF_DARK, collide = false },
		{ w = 4.8, h = 0.8, y = BASE_H + 9.0, d = 6.6, color = roofColor, collide = false },
		{ w = 2.6, h = 0.6, y = BASE_H + 9.7, d = 6.9, color = COLOR_ROOF_RIDGE, collide = false },
	}
	for i, tier in roofTiers do
		makePart(model, floor, {
			Name = "BarnRoof" .. i,
			Size = Vector3.new(tier.w, tier.h, tier.d),
			Position = Vector3.new(bx, tier.y, bz),
			Color = tier.color,
			Collide = tier.collide,
		})
	end

	-- Frontão triangular vermelho na frente (-Z) com janela acesa do sótão
	makePart(model, floor, {
		Name = "BarnGableLow",
		Size = Vector3.new(8.0, 1.0, 0.2),
		Position = Vector3.new(bx, BASE_H + 6.7, 10.02),
		Color = barnColor,
	})
	makePart(model, floor, {
		Name = "BarnGableHigh",
		Size = Vector3.new(5.2, 1.0, 0.2),
		Position = Vector3.new(bx, BASE_H + 7.7, 10.02),
		Color = barnColor,
	})
	makePart(model, floor, {
		Name = "BarnLoftFrame",
		Size = Vector3.new(2.0, 1.6, 0.14),
		Position = Vector3.new(bx, BASE_H + 7.4, 9.88),
		Color = COLOR_TRIM,
	})
	makePart(model, floor, {
		Name = "BarnLoftGlow",
		Size = Vector3.new(1.4, 1.0, 0.14),
		Position = Vector3.new(bx, BASE_H + 7.4, 9.78),
		Color = COLOR_GLOW,
		Material = Enum.Material.Neon,
	})

	-- Chaminé de tijolo com fumaça voxel subindo
	makePart(model, floor, {
		Name = "BarnChimney",
		Size = Vector3.new(1.5, 3.0, 1.5),
		Position = Vector3.new(bx + 3.4, BASE_H + 9.6, bz + 1.2),
		Color = COLOR_BRICK,
	})
	makePart(model, floor, {
		Name = "BarnChimneyCap",
		Size = Vector3.new(1.85, 0.35, 1.85),
		Position = Vector3.new(bx + 3.4, BASE_H + 11.275, bz + 1.2),
		Color = COLOR_WOOD_DARK,
	})
	makePart(model, floor, {
		Name = "ChimneySmoke1",
		Size = Vector3.new(1.0, 0.85, 1.0),
		Position = Vector3.new(bx + 3.55, BASE_H + 12.15, bz + 1.25),
		Color = COLOR_SMOKE,
	})
	makePart(model, floor, {
		Name = "ChimneySmoke2",
		Size = Vector3.new(1.3, 0.95, 1.3),
		Position = Vector3.new(bx + 4.1, BASE_H + 13.25, bz + 1.4),
		Color = COLOR_SMOKE,
	})
end

local function buildBackyardProps(model: Model, floor: Part)
	-- Pilha de 3 fardos de feno com amarração (centro-esquerda do fundo, Z >= +13.5)
	local hayBales = {
		{ pos = Vector3.new(-5.6, BASE_H + 0.9, 14.6), color = COLOR_HAY_A },
		{ pos = Vector3.new(-2.8, BASE_H + 0.9, 14.8), color = COLOR_HAY_B },
		{ pos = Vector3.new(-4.2, BASE_H + 2.7, 14.7), color = COLOR_HAY_C },
	}
	for i, bale in hayBales do
		makePart(model, floor, {
			Name = "HayBale" .. i,
			Size = Vector3.new(2.6, 1.8, 2.2),
			Position = bale.pos,
			Color = bale.color,
			Collide = true,
		})
		makePart(model, floor, {
			Name = "HayTwine" .. i,
			Size = Vector3.new(0.28, 1.88, 2.28),
			Position = bale.pos,
			Color = COLOR_TWINE,
		})
	end

	-- Barril de madeira com aros de ferro ao lado do feno
	local barrelX, barrelZ = -7.8, 15.0
	makePart(model, floor, {
		Name = "Barrel",
		Size = Vector3.new(1.9, 2.4, 1.9),
		Position = Vector3.new(barrelX, BASE_H + 1.2, barrelZ),
		Color = COLOR_WOOD_MID,
		Collide = true,
	})
	for i, dy in { 0.65, 1.75 } do
		makePart(model, floor, {
			Name = "BarrelBand" .. i,
			Size = Vector3.new(2.06, 0.26, 2.06),
			Position = Vector3.new(barrelX, BASE_H + dy, barrelZ),
			Color = COLOR_IRON,
		})
	end

	-- Cocho de frutas voxel (homenagem ao tema de frutas e pets, centro-direita do fundo)
	local tx, tz = 2.4, 13.4
	makePart(model, floor, {
		Name = "FruitTrough",
		Size = Vector3.new(5.0, 1.3, 2.2),
		Position = Vector3.new(tx, BASE_H + 0.65, tz),
		Color = COLOR_WOOD,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "FruitTroughBed",
		Size = Vector3.new(4.4, 0.25, 1.6),
		Position = Vector3.new(tx, BASE_H + 1.425, tz),
		Color = COLOR_WOOD_DARK,
	})
	for _, dx in { -2.55, 2.55 } do
		makePart(model, floor, {
			Name = "FruitTroughSide",
			Size = Vector3.new(0.45, 1.6, 2.5),
			Position = Vector3.new(tx + dx, BASE_H + 0.8, tz),
			Color = COLOR_WOOD_DARK,
		})
	end
	local fruits = {
		{
			name = "FruitApple",
			dx = -1.5,
			dz = -0.1,
			size = Vector3.new(0.85, 0.85, 0.85),
			color = "#E53935",
		},
		{
			name = "FruitBanana",
			dx = -0.5,
			dz = 0.15,
			size = Vector3.new(0.95, 0.65, 0.75),
			color = "#FDD835",
		},
		{ name = "FruitGrape", dx = 0.55, dz = -0.15, size = Vector3.new(0.8, 0.8, 0.8), color = "#9C27B0" },
		{ name = "FruitMelon", dx = 1.55, dz = 0.05, size = Vector3.new(1.0, 0.9, 0.9), color = "#43A047" },
	}
	for _, fruit in fruits do
		makePart(model, floor, {
			Name = fruit.name,
			Size = fruit.size,
			Position = Vector3.new(tx + fruit.dx, BASE_H + 1.55 + fruit.size.Y / 2, tz + fruit.dz),
			Color = Color3.fromHex(fruit.color),
		})
	end
end

local function buildPond(model: Model, floor: Part)
	-- Laguinho voxel no canto direito do fundo (toda a borda em Z >= +9.85, fora do Floor)
	local px, pz = 14.8, 13.3

	-- Borda em blocos de pedra cercando a água
	makePart(model, floor, {
		Name = "PondRimBack",
		Size = Vector3.new(10.6, 0.9, 1.1),
		Position = Vector3.new(px, BASE_H + 0.45, pz + 2.9),
		Color = COLOR_STONE_DARK,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "PondRimFront",
		Size = Vector3.new(10.6, 0.9, 1.1),
		Position = Vector3.new(px, BASE_H + 0.45, pz - 2.9),
		Color = COLOR_STONE,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "PondRimLeft",
		Size = Vector3.new(1.1, 0.9, 4.7),
		Position = Vector3.new(px - 4.75, BASE_H + 0.45, pz),
		Color = COLOR_STONE_DARK,
		Collide = true,
	})
	makePart(model, floor, {
		Name = "PondRimRight",
		Size = Vector3.new(1.1, 0.9, 4.7),
		Position = Vector3.new(px + 4.75, BASE_H + 0.45, pz),
		Color = COLOR_STONE_LIGHT,
		Collide = true,
	})

	-- Duas pedras maiores nos cantos de trás do lago
	makePart(model, floor, {
		Name = "PondBoulder1",
		Size = Vector3.new(2.2, 1.5, 1.9),
		Position = Vector3.new(px + 4.35, BASE_H + 0.75, pz + 2.4),
		Color = Color3.fromHex("#8E887E"),
		Collide = true,
	})
	makePart(model, floor, {
		Name = "PondBoulder2",
		Size = Vector3.new(1.7, 1.15, 1.5),
		Position = Vector3.new(px - 4.25, BASE_H + 0.575, pz + 2.3),
		Color = COLOR_STONE_DARK,
		Collide = true,
	})

	-- Água voxel brilhante + reflexos + vitórias-régias + flor de lótus + taboa
	makePart(model, floor, {
		Name = "PondWater",
		Size = Vector3.new(8.4, 0.65, 4.7),
		Position = Vector3.new(px, BASE_H + 0.325, pz),
		Color = COLOR_WATER,
		SmoothTop = true,
	})
	makePart(model, floor, {
		Name = "PondShimmer1",
		Size = Vector3.new(2.0, 0.06, 0.55),
		Position = Vector3.new(px - 1.4, BASE_H + 0.68, pz - 1.0),
		Color = COLOR_SHIMMER,
		SmoothTop = true,
	})
	makePart(model, floor, {
		Name = "PondShimmer2",
		Size = Vector3.new(1.4, 0.06, 0.45),
		Position = Vector3.new(px + 1.2, BASE_H + 0.68, pz + 1.2),
		Color = COLOR_SHIMMER,
		SmoothTop = true,
	})
	makePart(model, floor, {
		Name = "LilyPad1",
		Size = Vector3.new(1.5, 0.14, 1.5),
		Position = Vector3.new(px + 1.6, BASE_H + 0.72, pz - 0.7),
		Color = COLOR_LILY_A,
	})
	makePart(model, floor, {
		Name = "LilyPad2",
		Size = Vector3.new(1.1, 0.14, 1.1),
		Position = Vector3.new(px - 1.8, BASE_H + 0.72, pz + 0.7),
		Color = COLOR_LILY_B,
	})
	makePart(model, floor, {
		Name = "LotusFlower",
		Size = Vector3.new(0.65, 0.45, 0.65),
		Position = Vector3.new(px + 1.6, BASE_H + 1.015, pz - 0.7),
		Color = COLOR_LOTUS,
	})
	makePart(model, floor, {
		Name = "ReedStalk",
		Size = Vector3.new(0.3, 2.4, 0.3),
		Position = Vector3.new(px + 2.9, BASE_H + 1.2, pz + 1.8),
		Color = COLOR_REED,
	})
	makePart(model, floor, {
		Name = "ReedTip",
		Size = Vector3.new(0.45, 0.75, 0.45),
		Position = Vector3.new(px + 2.9, BASE_H + 2.1, pz + 1.8),
		Color = COLOR_WOOD_DARK,
	})
end

local function buildFrontGarden(model: Model, floor: Part)
	-- Canteiros e arbustos encostados por dentro da cerca da frente (Z <= -16.15, fora do Floor)
	local gz = -16.55
	for _, side in { -1, 1 } do
		makePart(model, floor, {
			Name = "FlowerBed",
			Size = Vector3.new(9.0, 0.65, 0.75),
			Position = Vector3.new(side * 14.0, BASE_H + 0.325, gz),
			Color = COLOR_HEDGE,
		})
		makePart(model, floor, {
			Name = "CornerBushLow",
			Size = Vector3.new(1.7, 1.1, 0.8),
			Position = Vector3.new(side * 20.4, BASE_H + 0.55, gz),
			Color = COLOR_BUSH_A,
		})
		makePart(model, floor, {
			Name = "CornerBushTop",
			Size = Vector3.new(1.15, 0.7, 0.65),
			Position = Vector3.new(side * 20.4, BASE_H + 1.45, gz),
			Color = COLOR_BUSH_B,
		})
	end

	local flowers = {
		{ x = -17.2, color = "#FF80AB" },
		{ x = -14.0, color = "#FFD54F" },
		{ x = -10.8, color = "#80D8FF" },
		{ x = 10.8, color = "#CE93D8" },
		{ x = 14.0, color = "#FF80AB" },
		{ x = 17.2, color = "#FFD54F" },
	}
	for i, flower in flowers do
		makePart(model, floor, {
			Name = "Flower" .. i,
			Size = Vector3.new(0.65, 0.65, 0.65),
			Position = Vector3.new(flower.x, BASE_H + 0.975, gz),
			Color = Color3.fromHex(flower.color),
		})
	end
end

function Pen.build(params: { [string]: any }?): Model
	local opts = params or {}
	local barnColor = if typeof(opts.BarnColor) == "Color3" then opts.BarnColor else COLOR_BARN_DEFAULT
	local roofColor = if typeof(opts.RoofColor) == "Color3" then opts.RoofColor else COLOR_ROOF_DEFAULT
	local accentColor = if typeof(opts.AccentColor) == "Color3" then opts.AccentColor else barnColor

	local model = Instance.new("Model")
	model.Name = if type(opts.Name) == "string" then opts.Name else "Pen"

	local floor = buildGround(model)
	buildGateAndSign(model, floor, accentColor)
	buildFence(model, floor)
	buildCottage(model, floor, barnColor, roofColor)
	buildBackyardProps(model, floor)
	buildPond(model, floor)
	buildFrontGarden(model, floor)

	return model
end

return Pen
