--!strict
-- Portal Monumental de Área (ZoneGate) remodelado do zero em estilo LEGO/voxel.
-- Torres gêmeas com vitrais Neon, contrafortes, ameias, faróis, bandeiras, boias náuticas,
-- viga aérea com faixa Neon + lanternas penduradas e moldura coroada na placa ZoneSign.
-- Pivô em (0, 0, 0) no centro do canal ao nível da água.
-- Peça obrigatória: "ZoneSign" (~70x16x1, lisa, sem pinos, face +Z livre virada para a doca).

local ZoneGate = {}

export type Params = {
	Width: number?,
	ThemeColor: Color3?,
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

local STONE_BASE = Color3.fromHex("#B8B2A6")
local STONE_CAP = Color3.fromHex("#D5C7B2")
local BRICK_CREAM = Color3.fromHex("#F2EBDC")
local BRICK_SHADE = Color3.fromHex("#E2D6BE")
local WOOD_FRAME = Color3.fromHex("#5D4037")
local DARK_IRON = Color3.fromHex("#3E2723")
local GOLD_TRIM = Color3.fromHex("#FFD23F")
local LANTERN_GLOW = Color3.fromHex("#FFE082")
local SIGN_BG = Color3.fromHex("#1B2234")
local BUOY_WHITE = Color3.fromHex("#FFFFFF")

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

function ZoneGate.build(params: Params?): Model
	local width = if params and type(params.Width) == "number" then math.clamp(params.Width, 60, 260) else 120
	local themeColor = if params and typeof(params.ThemeColor) == "Color3"
		then params.ThemeColor
		else Color3.fromHex("#FF6FB5")

	local half = width * 0.5 + 8
	local span = width + 18

	local model = Instance.new("Model")
	model.Name = "ZoneGate"

	-- Viga principal do arco (PrimaryPart)
	local mainSpan = addPart(model, nil, {
		Name = "GateSpan",
		Size = Vector3.new(span, 4.2, 8.2),
		CFrame = CFrame.new(0, 30.5, 0),
		Color = BRICK_CREAM,
		Collide = true,
	})
	model.PrimaryPart = mainSpan

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, mainSpan, {
			Name = name,
			Size = size,
			CFrame = cf,
			Color = color,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- 1) Torres gêmeas de alvenaria LEGO sobre as margens (-X e +X)
	for _, side in { -1, 1 } do
		local tx = side * half

		-- Base de pedra fundando abaixo da água até o patamar
		box("TowerBase", CFrame.new(tx, -0.5, 0), Vector3.new(16, 19, 16), STONE_BASE, nil, false, true)
		box("TowerPlinth", CFrame.new(tx, 9.6, 0), Vector3.new(14.6, 1.4, 14.6), STONE_CAP, nil, false, true)

		-- Corpo principal + faixas coloridas da área + vitrais Neon (+Z e -Z)
		box("TowerBody", CFrame.new(tx, 19.6, 0), Vector3.new(12, 19, 12), BRICK_CREAM, nil, false, true)
		box(
			"TowerBandLow",
			CFrame.new(tx, 14.0, 0),
			Vector3.new(12.6, 2.0, 12.6),
			themeColor,
			nil,
			false,
			false
		)
		box(
			"TowerBandHigh",
			CFrame.new(tx, 23.6, 0),
			Vector3.new(12.6, 2.0, 12.6),
			themeColor,
			nil,
			false,
			false
		)
		box(
			"TowerVitralFront",
			CFrame.new(tx, 19.0, 6.2),
			Vector3.new(4.2, 6.6, 0.6),
			themeColor,
			Enum.Material.Neon,
			true
		)
		box(
			"TowerVitralBack",
			CFrame.new(tx, 19.0, -6.2),
			Vector3.new(4.2, 6.6, 0.6),
			themeColor,
			Enum.Material.Neon,
			true
		)

		-- Contraforte externo dando silhueta de fortaleza costeira
		box(
			"Buttress",
			CFrame.new(tx + side * 6.8, 14.2, 0),
			Vector3.new(3.6, 12.4, 7.6),
			BRICK_SHADE,
			nil,
			false,
			true
		)
		box(
			"ButtressCap",
			CFrame.new(tx + side * 6.8, 21.0, 0),
			Vector3.new(4.2, 1.4, 8.2),
			themeColor,
			nil,
			false,
			false
		)

		-- Coroa da torre + 4 ameias + cristal farol Neon + mastro com bandeira listrada
		box(
			"TurretDeck",
			CFrame.new(tx, 30.6, 0),
			Vector3.new(14.4, 3.0, 14.4),
			BRICK_SHADE,
			nil,
			false,
			true
		)
		box(
			"TurretTrim",
			CFrame.new(tx, 32.8, 0),
			Vector3.new(15.0, 1.4, 15.0),
			themeColor,
			nil,
			false,
			false
		)
		for _, cx in { -5.4, 5.4 } do
			for _, cz in { -5.4, 5.4 } do
				box(
					"Battlement",
					CFrame.new(tx + cx, 35.0, cz),
					Vector3.new(3.2, 3.0, 3.2),
					BRICK_CREAM,
					nil,
					false,
					false
				)
			end
		end
		box(
			"TowerBeacon",
			CFrame.new(tx, 37.4, 0) * CFrame.Angles(0, math.rad(45), 0),
			Vector3.new(4.2, 4.2, 4.2),
			GOLD_TRIM,
			Enum.Material.Neon,
			true
		)
		box("FlagPole", CFrame.new(tx, 43.2, 0), Vector3.new(0.8, 8.6, 0.8), WOOD_FRAME, nil, false, false)
		box(
			"FlagMain",
			CFrame.new(tx + side * 3.8, 45.4, 0),
			Vector3.new(7.0, 3.4, 0.6),
			themeColor,
			nil,
			true,
			false
		)
		box(
			"FlagTip",
			CFrame.new(tx + side * 6.5, 44.8, 0),
			Vector3.new(2.6, 2.0, 0.6),
			GOLD_TRIM,
			nil,
			true,
			false
		)

		-- Mísulas / arcos em degraus ligando as torres à viga aérea
		box(
			"CorbelLow",
			CFrame.new(tx - side * 8.4, 25.4, 0),
			Vector3.new(6.4, 4.6, 7.4),
			BRICK_SHADE,
			nil,
			false,
			false
		)
		box(
			"CorbelHigh",
			CFrame.new(tx - side * 13.4, 28.0, 0),
			Vector3.new(6.4, 3.4, 7.4),
			BRICK_CREAM,
			nil,
			false,
			false
		)

		-- Boias náuticas marcando o portal na água
		local buoyX = side * (width * 0.5 - 4.2)
		box(
			"ChannelBuoy",
			CFrame.new(buoyX, 0.6, 4.0),
			Vector3.new(3.4, 2.8, 3.4),
			themeColor,
			nil,
			false,
			false
		)
		box(
			"ChannelBuoyLamp",
			CFrame.new(buoyX, 2.6, 4.0),
			Vector3.new(1.8, 1.4, 1.8),
			BUOY_WHITE,
			Enum.Material.Neon,
			true
		)
	end

	-- 2) Acabamento da viga aérea + faixa Neon por baixo + 3 lanternas penduradas
	box(
		"SpanGlow",
		CFrame.new(0, 27.85, 0),
		Vector3.new(span - 6, 1.1, 6.2),
		themeColor,
		Enum.Material.Neon,
		true
	)
	box("SpanTrim", CFrame.new(0, 33.2, 0), Vector3.new(span + 2, 1.6, 9.2), themeColor, nil, false, false)
	box("SpanGold", CFrame.new(0, 34.4, 0), Vector3.new(span, 0.9, 8.6), GOLD_TRIM, nil, false, false)

	for _, lx in { -width * 0.28, 0, width * 0.28 } do
		box("HangChain", CFrame.new(lx, 26.1, 0), Vector3.new(0.7, 2.6, 0.7), DARK_IRON, nil, false, false)
		box(
			"HangLantern",
			CFrame.new(lx, 23.8, 0),
			Vector3.new(2.4, 2.4, 2.4),
			LANTERN_GLOW,
			Enum.Material.Neon,
			true
		)
	end

	-- 3) Moldura escultural + Placa obrigatória ZoneSign (70x16x1, face +Z lisa voltada para a doca!)
	local signW = 70
	local signH = 16
	local signY = 43.4
	box(
		"SignFrame",
		CFrame.new(0, signY, 0),
		Vector3.new(signW + 6, signH + 3.2, 3.0),
		WOOD_FRAME,
		nil,
		false,
		false
	)
	box(
		"SignBackBar",
		CFrame.new(0, signY, -0.4),
		Vector3.new(signW + 8.4, 2.4, 3.2),
		GOLD_TRIM,
		nil,
		false,
		false
	)
	box(
		"SignCrown",
		CFrame.new(0, signY + 10.6, 0),
		Vector3.new(signW * 0.52, 2.4, 3.4),
		themeColor,
		nil,
		false,
		false
	)
	box(
		"SignCrest",
		CFrame.new(0, signY + 13.4, 0) * CFrame.Angles(0, 0, math.rad(45)),
		Vector3.new(5.0, 5.0, 2.2),
		GOLD_TRIM,
		Enum.Material.Neon,
		true
	)

	-- Peça obrigatória: ZoneSign — lisa (sem pinos), face +Z (Back) 100% livre voltada para a doca!
	box(
		"ZoneSign",
		CFrame.new(0, signY, 2.0),
		Vector3.new(signW, signH, 1.0),
		SIGN_BG,
		Enum.Material.Plastic,
		true,
		false
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return ZoneGate
