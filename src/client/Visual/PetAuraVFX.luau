--!strict
-- Auras 3D animadas estilo LEGO-Voxel para os pets (AGENTS.md seção 5).
-- Versão polida para o Roblox Studio (fiel à prévia 3D e às referências):
--  • Círculo mágico no chão: 1 única Part com SurfaceGui circular perfeito (UICorner 1,0 + UIStroke duplo),
--    colado rente ao piso mesmo quando o pet flutua/pula, sem barras retas quebradas.
--  • Anéis orbitais 3D inclinados: 1 Part pivô com 4 Beams curvos (fórmula Bézier 4/3*r*tan(pi/8)),
--    formando arcos perfeitamente circulares e contínuos com orbes viajando exatamente sobre a linha.
--  • 15 Auréolas Míticas exclusivas (1 por área) em proporção elegante logo acima da cabeça do pet.
--  • Orçamento mobile: 1 loop central a 30 Hz + 1 único workspace:BulkMoveTo + teto global de 2.200 peças.

local RunService = game:GetService("RunService")

export type AuraParams = {
	Model: Model,
	CharacterId: string?,
	Rarity: string?,
	ZoneId: string?,
	ForceAura: string?, -- "celestial" | "guardian" | "themed" | "subtle" | "none"
	Scale: number?,
}

export type AuraHandle = {
	Destroy: () -> (),
}

type AuraTier = "celestial" | "guardian" | "themed" | "subtle" | "none"

type ZoneTheme = {
	Primary: Color3,
	Secondary: Color3,
	Gold: Color3,
	FallDown: boolean,
}

local UPDATE_INTERVAL = 1 / 30
local MAX_GLOBAL_PARTS = 2200
local QUARTER_BEZIER = (4 / 3) * math.tan(math.pi / 8) -- 0.55228475 (arco 90° perfeito)

local C_WHITE = Color3.fromHex("#FFFFFF")
local C_GOLD = Color3.fromHex("#FFD54F")
local C_GOLD_DARK = Color3.fromHex("#C98A1A")
local C_ECLIPSE_DARK = Color3.fromHex("#131224")

local ZONE_THEMES: { [string]: ZoneTheme } = {
	sakura = {
		Primary = Color3.fromHex("#38F5FF"),
		Secondary = Color3.fromHex("#FF4DB8"),
		Gold = C_GOLD,
		FallDown = true,
	},
	bamboo = {
		Primary = Color3.fromHex("#59FFB2"),
		Secondary = Color3.fromHex("#FFD54F"),
		Gold = C_GOLD,
		FallDown = true,
	},
	volcano = {
		Primary = Color3.fromHex("#FF6D00"),
		Secondary = Color3.fromHex("#FFE048"),
		Gold = Color3.fromHex("#FFB300"),
		FallDown = false,
	},
	neon = {
		Primary = Color3.fromHex("#18FFFF"),
		Secondary = Color3.fromHex("#FF4FD8"),
		Gold = Color3.fromHex("#FFCF48"),
		FallDown = false,
	},
	coral = {
		Primary = Color3.fromHex("#4DF5FF"),
		Secondary = Color3.fromHex("#FF6F61"),
		Gold = C_GOLD,
		FallDown = false,
	},
	ice = {
		Primary = Color3.fromHex("#52FFB8"),
		Secondary = Color3.fromHex("#59E0FF"),
		Gold = Color3.fromHex("#CFEFFF"),
		FallDown = true,
	},
	desert = {
		Primary = Color3.fromHex("#FFD54F"),
		Secondary = Color3.fromHex("#2979FF"),
		Gold = Color3.fromHex("#FFC107"),
		FallDown = false,
	},
	swamp = {
		Primary = Color3.fromHex("#B2FF59"),
		Secondary = Color3.fromHex("#38D6C4"),
		Gold = Color3.fromHex("#D4FF66"),
		FallDown = false,
	},
	mushroom = {
		Primary = Color3.fromHex("#FFF066"),
		Secondary = Color3.fromHex("#EA80FC"),
		Gold = C_GOLD,
		FallDown = false,
	},
	candy = {
		Primary = Color3.fromHex("#FF4081"),
		Secondary = Color3.fromHex("#80E2FF"),
		Gold = Color3.fromHex("#FFEE58"),
		FallDown = true,
	},
	sky = {
		Primary = Color3.fromHex("#64C8FF"),
		Secondary = Color3.fromHex("#FFE666"),
		Gold = C_GOLD,
		FallDown = true,
	},
	abyss = {
		Primary = Color3.fromHex("#00F0FF"),
		Secondary = Color3.fromHex("#7C4DFF"),
		Gold = Color3.fromHex("#66E8FF"),
		FallDown = false,
	},
	crystal = {
		Primary = Color3.fromHex("#80F5FF"),
		Secondary = Color3.fromHex("#C780FF"),
		Gold = Color3.fromHex("#E0C8FF"),
		FallDown = false,
	},
	cosmic = {
		Primary = Color3.fromHex("#FFD54F"),
		Secondary = Color3.fromHex("#8C52FF"),
		Gold = C_GOLD,
		FallDown = false,
	},
	event = {
		Primary = Color3.fromHex("#FFD54F"),
		Secondary = Color3.fromHex("#38F5FF"),
		Gold = C_GOLD,
		FallDown = false,
	},
}

local SPECIAL_SUBTLE_IDS: { [string]: boolean } = {
	sakura_kero = true,
	volcano_fagulha = true,
	neon_glitch = true,
	ice_neve = true,
	swamp_pisca = true,
	candy_nuvem = true,
	sky_brisa = true,
	abyss_gelatina = true,
	crystal_ametista = true,
	cosmic_lua = true,
	cosmic_orbita = true,
	event_tenshi = true,
}

type AuraInstance = {
	model: Model,
	zoneId: string,
	tier: AuraTier,
	theme: ZoneTheme,
	scale: number,
	halfHeight: number,
	radius: number,
	floorY: number,
	ringARadius: number,
	ringBRadius: number,
	phase: number,
	folder: Folder,
	destroyed: boolean,
	ancestryConn: RBXScriptConnection?,
	-- 15 Auréolas Míticas exclusivas (proporção elegante logo acima do pet)
	haloParts: { BasePart },
	-- Anéis suaves contínuos (1 Part pivô com 4 Beams circulares cada!)
	ringAPart: BasePart?,
	ringBPart: BasePart?,
	-- Orbes neon viajando exatamente na linha dos anéis
	orbs: { BasePart },
	-- Círculo mágico duplo no chão (1 única Part com SurfaceGui circular perfeito!)
	floorDisc: BasePart?,
	-- Partículas voxel temáticas
	motes: { BasePart },
	partCount: number,
}

local activeAuras: { AuraInstance } = {}
local globalPartCount = 0
local rootFolder: Folder? = nil
local heartbeatConn: RBXScriptConnection? = nil
local accumulator = 0
local elapsed = 0

local function getRootFolder(): Folder
	if rootFolder and rootFolder.Parent then
		return rootFolder
	end
	local existing = workspace:FindFirstChild("PetAuraVFX_Client")
	if existing and existing:IsA("Folder") then
		rootFolder = existing
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "PetAuraVFX_Client"
	folder.Parent = workspace
	rootFolder = folder
	return folder
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	transparency: number,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	if shape then
		p.Shape = shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Parent = parent
	return p
end

-- Cria 1 Part pivô invisível com 4 Beams curvos (90° cada) formando um ANEL 3D CIRCULAR PERFEITO!
local function makeSmoothBeamRing(
	parent: Instance,
	name: string,
	radius: number,
	width: number,
	color: Color3,
	transparency: number?
): Part
	local pivot = makePart(parent, name, Vector3.new(0.2, 0.2, 0.2), color, Enum.Material.SmoothPlastic, 1)
	local attachments: { Attachment } = {}
	for i = 1, 4 do
		local theta = (i - 1) * (math.pi * 0.5)
		local c, sn = math.cos(theta), math.sin(theta)
		local pos = Vector3.new(radius * c, 0, radius * sn)
		-- X local (Axis) tangente ao círculo no sentido de aumento de theta; Y = cima
		local tangent = Vector3.new(-sn, 0, c)
		local att = Instance.new("Attachment")
		att.Name = "Att" .. i
		att.CFrame = CFrame.fromMatrix(pos, tangent, Vector3.yAxis)
		att.Parent = pivot
		attachments[i] = att
	end

	local curve = QUARTER_BEZIER * radius
	local trans = transparency or 0.08
	for i = 1, 4 do
		local beam = Instance.new("Beam")
		beam.Name = "Arc" .. i
		beam.Attachment0 = attachments[i]
		beam.Attachment1 = attachments[(i % 4) + 1]
		beam.CurveSize0 = curve
		beam.CurveSize1 = curve
		beam.Segments = 14
		beam.FaceCamera = true
		beam.Width0 = width
		beam.Width1 = width
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new(trans)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Brightness = 1.9
		beam.Parent = pivot
	end

	return pivot
end

-- Cria 1 única Part fina invisível no chão com SurfaceGui de CÍRCULO MÁGICO LUMINOSO PERFEITO!
local function makeFloorMagicCircle(
	parent: Instance,
	diameter: number,
	outerColor: Color3,
	innerColor: Color3?,
	doubleRing: boolean
): Part
	local disc = makePart(
		parent,
		"FloorMagicDisc",
		Vector3.new(diameter, 0.05, diameter),
		outerColor,
		Enum.Material.SmoothPlastic,
		1
	)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "MagicCircleGui"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(512, 512)
	gui.LightInfluence = 0
	gui.Brightness = 2.2
	gui.AlwaysOnTop = false
	gui.ZOffset = 0.04
	gui.Parent = disc

	local function addRingFrame(
		name: string,
		scaleSize: number,
		strokePx: number,
		color: Color3,
		strokeTrans: number
	)
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Size = UDim2.fromScale(scaleSize, scaleSize)
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.Parent = gui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = frame

		local stroke = Instance.new("UIStroke")
		stroke.Color = color
		stroke.Thickness = strokePx
		stroke.Transparency = strokeTrans
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = frame
	end

	-- Brilho suave difuso sob o anel externo + traço externo principal nítido
	addRingFrame("OuterGlow", 0.90, 22, outerColor, 0.72)
	addRingFrame("OuterRing", 0.90, 8, outerColor, 0.04)

	if doubleRing and innerColor then
		addRingFrame("InnerGlow", 0.76, 16, innerColor, 0.75)
		addRingFrame("InnerRing", 0.76, 7, innerColor, 0.06)
	end

	return disc
end

local function resolveZone(characterId: string?, zoneId: string?): string
	if zoneId and ZONE_THEMES[zoneId] then
		return zoneId
	end
	if characterId then
		local prefix = string.match(characterId, "^([a-z]+)_")
		if prefix and ZONE_THEMES[prefix] then
			return prefix
		end
	end
	return "sakura"
end

local function resolveTier(params: AuraParams): AuraTier
	if params.ForceAura then
		local f = params.ForceAura
		if f == "celestial" or f == "guardian" or f == "themed" or f == "subtle" or f == "none" then
			return f
		end
	end
	local rarity = params.Rarity or ""
	if rarity == "Mythic" then
		return "celestial"
	elseif rarity == "Legendary" then
		return "guardian"
	elseif rarity == "Epic" then
		return "themed"
	elseif params.CharacterId and SPECIAL_SUBTLE_IDS[params.CharacterId] then
		return "subtle"
	end
	return "none"
end

local function measureModel(model: Model): (number, number)
	local ok, _, size = pcall(function()
		return model:GetBoundingBox()
	end)
	if ok and typeof(size) == "Vector3" then
		local h = math.clamp(size.Y, 2.4, 7.5)
		-- Raio compacto e elegante abraçando o pet (sem invadir outros pets do cercado!)
		local r = math.clamp(math.max(size.X, size.Z) * 0.42, 1.55, 2.75)
		return h * 0.5, r
	end
	return 2.35, 1.95
end

local function removeAura(inst: AuraInstance)
	if inst.destroyed then
		return
	end
	inst.destroyed = true
	if inst.ancestryConn then
		inst.ancestryConn:Disconnect()
		inst.ancestryConn = nil
	end
	if inst.folder.Parent then
		inst.folder:Destroy()
	end
	globalPartCount = math.max(0, globalPartCount - inst.partCount)
	for i = #activeAuras, 1, -1 do
		if activeAuras[i] == inst then
			table.remove(activeAuras, i)
			break
		end
	end
	if #activeAuras == 0 and heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
end

-- =============================================================================
-- CONSTRUTOR DAS 15 AURÉOLAS MÍTICAS EXCLUSIVAS (PROPORÇÃO ELEGANTE ~2 STUDS!)
-- =============================================================================
local function createMythicHaloParts(
	zoneId: string,
	folder: Folder,
	s: number,
	addPart: (Part) -> Part
): { BasePart }
	local hp: { BasePart } = {}
	local hs = 0.54 * s -- escala fiel à prévia 3D (auréola elegante ~2 studs sobre a cabeça!)
	local function add(
		name: string,
		size: Vector3,
		col: Color3,
		mat: Enum.Material?,
		trans: number?,
		shape: Enum.PartType?
	)
		local p = makePart(folder, name, size * hs, col, mat or Enum.Material.Neon, trans or 0.04, shape)
		table.insert(hp, addPart(p))
	end

	if zoneId == "sakura" then
		-- 01 SAKURA: Brasão Espiritual da Kitsune (losango dourado + gema ciano + 3 chamas-cauda degradê)
		local ind = Color3.fromHex("#33237A")
		local vio = Color3.fromHex("#8F38F5")
		local sak = Color3.fromHex("#FF4DB8")
		local cyan = Color3.fromHex("#38F5FF")
		for i = 1, 4 do
			add("Frame" .. i, Vector3.new(0.16, 1.05, 0.16), C_GOLD)
		end
		add("IndigoCore", Vector3.new(0.86, 0.86, 0.14), ind, Enum.Material.SmoothPlastic, 0)
		add("CyanGem", Vector3.new(0.50, 0.50, 0.24), cyan, Enum.Material.Neon, 0)
		add("WhiteGlint", Vector3.new(0.24, 0.24, 0.30), C_WHITE, Enum.Material.Neon, 0)
		local plumeCols = { vio, sak, cyan }
		for p = 1, 3 do
			for step = 1, 3 do
				local sc = if p == 2 then 1.15 else 1.0
				local sz = (0.38 - (step - 1) * 0.08) * sc
				add("Plume" .. p .. "_" .. step, Vector3.new(sz * 1.35, sz * 0.9, sz * 0.65), plumeCols[step])
			end
		end
		for k = 1, 4 do
			add("Shard" .. k, Vector3.new(0.19, 0.19, 0.19), if k % 2 == 1 then cyan else sak)
		end
	elseif zoneId == "bamboo" then
		-- 02 BAMBU: Selo Octogonal de Jade + 8 Folhas de Bambu + Cristal Central
		local jade = Color3.fromHex("#2EE08C")
		local mint = Color3.fromHex("#9EFFD4")
		for i = 1, 8 do
			add("Oct" .. i, Vector3.new(0.16, 0.72, 0.16), C_GOLD)
		end
		for i = 1, 8 do
			add("Leaf" .. i, Vector3.new(0.62, 0.22, 0.12), if i % 2 == 1 then jade else mint)
		end
		add("JadeCoreA", Vector3.new(0.68, 0.68, 0.24), jade)
		add("JadeCoreB", Vector3.new(0.36, 0.36, 0.36), mint)
	elseif zoneId == "volcano" then
		-- 03 VULCÃO: Sol Flamejante de 12 Labaredas Vivas!
		local red = Color3.fromHex("#F02A1A")
		local org = Color3.fromHex("#FF7A14")
		local yel = Color3.fromHex("#FFE85C")
		add("SunCoreA", Vector3.new(0.95, 0.95, 0.32), org)
		add("SunCoreB", Vector3.new(0.70, 0.70, 0.42), yel)
		add("SunCoreW", Vector3.new(0.40, 0.40, 0.50), C_WHITE, Enum.Material.Neon, 0)
		for i = 1, 12 do
			local tall = i % 2 == 1
			add(
				"Flame" .. i,
				Vector3.new(if tall then 0.80 else 0.52, if tall then 0.24 else 0.18, 0.15),
				if tall then org else red
			)
		end
	elseif zoneId == "neon" then
		-- 04 NEON: Duplo Hexágono Cyber-Glitch Contra-Rotativo
		local cyan = Color3.fromHex("#18FFFF")
		local mag = Color3.fromHex("#FF3DD6")
		local vio = Color3.fromHex("#7C4DFF")
		for i = 1, 6 do
			add("HexOut" .. i, Vector3.new(0.13, 1.12, 0.13), cyan)
		end
		for i = 1, 6 do
			add("HexIn" .. i, Vector3.new(0.12, 0.74, 0.12), mag)
		end
		for i = 1, 3 do
			add("Node" .. i, Vector3.new(0.22, 0.22, 0.22), C_WHITE, Enum.Material.Neon, 0)
		end
		add("GlitchA", Vector3.new(0.90, 0.10, 0.10), cyan)
		add("GlitchB", Vector3.new(0.70, 0.10, 0.10), mag)
		add("CoreVio", Vector3.new(0.34, 0.34, 0.34), vio)
	elseif zoneId == "coral" then
		-- 05 CORAL: Pérola Real Turquesa + Berço de Corais + Tridente Dourado
		local aqua = Color3.fromHex("#4DF5FF")
		local pearl = Color3.fromHex("#E0FFFF")
		local coral = Color3.fromHex("#FF665E")
		add("PearlA", Vector3.new(0.76, 0.76, 0.76), aqua)
		add("PearlB", Vector3.new(0.54, 0.54, 0.84), pearl, Enum.Material.Neon, 0)
		for i = 1, 5 do
			add("CoralArm" .. i, Vector3.new(0.32, 0.56, 0.18), coral)
		end
		add("TridentBar", Vector3.new(0.95, 0.16, 0.16), C_GOLD)
		add("TridentMid", Vector3.new(0.16, 0.78, 0.16), C_GOLD)
		add("TridentL", Vector3.new(0.15, 0.58, 0.15), C_GOLD)
		add("TridentR", Vector3.new(0.15, 0.58, 0.15), C_GOLD)
		add("TridentGem", Vector3.new(0.24, 0.24, 0.24), aqua, Enum.Material.Neon, 0)
	elseif zoneId == "ice" then
		-- 06 GELEIRA: Floco 6 Pontas + Véu de Aurora Boreal
		local ice = Color3.fromHex("#66E6FF")
		local aurG = Color3.fromHex("#52FFB8")
		local aurV = Color3.fromHex("#9E75FF")
		add("FlakeCore", Vector3.new(0.42, 0.42, 0.22), C_WHITE, Enum.Material.Neon, 0)
		for i = 1, 6 do
			add("Arm" .. i, Vector3.new(1.18, 0.14, 0.14), ice)
		end
		for i = 1, 6 do
			add("Tip" .. i, Vector3.new(0.22, 0.22, 0.22), C_WHITE)
		end
		for k = 1, 5 do
			add(
				"Aurora" .. k,
				Vector3.new(0.20, 1.35, 0.09),
				if k % 2 == 1 then aurG else aurV,
				Enum.Material.Neon,
				0.28
			)
		end
	elseif zoneId == "desert" then
		-- 07 DESERTO: Pirâmide Solar 3D + Olho de Hórus + Asas Egípcias
		local lapis = Color3.fromHex("#2488FF")
		local cyan = Color3.fromHex("#4DE6FF")
		for i = 1, 4 do
			add("PyrEdge" .. i, Vector3.new(0.14, 1.42, 0.14), C_GOLD)
		end
		add("PyrApex", Vector3.new(0.28, 0.28, 0.28), C_WHITE, Enum.Material.Neon, 0)
		add("EyeLapis", Vector3.new(0.60, 0.34, 0.18), lapis)
		add("EyePupil", Vector3.new(0.24, 0.24, 0.28), cyan, Enum.Material.Neon, 0)
		local wingCols = { C_GOLD, lapis, C_GOLD_DARK }
		for side = 1, 2 do
			for tier = 1, 3 do
				local len = 0.85 - (tier - 1) * 0.18
				add("Wing" .. side .. "_" .. tier, Vector3.new(len, 0.16, 0.12), wingCols[tier])
			end
		end
	elseif zoneId == "swamp" then
		-- 08 PÂNTANO: SEM TRIÂNGULO! Apenas 7 foguinhos verdes espectrais passando acima dele!
		local lime = Color3.fromHex("#AEFF4D")
		local emer = Color3.fromHex("#38EB8E")
		for i = 1, 7 do
			add("WispBody" .. i, Vector3.new(0.36, 0.42, 0.36), lime, Enum.Material.Neon, 0.04)
			add("WispTip" .. i, Vector3.new(0.22, 0.32, 0.22), emer, Enum.Material.Neon, 0.14)
		end
	elseif zoneId == "mushroom" then
		-- 09 COGUMELO: Meia-Lua das Fadas + 6 Esporos Bioluminescentes
		local lav = Color3.fromHex("#C78FFF")
		local moonG = Color3.fromHex("#FFF078")
		local mag = Color3.fromHex("#F278FF")
		for i = 1, 7 do
			local thick = 0.34 * (1 - math.abs(i - 4) * 0.14)
			add("Moon" .. i, Vector3.new(thick, 0.46, 0.20), if i % 2 == 1 then lav else moonG)
		end
		for k = 1, 6 do
			add("Spore" .. k, Vector3.new(0.26, 0.20, 0.26), if k % 2 == 1 then moonG else mag)
		end
	elseif zoneId == "candy" then
		-- 10 DOCES: Pirulito Espiral Giratório + Laço Dourado + 4 Mini-Corações Doces
		local pink = Color3.fromHex("#FF408E")
		local sky = Color3.fromHex("#70E6FF")
		local yel = Color3.fromHex("#FFF05C")
		local mint = Color3.fromHex("#80FFCC")
		add("CandyCore", Vector3.new(0.42, 0.42, 0.28), C_WHITE, Enum.Material.Neon, 0)
		local armCols = { pink, sky, C_WHITE }
		for arm = 1, 3 do
			for step = 1, 3 do
				local sz = 0.28 + (step - 1) * 0.06
				add("Spiral" .. arm .. "_" .. step, Vector3.new(sz * 1.35, sz * 0.9, 0.22), armCols[arm])
			end
		end
		add("BowKnot", Vector3.new(0.28, 0.28, 0.24), C_GOLD)
		add("BowL", Vector3.new(0.46, 0.28, 0.16), pink)
		add("BowR", Vector3.new(0.46, 0.28, 0.16), sky)
		local heartCols = { pink, sky, yel, mint }
		for k = 1, 4 do
			add("Heart" .. k, Vector3.new(0.28, 0.28, 0.16), heartCols[k])
		end
	elseif zoneId == "sky" then
		-- 11 NUVENS: Auréola Angelical SUAVE (Beam circular!) + Par de Mini-Asas Serafim Batendo!
		local sky = Color3.fromHex("#73D6FF")
		table.insert(
			hp,
			addPart(makeSmoothBeamRing(folder, "SeraphHalo", 1.75 * hs, 0.15 * hs, C_GOLD, 0.04))
		)
		for side = 1, 2 do
			for f = 1, 3 do
				local len = 0.90 - (f - 1) * 0.16
				add(
					"SeraphWing" .. side .. "_" .. f,
					Vector3.new(len, 0.19, 0.12),
					if f == 2 then sky else C_WHITE
				)
			end
		end
	elseif zoneId == "abyss" then
		-- 12 ABISMO: Vórtice Abissal + Olho do Kraken Vertical
		local cyan = Color3.fromHex("#00F2FF")
		local ind = Color3.fromHex("#5C38F2")
		add("KrakenIris", Vector3.new(0.84, 0.54, 0.20), cyan, Enum.Material.Neon, 0)
		add("KrakenSlit", Vector3.new(0.20, 0.50, 0.26), C_ECLIPSE_DARK, Enum.Material.SmoothPlastic, 0)
		add("KrakenGlint", Vector3.new(0.14, 0.14, 0.28), C_WHITE, Enum.Material.Neon, 0)
		for arm = 1, 3 do
			for step = 1, 4 do
				local sz = 0.34 - (step - 1) * 0.05
				add(
					"Vortex" .. arm .. "_" .. step,
					Vector3.new(sz * 1.35, sz * 0.8, sz * 0.7),
					if step % 2 == 1 then cyan else ind
				)
			end
		end
	elseif zoneId == "crystal" then
		-- 13 CRISTAL: Diamante Octaédrico 3D Girando + 6 Cristais Prismáticos em Órbita
		local dia = Color3.fromHex("#E0FDFF")
		local aqua = Color3.fromHex("#5CF2FF")
		local ame = Color3.fromHex("#C270FF")
		local pink = Color3.fromHex("#FF8FF0")
		add("DiaMidA", Vector3.new(0.95, 0.44, 0.95), aqua)
		add("DiaMidB", Vector3.new(0.76, 0.56, 0.76), dia)
		add("DiaTopA", Vector3.new(0.62, 0.40, 0.62), dia)
		add("DiaTopB", Vector3.new(0.32, 0.36, 0.32), C_WHITE, Enum.Material.Neon, 0)
		add("DiaBotA", Vector3.new(0.62, 0.40, 0.62), ame)
		add("DiaBotB", Vector3.new(0.32, 0.36, 0.32), pink)
		local prismCols = { aqua, ame, dia }
		for i = 1, 6 do
			add("Prism" .. i, Vector3.new(0.22, 0.60, 0.22), prismCols[(i - 1) % 3 + 1])
		end
	elseif zoneId == "cosmic" then
		-- 14 GALÁXIA: Planeta Saturno com Anel SUAVE (Beam circular!) + Estrelas + 3 Luas
		local vio = Color3.fromHex("#7A47FA")
		local cyan = Color3.fromHex("#4DEBFF")
		local mag = Color3.fromHex("#FF5CD9")
		add("PlanetA", Vector3.new(0.80, 0.80, 0.80), vio)
		add("PlanetB", Vector3.new(0.64, 0.64, 0.88), C_GOLD)
		table.insert(
			hp,
			addPart(makeSmoothBeamRing(folder, "SaturnRing", 1.65 * hs, 0.14 * hs, C_GOLD, 0.05))
		)
		for i = 1, 6 do
			add("GalStar" .. i, Vector3.new(0.15, 0.15, 0.15), if i % 2 == 1 then C_WHITE else mag)
		end
		add("Moon1", Vector3.new(0.24, 0.24, 0.24), cyan)
		add("Moon2", Vector3.new(0.24, 0.24, 0.24), C_GOLD)
		add("Moon3", Vector3.new(0.22, 0.22, 0.22), C_WHITE)
	else
		-- ★ EVENTO (Imperador Lunar): Eclipse Imperial com Coroa Circular SUAVE (Beam!) + Lua Crescente + Raios!
		local cyan = Color3.fromHex("#38F5FF")
		add(
			"EclipseCore",
			Vector3.new(0.18, 1.85, 1.85),
			C_ECLIPSE_DARK,
			Enum.Material.SmoothPlastic,
			0,
			Enum.PartType.Cylinder
		)
		table.insert(
			hp,
			addPart(makeSmoothBeamRing(folder, "EclipseCorona", 1.04 * hs, 0.15 * hs, C_GOLD, 0.02))
		)
		for i = 1, 3 do
			add("Crescent" .. i, Vector3.new(0.18, 0.30, 0.14), C_GOLD, Enum.Material.Neon, 0)
		end
		for i = 1, 8 do
			local even = i % 2 == 0
			add(
				"Ray" .. i,
				Vector3.new(if even then 0.56 else 0.40, 0.11, 0.11),
				if even then C_GOLD else cyan
			)
		end
	end

	return hp
end

-- =============================================================================
-- ANIMAÇÃO DAS 15 AURÉOLAS MÍTICAS (PREENCHE O BUFFER DO BULKMOVETO)
-- =============================================================================
local function stepMythicHalo(
	a: AuraInstance,
	baseCF: CFrame,
	topY: number,
	t: number,
	parts: { BasePart },
	cframes: { CFrame },
	count: number
): number
	local hp = a.haloParts
	if #hp == 0 then
		return count
	end

	local hs = 0.54 * a.scale
	local zoneId = a.zoneId
	local ey = topY + 1.05 * a.scale + math.sin(t * 2.1) * 0.09 * a.scale
	local ez = 0.22 * a.scale
	local center = baseCF * CFrame.new(0, ey, ez)

	local function push(idx: number, cf: CFrame)
		count += 1
		parts[count] = hp[idx]
		cframes[count] = cf
	end

	if zoneId == "sakura" then
		for i = 1, 4 do
			local ang = ((i - 1) / 4) * math.pi * 2 + math.pi * 0.25
			push(
				i,
				center
					* CFrame.new(math.cos(ang) * 1.05 * hs, math.sin(ang) * 1.05 * hs, 0)
					* CFrame.Angles(0, 0, ang)
			)
		end
		push(5, center * CFrame.new(0, 0, 0.06 * hs) * CFrame.Angles(0, 0, math.pi * 0.25))
		push(6, center * CFrame.new(0, 0, -0.06 * hs) * CFrame.Angles(0, t * 1.1, math.pi * 0.25))
		push(7, center * CFrame.new(0, 0, -0.12 * hs) * CFrame.Angles(0, -t * 1.1, math.pi * 0.25))
		local baseAngles = { math.pi * 0.80, math.pi * 0.50, math.pi * 0.20 }
		local dirs = { -1, 0, 1 }
		local idx = 8
		for p = 1, 3 do
			local dir = dirs[p]
			local sway = math.sin(t * 2.8 + dir * 1.1) * 0.09
			for step = 0, 2 do
				local u = step / 2
				local ang = baseAngles[p] + sway + dir * (u * 0.24 - 0.12)
				local r = (1.35 + u * 1.30) * hs
				push(
					idx,
					center
						* CFrame.new(math.cos(ang) * r, math.sin(ang) * r - 0.12 * hs, u * 0.10 * hs)
						* CFrame.Angles(0, 0, ang)
				)
				idx += 1
			end
		end
		for k = 1, 4 do
			local ang = ((k - 1) / 4) * math.pi * 2 + t * 0.78
			push(
				idx,
				center
					* CFrame.new(math.cos(ang) * 2.35 * hs, math.sin(ang) * 1.95 * hs, -0.06 * hs)
					* CFrame.Angles(0, t * 1.8, math.pi * 0.25)
			)
			idx += 1
		end
	elseif zoneId == "bamboo" then
		local spin = t * 0.30
		for i = 1, 8 do
			local ang = ((i - 1) / 8) * math.pi * 2 + spin
			push(
				i,
				center
					* CFrame.new(math.cos(ang) * 1.72 * hs, math.sin(ang) * 1.72 * hs, 0)
					* CFrame.Angles(0, 0, ang)
			)
		end
		for i = 1, 8 do
			local ang = ((i - 1) / 8) * math.pi * 2 + spin
			local r = 2.55 * hs
			push(
				8 + i,
				center * CFrame.new(math.cos(ang) * r, math.sin(ang) * r, 0) * CFrame.Angles(0, 0, ang + 0.38)
			)
		end
		push(17, center * CFrame.Angles(0, t * 1.1, math.pi * 0.25 - spin))
		push(18, center * CFrame.Angles(0, -t * 1.1, math.pi * 0.25))
	elseif zoneId == "volcano" then
		push(1, center * CFrame.Angles(0, 0, t * 0.6))
		push(2, center * CFrame.Angles(0, 0, -t * 0.6 + math.pi * 0.25))
		push(3, center * CFrame.Angles(0, 0, t))
		for i = 1, 12 do
			local ang = ((i - 1) / 12) * math.pi * 2 + t * 0.45
			local flick = math.sin(t * 7.0 + i * 1.9) * 0.22 * hs
			local r = (if i % 2 == 1 then 1.85 else 1.55) * hs + flick
			push(
				3 + i,
				center * CFrame.new(math.cos(ang) * r, math.sin(ang) * r, 0) * CFrame.Angles(0, 0, ang)
			)
		end
	elseif zoneId == "neon" then
		local s1, s2 = t * 0.52, -t * 0.74
		for i = 1, 6 do
			local a1 = ((i - 1) / 6) * math.pi * 2 + s1
			push(
				i,
				center
					* CFrame.new(math.cos(a1) * 2.05 * hs, math.sin(a1) * 2.05 * hs, 0)
					* CFrame.Angles(0, 0, a1)
			)
			local a2 = ((i - 1) / 6) * math.pi * 2 + s2
			push(
				6 + i,
				center
					* CFrame.new(math.cos(a2) * 1.35 * hs, math.sin(a2) * 1.35 * hs, 0.12 * hs)
					* CFrame.Angles(0, 0, a2)
			)
		end
		for i = 1, 3 do
			local av = ((i - 1) / 3) * math.pi * 2 + s1 + math.pi / 6
			push(
				12 + i,
				center
					* CFrame.new(math.cos(av) * 2.35 * hs, math.sin(av) * 2.35 * hs, 0)
					* CFrame.Angles(t * 2, t * 1.5, 0)
			)
		end
		local gShift = math.sin(t * 14.0) * 0.25 * hs
		push(16, center * CFrame.new(gShift, 0.42 * hs, -0.10 * hs))
		push(17, center * CFrame.new(-gShift * 1.3, -0.36 * hs, -0.10 * hs))
		push(18, center * CFrame.Angles(t, t * 1.7, 0))
	elseif zoneId == "coral" then
		local bob = math.sin(t * 2.5) * 0.18 * hs
		push(1, center * CFrame.new(0, bob, 0) * CFrame.Angles(t * 0.5, t * 0.8, 0))
		push(2, center * CFrame.new(0, bob, 0) * CFrame.Angles(0, t * 0.8, math.pi * 0.25))
		for i = 1, 5 do
			local ang = -math.pi * 0.5 + (i - 3) * 0.45
			push(
				2 + i,
				center
					* CFrame.new(math.cos(ang) * 1.75 * hs, math.sin(ang) * 1.55 * hs, 0)
					* CFrame.Angles(0, 0, ang + math.pi * 0.5)
			)
		end
		local ty = 1.65 * hs + bob * 0.6
		push(8, center * CFrame.new(0, ty, 0))
		push(9, center * CFrame.new(0, ty + 0.65 * hs, 0))
		push(10, center * CFrame.new(-0.80 * hs, ty + 0.48 * hs, 0) * CFrame.Angles(0, 0, 0.12))
		push(11, center * CFrame.new(0.80 * hs, ty + 0.48 * hs, 0) * CFrame.Angles(0, 0, -0.12))
		push(12, center * CFrame.new(0, ty + 1.32 * hs, 0) * CFrame.Angles(0, t * 2, math.pi * 0.25))
	elseif zoneId == "ice" then
		local spin = t * 0.30
		push(1, center * CFrame.Angles(0, 0, spin))
		for i = 1, 6 do
			local ang = ((i - 1) / 6) * math.pi * 2 + spin
			push(
				1 + i,
				center
					* CFrame.new(math.cos(ang) * 1.08 * hs, math.sin(ang) * 1.08 * hs, 0)
					* CFrame.Angles(0, 0, ang)
			)
			push(
				7 + i,
				center
					* CFrame.new(math.cos(ang) * 2.15 * hs, math.sin(ang) * 2.15 * hs, 0)
					* CFrame.Angles(0, 0, ang + math.pi * 0.25)
			)
		end
		for k = 1, 5 do
			local off = (k - 3) * 0.72 * hs
			local wave = math.sin(t * 2.4 + k * 0.85) * 0.40 * hs
			push(13 + k, center * CFrame.new(off, 0.28 * hs + wave, 0.48 * hs))
		end
	elseif zoneId == "desert" then
		local pSpin = t * 0.55
		local bob = math.sin(t * 2.2) * 0.15 * hs
		local yMid = 0.30 * hs + bob
		for i = 1, 4 do
			local ang = ((i - 1) / 4) * math.pi * 2 + pSpin
			local bx, bz = math.cos(ang) * 0.65 * hs, math.sin(ang) * 0.65 * hs
			push(
				i,
				center
					* CFrame.new(bx, yMid, bz)
					* CFrame.Angles(math.sin(ang) * 0.45, 0, -math.cos(ang) * 0.45)
			)
		end
		push(5, center * CFrame.new(0, 1.38 * hs + bob, 0) * CFrame.Angles(0, pSpin, math.pi * 0.25))
		push(6, center * CFrame.new(0, 0.12 * hs + bob, 0))
		push(7, center * CFrame.new(0, 0.12 * hs + bob, 0) * CFrame.Angles(0, 0, math.pi * 0.25))
		local flap = math.sin(t * 2.6) * 0.16 * hs
		local idx = 8
		for side = 1, 2 do
			local dir = if side == 1 then -1 else 1
			for tier = 1, 3 do
				local xOff = dir * (2.15 - (tier - 1) * 0.22) * hs
				local yOff = (0.42 - (tier - 1) * 0.34) * hs + flap * (1.2 - tier * 0.25)
				push(
					idx,
					center * CFrame.new(xOff, yOff, 0) * CFrame.Angles(0, 0, dir * (0.10 - tier * 0.03))
				)
				idx += 1
			end
		end
	elseif zoneId == "swamp" then
		for i = 1, 7 do
			local phase = ((i - 1) / 7) * math.pi * 2
			local orbA = t * 0.92 + phase
			local rx = (2.45 + math.sin(t * 1.4 + i) * 0.35) * hs
			local rz = (1.65 + math.cos(t * 1.2 + i) * 0.30) * hs
			local wx = math.cos(orbA) * rx
			local wz = math.sin(orbA) * rz
			local wy = -0.25 * hs + math.sin(t * 3.2 + i * 1.7) * 0.65 * hs + (i % 2) * 0.35 * hs
			local bIdx = (i - 1) * 2 + 1
			push(bIdx, center * CFrame.new(wx, wy, wz) * CFrame.Angles(0, t * 1.6 + i, 0))
			push(bIdx + 1, center * CFrame.new(wx, wy + 0.38 * hs, wz) * CFrame.Angles(0, -t * 2.4 + i, 0.15))
		end
	elseif zoneId == "mushroom" then
		local rock = math.sin(t * 1.8) * 0.15
		for i = 1, 7 do
			local ang = math.pi * 0.85 + (i - 4) * 0.34 + rock
			push(
				i,
				center
					* CFrame.new(math.cos(ang) * 1.65 * hs, math.sin(ang) * 1.65 * hs, 0)
					* CFrame.Angles(0, 0, ang)
			)
		end
		for k = 1, 6 do
			local ang = ((k - 1) / 6) * math.pi * 2 + t * 0.95
			local ex = math.cos(ang) * 2.15 * hs
			local ey = math.sin(ang) * 1.35 * hs + math.sin(t * 3 + k) * 0.22 * hs
			local ezOff = math.sin(ang) * 1.05 * hs
			push(7 + k, center * CFrame.new(ex, ey, ezOff) * CFrame.Angles(0, ang, 0))
		end
	elseif zoneId == "candy" then
		local spin = t * 1.15
		push(1, center * CFrame.Angles(0, 0, spin))
		local idx = 2
		for arm = 1, 3 do
			for step = 0, 2 do
				local u = step / 2
				local ang = ((arm - 1) / 3) * math.pi * 2 + u * 2.3 + spin
				local r = (0.55 + u * 1.25) * hs
				push(
					idx,
					center
						* CFrame.new(math.cos(ang) * r, math.sin(ang) * r, 0)
						* CFrame.Angles(0, 0, ang + 0.5)
				)
				idx += 1
			end
		end
		push(11, center * CFrame.new(0, 2.10 * hs, -0.06 * hs) * CFrame.Angles(0, 0, math.pi * 0.25))
		push(12, center * CFrame.new(-0.54 * hs, 2.22 * hs, -0.06 * hs) * CFrame.Angles(0, 0, -0.28))
		push(13, center * CFrame.new(0.54 * hs, 2.22 * hs, -0.06 * hs) * CFrame.Angles(0, 0, 0.28))
		for k = 1, 4 do
			local ang = ((k - 1) / 4) * math.pi * 2 - t * 0.65
			local hx = math.cos(ang) * 2.75 * hs
			local hy = math.sin(ang) * 2.25 * hs + math.sin(t * 3 + k) * 0.16 * hs
			local hzOff = math.sin(ang) * 0.65 * hs
			push(13 + k, center * CFrame.new(hx, hy, hzOff) * CFrame.Angles(0, t, math.pi * 0.25))
		end
	elseif zoneId == "sky" then
		local bob = math.sin(t * 2.6) * 0.18 * hs
		push(1, center * CFrame.new(0, bob, 0) * CFrame.Angles(0.22, t * 0.35, 0))
		local flap = math.sin(t * 3.8) * 0.28
		local idx = 2
		for side = 1, 2 do
			local dir = if side == 1 then -1 else 1
			for f = 1, 3 do
				local yOff = (0.60 - (f - 1) * 0.45) * hs + flap * (1.0 - f * 0.22) * hs
				local xOff = dir * (2.55 - (f - 1) * 0.18) * hs
				local zAng = dir * (0.35 - (f - 1) * 0.20 + flap * (1.0 - f * 0.15))
				push(
					idx,
					center * CFrame.new(xOff, bob + yOff, 0.12 * hs) * CFrame.Angles(0, -dir * 0.25, zAng)
				)
				idx += 1
			end
		end
	elseif zoneId == "abyss" then
		push(1, center)
		push(2, center * CFrame.new(0, 0, -0.09 * hs))
		push(3, center * CFrame.new(0.26 * hs, 0.15 * hs, -0.12 * hs))
		local idx = 4
		for arm = 1, 3 do
			for step = 0, 3 do
				local u = step / 3
				local ang = ((arm - 1) / 3) * math.pi * 2 + u * 2.1 - t * 1.45
				local r = (1.05 + u * 1.65) * hs
				push(
					idx,
					center
						* CFrame.new(math.cos(ang) * r, math.sin(ang) * r, 0.15 * hs)
						* CFrame.Angles(0, 0, ang + 0.6)
				)
				idx += 1
			end
		end
	elseif zoneId == "crystal" then
		local bob = math.sin(t * 2.4) * 0.18 * hs
		local spin = t * 0.75
		local dc = center * CFrame.new(0, bob, 0)
		push(1, dc * CFrame.Angles(0, spin, 0))
		push(2, dc * CFrame.Angles(0, spin + math.pi * 0.25, 0))
		push(3, dc * CFrame.new(0, 0.60 * hs, 0) * CFrame.Angles(0, spin, 0))
		push(4, dc * CFrame.new(0, 1.08 * hs, 0) * CFrame.Angles(0, spin + math.pi * 0.25, 0))
		push(5, dc * CFrame.new(0, -0.60 * hs, 0) * CFrame.Angles(0, spin, 0))
		push(6, dc * CFrame.new(0, -1.08 * hs, 0) * CFrame.Angles(0, spin + math.pi * 0.25, 0))
		for i = 1, 6 do
			local ang = ((i - 1) / 6) * math.pi * 2 + t * 0.65
			local px = math.cos(ang) * 2.45 * hs
			local pz = math.sin(ang) * 1.55 * hs
			local py = math.sin(ang * 2 + t * 2.0) * 0.52 * hs
			push(6 + i, dc * CFrame.new(px, py, pz) * CFrame.Angles(0.18, -ang, math.cos(ang) * 0.22))
		end
	elseif zoneId == "cosmic" then
		push(1, center * CFrame.Angles(0.25, t * 0.8, 0.15))
		push(2, center * CFrame.Angles(0.25, t * 0.8 + math.pi * 0.25, 0.15))
		push(3, center * CFrame.Angles(0.48, t * 0.5, -0.28))
		for i = 1, 6 do
			local arm = if i <= 3 then 0 else 1
			local u = ((i - 1) % 3) / 2
			local ang = arm * math.pi + u * 2.4 + t * 0.55
			local r = (2.05 + u * 0.95) * hs
			push(
				3 + i,
				center
					* CFrame.new(math.cos(ang) * r, math.sin(ang) * r * 0.72, 0.28 * hs)
					* CFrame.Angles(t, t, ang)
			)
		end
		for m = 1, 3 do
			local ang = t * (1.2 + m * 0.35) + m * 2.1
			push(
				9 + m,
				center
					* CFrame.new(
						math.cos(ang) * 2.55 * hs,
						math.sin(ang) * 1.25 * hs,
						math.sin(ang) * 1.05 * hs
					)
					* CFrame.Angles(t, t, 0)
			)
		end
	else
		-- ★ EVENTO (Imperador Lunar): Eclipse Imperial com coroa Beam vertical suave!
		push(1, center * CFrame.Angles(0, 0, math.pi * 0.5) * CFrame.Angles(0, math.pi * 0.5, 0))
		push(2, center * CFrame.Angles(math.pi * 0.5, 0, 0))
		for i = 1, 3 do
			local ang = math.pi * 0.85 + (i - 2) * 0.45
			push(
				2 + i,
				center
					* CFrame.new(math.cos(ang) * 0.48 * hs, math.sin(ang) * 0.48 * hs, -0.10 * hs)
					* CFrame.Angles(0, 0, ang)
			)
		end
		for i = 1, 8 do
			local ang = ((i - 1) / 8) * math.pi * 2 + t * 0.35
			local rayR = (if i % 2 == 0 then 1.50 else 1.34) * hs
			push(
				5 + i,
				center * CFrame.new(math.cos(ang) * rayR, math.sin(ang) * rayR, 0) * CFrame.Angles(0, 0, ang)
			)
		end
	end

	return count
end

local function stepAllAuras(dt: number)
	elapsed += dt
	accumulator += dt
	if accumulator < UPDATE_INTERVAL then
		return
	end
	accumulator = 0

	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	local count = 0

	for idx = #activeAuras, 1, -1 do
		local a = activeAuras[idx]
		if a.destroyed or not a.model.Parent then
			removeAura(a)
			continue
		end

		local pivot = a.model:GetPivot()
		local pos = pivot.Position
		local look = pivot.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		local baseCF = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
		local t = elapsed + a.phase
		local s = a.scale
		local midY = 0.05 * a.halfHeight
		local topY = a.halfHeight

		-- Mantém o círculo mágico rente ao piso real (sem subir quando o pet flutua/pula)
		local curFootY = pos.Y - a.halfHeight + 0.06
		if math.abs(curFootY - a.floorY) > 2.2 or curFootY < a.floorY then
			a.floorY = curFootY
		end

		-- 1) Auréola Mítica EXCLUSIVA da área
		count = stepMythicHalo(a, baseCF, topY, t, parts, cframes, count)

		-- 2) Anel Orbital A (Beam circular contínuo!)
		local ringACF = baseCF * CFrame.new(0, midY, 0) * CFrame.Angles(0.36, t * 0.34, 0.26)
		if a.ringAPart then
			count += 1
			parts[count] = a.ringAPart
			cframes[count] = ringACF
		end

		-- 3) Anel Orbital B (Beam circular contínuo!)
		local ringBCF = baseCF * CFrame.new(0, midY - 0.16 * s, 0) * CFrame.Angles(-0.32, -t * 0.28, -0.28)
		if a.ringBPart then
			count += 1
			parts[count] = a.ringBPart
			cframes[count] = ringBCF
		end

		-- 4) Orbes Neon viajando EXATAMENTE sobre os anéis Beam!
		local orbCount = #a.orbs
		for i = 1, orbCount do
			local onRingA = i <= 2
			local speed = if onRingA then 1.35 else -1.10
			local ang = t * speed + (i - 1) * math.pi
			local rOrb = if onRingA then a.ringARadius else a.ringBRadius
			local tiltCF = if onRingA then ringACF else ringBCF
			count += 1
			parts[count] = a.orbs[i]
			cframes[count] = tiltCF
				* CFrame.new(math.cos(ang) * rOrb, 0, math.sin(ang) * rOrb)
				* CFrame.Angles(t * 2, t * 1.5, 0)
		end

		-- 5) Círculo Mágico no Chão (1 única Part com SurfaceGui circular perfeito!)
		if a.floorDisc then
			count += 1
			parts[count] = a.floorDisc
			cframes[count] = CFrame.new(pos.X, a.floorY, pos.Z) * CFrame.Angles(0, t * 0.25, 0)
		end

		-- 6) Partículas Voxel Temáticas
		local moteCount = #a.motes
		local footLocalY = a.floorY - pos.Y
		for i = 1, moteCount do
			local life = (t * 0.36 + (i - 1) / math.max(1, moteCount)) % 1.0
			local ang = i * 2.39996 + t * 0.55
			local rad = (a.radius * 0.65 + ((i % 4) * 0.26)) * s
			local heightSpan = (a.halfHeight * 2.0 + 0.6) * s
			local localY = if a.theme.FallDown and a.tier ~= "celestial"
				then footLocalY + heightSpan * (1.0 - life)
				else footLocalY + 0.25 + heightSpan * life
			count += 1
			parts[count] = a.motes[i]
			cframes[count] = baseCF
				* CFrame.new(math.cos(ang) * rad, localY, math.sin(ang) * rad)
				* CFrame.Angles(t * 2.0 + i, t * 1.4, i)
		end
	end

	if count > 0 then
		workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function ensureLoop()
	if not heartbeatConn then
		heartbeatConn = RunService.Heartbeat:Connect(stepAllAuras)
	end
end

local PetAuraVFX = {}

function PetAuraVFX.Create(params: AuraParams): AuraHandle
	local model = params.Model
	local tier = resolveTier(params)
	if tier == "none" or not model then
		return { Destroy = function() end }
	end

	local needed = if tier == "celestial"
		then 32
		elseif tier == "guardian" then 8
		elseif tier == "themed" then 8
		else 4
	if globalPartCount + needed > MAX_GLOBAL_PARTS then
		if globalPartCount + 4 > MAX_GLOBAL_PARTS then
			return { Destroy = function() end }
		end
		tier = "subtle"
	end

	local zoneId = resolveZone(params.CharacterId, params.ZoneId)
	local theme = ZONE_THEMES[zoneId] or ZONE_THEMES.sakura
	local s = params.Scale or 1.0
	local halfH, rad = measureModel(model)
	local initPivot = model:GetPivot()

	local ringARad = (rad + 0.52) * s
	local ringBRad = (rad + 0.34) * s
	local floorDiam = (rad + 0.72) * 2 * s

	local folder = Instance.new("Folder")
	folder.Name = "Aura_" .. (params.CharacterId or model.Name)
	folder.Parent = getRootFolder()

	local inst: AuraInstance = {
		model = model,
		zoneId = zoneId,
		tier = tier,
		theme = theme,
		scale = s,
		halfHeight = halfH,
		radius = rad,
		floorY = initPivot.Position.Y - halfH + 0.06,
		ringARadius = ringARad,
		ringBRadius = ringBRad,
		phase = (math.random() * 6.28),
		folder = folder,
		destroyed = false,
		ancestryConn = nil,
		haloParts = {},
		ringAPart = nil,
		ringBPart = nil,
		orbs = {},
		floorDisc = nil,
		motes = {},
		partCount = 0,
	}

	local function trackPart(p: Part): Part
		inst.partCount += 1
		globalPartCount += 1
		return p
	end

	if tier == "celestial" then
		-- 1) Auréola Mítica 3D ÚNICA da área (proporção elegante ~2 studs)
		inst.haloParts = createMythicHaloParts(zoneId, folder, s, trackPart)

		-- 2) Dois Anéis Orbitais Contínuos SUAVES (Beam circular!) + 4 Orbes Neon
		inst.ringAPart =
			trackPart(makeSmoothBeamRing(folder, "OrbitRingA", ringARad, 0.085 * s, theme.Gold, 0.06))
		inst.ringBPart =
			trackPart(makeSmoothBeamRing(folder, "OrbitRingB", ringBRad, 0.075 * s, theme.Secondary, 0.12))
		for i = 1, 4 do
			local orbCol = if i % 2 == 1 then theme.Primary else theme.Secondary
			table.insert(
				inst.orbs,
				trackPart(
					makePart(
						folder,
						"Orb" .. i,
						Vector3.new(0.28 * s, 0.28 * s, 0.28 * s),
						orbCol,
						Enum.Material.Neon,
						0
					)
				)
			)
		end

		-- 3) Círculo Mágico Duplo Perfeito no Chão (1 única Part SurfaceGui!)
		inst.floorDisc = trackPart(makeFloorMagicCircle(folder, floorDiam, theme.Primary, theme.Gold, true))

		-- 4) 6 Cubinhos de Poeira Estelar Voxel
		for i = 1, 6 do
			local mCol = if i % 2 == 0 then theme.Secondary else theme.Primary
			table.insert(
				inst.motes,
				trackPart(
					makePart(
						folder,
						"Mote" .. i,
						Vector3.new(0.14 * s, 0.14 * s, 0.14 * s),
						mCol,
						Enum.Material.Neon,
						0.10
					)
				)
			)
		end
	elseif tier == "guardian" then
		-- Lendário: 1 anel orbital contínuo suave (Beam!) + 2 orbes + círculo mágico no chão (SurfaceGui!) + 4 faíscas
		inst.ringAPart =
			trackPart(makeSmoothBeamRing(folder, "OrbitRingA", ringARad, 0.08 * s, theme.Gold, 0.08))
		for i = 1, 2 do
			table.insert(
				inst.orbs,
				trackPart(
					makePart(
						folder,
						"Orb" .. i,
						Vector3.new(0.24 * s, 0.24 * s, 0.24 * s),
						theme.Primary,
						Enum.Material.Neon,
						0
					)
				)
			)
		end
		inst.floorDisc = trackPart(makeFloorMagicCircle(folder, floorDiam, theme.Gold, theme.Primary, false))
		for i = 1, 4 do
			local mCol = if i % 2 == 0 then theme.Secondary else theme.Primary
			table.insert(
				inst.motes,
				trackPart(
					makePart(
						folder,
						"Mote" .. i,
						Vector3.new(0.13 * s, 0.13 * s, 0.13 * s),
						mCol,
						Enum.Material.Neon,
						0.12
					)
				)
			)
		end
	else
		local moteTotal = if tier == "themed" then 8 else 4
		local sz = if theme.FallDown
			then Vector3.new(0.20 * s, 0.07 * s, 0.16 * s)
			else Vector3.new(0.14 * s, 0.14 * s, 0.14 * s)
		for i = 1, moteTotal do
			local mCol = if i % 2 == 0 then theme.Secondary else theme.Primary
			table.insert(
				inst.motes,
				trackPart(makePart(folder, "Mote" .. i, sz, mCol, Enum.Material.Neon, 0.14))
			)
		end
	end

	inst.ancestryConn = model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			removeAura(inst)
		end
	end)

	table.insert(activeAuras, inst)
	ensureLoop()

	return {
		Destroy = function()
			removeAura(inst)
		end,
	}
end

return PetAuraVFX
