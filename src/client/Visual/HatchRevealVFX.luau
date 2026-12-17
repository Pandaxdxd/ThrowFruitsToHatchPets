--!strict
-- Animação 3D e efeitos especiais da chocagem do ovo e do palco luminoso de revelação do pet.
-- Substitui o antigo raysBillboard (mancha cinza), a subida/quiques simples e o shellBurst:
--   1) PlayEggHatch: ovo emerge girando da água, quica na escada de raridades com squash-and-stretch,
--      ondas na água e rachaduras neon, entra em suspense com feixes vazando das fissuras e explode em
--      16 cascas voxel 3D + anéis luminosos + estrela sakuga.
--   2) StartPetReveal: palco luminoso centralizado no pet e posicionado ATRÁS dele (sem tampar nem lavar
--      as cores do pet), com anéis suaves na água, pilar de luz vertical, raios aditivos de centro limpo,
--      fitas orbitais por raridade, estrelinhas subindo e pulo comemorativo elástico do pet.
--
-- Contrato (AGENTS.md seção 5): não roda nada sozinho; o backend chama Create(params), PlayEggHatch,
-- StartPetReveal e Destroy. Orçamento mobile: 36 Parts no total, elementos acompanhados pela câmera/ovo/pet
-- atualizados a cada quadro (RenderStepped) em 1 Workspace:BulkMoveTo/quadro e partículas/cascas a 30 Hz.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared.Rarities)

local HatchRevealVFX = {}

local UPDATE_INTERVAL = 1 / 30
local PARK_CF = CFrame.new(0, -10000, 0)
local CIRCLE_BEZIER_K = (4 / 3) * math.tan(math.pi / 8)
local COLOR_WHITE = Color3.fromHex("#FFFFFF")

local MAX_RAYS = 18
local MAX_CRACK_RAYS = 10
local SHARD_COUNT = 16

export type OddsStep = {
	rarityId: string,
	odds: number,
}

export type HatchCallbacks = {
	OnStepStart: ((stepIndex: number, step: OddsStep, rarity: Rarities.Rarity) -> ())?,
	OnStepImpact: ((stepIndex: number, step: OddsStep, rarity: Rarities.Rarity) -> ())?,
	OnSuspenseStart: (() -> ())?,
	OnCrack: (() -> ())?,
	IsCancelled: (() -> boolean)?,
}

export type Handle = {
	PlayEggHatch: (
		self: Handle,
		egg: Model,
		steps: { OddsStep },
		targetRarityId: string,
		shellColors: { Color3 },
		fast: boolean,
		callbacks: HatchCallbacks?
	) -> (),
	StartPetReveal: (self: Handle, pet: Model, rarityId: string, fast: boolean) -> (),
	Destroy: (self: Handle) -> (),
}

type RarityStyle = {
	Order: number,
	Main: Color3,
	Edge: Color3,
	Spark: Color3,
	Rays: number,
	PillarAlpha: number,
	Orbits: number,
	Rings: number,
}

-- Paletas refinadas por raridade (Comum usa celeste/perolado limpo em vez de cinza lavado).
local STYLES: { [string]: RarityStyle } = {
	Common = {
		Order = 1,
		Main = Color3.fromHex("#8FE3FF"),
		Edge = Color3.fromHex("#B8D8FF"),
		Spark = Color3.fromHex("#FFFFFF"),
		Rays = 8,
		PillarAlpha = 0.62,
		Orbits = 0,
		Rings = 1,
	},
	Uncommon = {
		Order = 2,
		Main = Color3.fromHex("#5CE67A"),
		Edge = Color3.fromHex("#22B573"),
		Spark = Color3.fromHex("#D4FF9E"),
		Rays = 10,
		PillarAlpha = 0.56,
		Orbits = 0,
		Rings = 1,
	},
	Rare = {
		Order = 3,
		Main = Color3.fromHex("#45D9FF"),
		Edge = Color3.fromHex("#2F6FE0"),
		Spark = Color3.fromHex("#B5F4FF"),
		Rays = 12,
		PillarAlpha = 0.50,
		Orbits = 1,
		Rings = 2,
	},
	Epic = {
		Order = 4,
		Main = Color3.fromHex("#C06BFF"),
		Edge = Color3.fromHex("#6C2BD9"),
		Spark = Color3.fromHex("#FF9CF5"),
		Rays = 14,
		PillarAlpha = 0.44,
		Orbits = 2,
		Rings = 2,
	},
	Legendary = {
		Order = 5,
		Main = Color3.fromHex("#FFD43B"),
		Edge = Color3.fromHex("#FF7B00"),
		Spark = Color3.fromHex("#FFF3B0"),
		Rays = 16,
		PillarAlpha = 0.36,
		Orbits = 2,
		Rings = 3,
	},
	Mythic = {
		Order = 6,
		Main = Color3.fromHex("#FF4D8D"),
		Edge = Color3.fromHex("#9B2CFF"),
		Spark = Color3.fromHex("#FFE066"),
		Rays = 18,
		PillarAlpha = 0.30,
		Orbits = 3,
		Rings = 3,
	},
}

local STAR_DIRS = {
	{ dir = Vector3.new(1, 0, 0), scale = 1.0, width = 1.0 },
	{ dir = Vector3.new(-1, 0, 0), scale = 1.0, width = 1.0 },
	{ dir = Vector3.new(0, 1, 0), scale = 1.0, width = 1.0 },
	{ dir = Vector3.new(0, -1, 0), scale = 1.0, width = 1.0 },
	{ dir = Vector3.new(0.707, 0.707, 0), scale = 0.42, width = 0.55 },
	{ dir = Vector3.new(-0.707, 0.707, 0), scale = 0.42, width = 0.55 },
	{ dir = Vector3.new(0.707, -0.707, 0), scale = 0.42, width = 0.55 },
	{ dir = Vector3.new(-0.707, -0.707, 0), scale = 0.42, width = 0.55 },
}

local CRACK_SPECS = {
	{ offset = Vector3.new(-0.22, 0.08, 0.96), rot = Vector3.new(0, 0, -28), h = 0.28 },
	{ offset = Vector3.new(0.04, -0.06, 1.00), rot = Vector3.new(0, 0, 34), h = 0.28 },
	{ offset = Vector3.new(0.32, 0.16, 0.88), rot = Vector3.new(0, 0, 22), h = 0.24 },
	{ offset = Vector3.new(-0.46, -0.14, 0.86), rot = Vector3.new(0, 0, -40), h = 0.24 },
	{ offset = Vector3.new(0.95, 0.02, 0.22), rot = Vector3.new(25, 0, 0), h = 0.26 },
	{ offset = Vector3.new(-0.95, -0.02, 0.18), rot = Vector3.new(-28, 0, 0), h = 0.26 },
}

type HaloRing = {
	part: Part,
	attachments: { Attachment },
	outerBeams: { Beam },
	coreBeams: { Beam },
	enabled: boolean,
	lastColor: Color3,
	inUse: boolean,
}

type StarburstRig = {
	part: Part,
	tips: { Attachment },
	beams: { Beam },
	light: PointLight,
	enabled: boolean,
	lastColor: Color3,
}

type SunburstRig = {
	part: Part,
	innerAtts: { Attachment },
	outerAtts: { Attachment },
	beams: { Beam },
	enabled: boolean,
	lastColor: Color3,
}

type PillarRig = {
	part: Part,
	bottom: Attachment,
	top: Attachment,
	beam: Beam,
	enabled: boolean,
	lastColor: Color3,
}

type OrbitRig = {
	part: Part,
	a0: Attachment,
	a1: Attachment,
	beam: Beam,
	enabled: boolean,
	lastColor: Color3,
}

type ShardState = {
	part: Part,
	origin: Vector3,
	vel: Vector3,
	rotSpeed: Vector3,
	baseSize: Vector3,
	active: boolean,
}

type ActiveHalo = {
	ring: HaloRing,
	started: number,
	duration: number,
	origin: Vector3,
	mode: "billboard" | "ground",
	startRadius: number,
	endRadius: number,
	width: number,
	color: Color3,
	edgeColor: Color3,
}

local function styleFor(rarityId: string): RarityStyle
	return STYLES[rarityId] or STYLES.Common
end

local function makeAnchor(name: string, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = PARK_CF
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function safeLookAt(from: Vector3, to: Vector3): CFrame
	local diff = to - from
	if diff.Magnitude < 0.001 then
		return CFrame.new(from)
	end
	local up = if math.abs(diff.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	return CFrame.lookAt(from, to, up)
end

local function cameraPosition(camera: Camera?, fallback: Vector3): Vector3
	local cam = camera or Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else fallback + Vector3.new(0, 4, 12)
end

-- Anel circular suave (4 arcos de Bézier × 2 camadas: halo colorido + núcleo branco).
local function createHaloRing(name: string, parent: Instance): HaloRing
	local part = makeAnchor(name, parent)
	local attachments: { Attachment } = table.create(4)
	for i = 1, 4 do
		local theta = (i - 1) * (math.pi / 2)
		local c, s = math.cos(theta), math.sin(theta)
		local att = Instance.new("Attachment")
		att.Name = "RingAtt" .. i
		att.CFrame = CFrame.fromMatrix(Vector3.new(c, 0, s), Vector3.new(-s, 0, c), Vector3.yAxis)
		att.Parent = part
		attachments[i] = att
	end

	local outerBeams: { Beam } = table.create(4)
	local coreBeams: { Beam } = table.create(4)
	local defaultCol = STYLES.Common.Main
	local outerSeq = ColorSequence.new(defaultCol)
	local coreSeq = ColorSequence.new(COLOR_WHITE)

	for i = 1, 4 do
		local a0 = attachments[i]
		local a1 = attachments[(i % 4) + 1]

		local outer = Instance.new("Beam")
		outer.Name = "OuterArc" .. i
		outer.Attachment0 = a0
		outer.Attachment1 = a1
		outer.Segments = 14
		outer.FaceCamera = true
		outer.LightEmission = 1
		outer.LightInfluence = 0
		outer.Color = outerSeq
		outer.Width0 = 0.4
		outer.Width1 = 0.4
		outer.CurveSize0 = CIRCLE_BEZIER_K
		outer.CurveSize1 = CIRCLE_BEZIER_K
		outer.Enabled = false
		outer.Parent = part
		outerBeams[i] = outer

		local core = Instance.new("Beam")
		core.Name = "CoreArc" .. i
		core.Attachment0 = a0
		core.Attachment1 = a1
		core.Segments = 14
		core.FaceCamera = true
		core.LightEmission = 1
		core.LightInfluence = 0
		core.Color = coreSeq
		core.Width0 = 0.14
		core.Width1 = 0.14
		core.CurveSize0 = CIRCLE_BEZIER_K
		core.CurveSize1 = CIRCLE_BEZIER_K
		core.Enabled = false
		core.Parent = part
		coreBeams[i] = core
	end

	return {
		part = part,
		attachments = attachments,
		outerBeams = outerBeams,
		coreBeams = coreBeams,
		enabled = false,
		lastColor = defaultCol,
		inUse = false,
	}
end

local function setHaloEnabled(ring: HaloRing, enabled: boolean)
	if ring.enabled == enabled then
		return
	end
	ring.enabled = enabled
	for i = 1, 4 do
		ring.outerBeams[i].Enabled = enabled
		ring.coreBeams[i].Enabled = enabled
	end
end

local function updateHaloVisual(
	ring: HaloRing,
	radius: number,
	width: number,
	transparency: number,
	color: Color3,
	edgeColor: Color3
)
	local r = math.max(0.08, radius)
	local curve = r * CIRCLE_BEZIER_K
	for i = 1, 4 do
		local theta = (i - 1) * (math.pi / 2)
		local c, s = math.cos(theta), math.sin(theta)
		ring.attachments[i].Position = Vector3.new(c * r, 0, s * r)
	end

	local outerSeq: ColorSequence? = nil
	if ring.lastColor ~= color then
		ring.lastColor = color
		outerSeq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, edgeColor:Lerp(color, 0.45)),
			ColorSequenceKeypoint.new(0.5, color),
			ColorSequenceKeypoint.new(1, edgeColor:Lerp(color, 0.45)),
		})
	end

	local clamped = math.clamp(transparency, 0, 1)
	local outerTrans = NumberSequence.new(math.clamp(clamped + 0.18, 0, 1))
	local coreTrans = NumberSequence.new(clamped)
	local outerW = math.max(0.04, width)
	local coreW = math.max(0.02, width * 0.34)

	for i = 1, 4 do
		local outer = ring.outerBeams[i]
		outer.CurveSize0 = curve
		outer.CurveSize1 = curve
		outer.Width0 = outerW
		outer.Width1 = outerW
		outer.Transparency = outerTrans
		if outerSeq then
			outer.Color = outerSeq
		end

		local core = ring.coreBeams[i]
		core.CurveSize0 = curve
		core.CurveSize1 = curve
		core.Width0 = coreW
		core.Width1 = coreW
		core.Transparency = coreTrans
	end
end

-- Estrela sakuga de 4 pontas + diagonais para a explosão do chocar.
local function createStarburst(name: string, parent: Instance): StarburstRig
	local part = makeAnchor(name, parent)
	local center = Instance.new("Attachment")
	center.Name = "StarCenter"
	center.Parent = part

	local tips: { Attachment } = table.create(#STAR_DIRS)
	local beams: { Beam } = table.create(#STAR_DIRS)
	local seq = ColorSequence.new(COLOR_WHITE, STYLES.Common.Main)

	for i, spec in STAR_DIRS do
		local tip = Instance.new("Attachment")
		tip.Name = "StarTip" .. i
		tip.Position = spec.dir
		tip.Parent = part
		tips[i] = tip

		local beam = Instance.new("Beam")
		beam.Name = "StarSpike" .. i
		beam.Attachment0 = center
		beam.Attachment1 = tip
		beam.Segments = 1
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = seq
		beam.Width0 = 0.4
		beam.Width1 = 0
		beam.Enabled = false
		beam.Parent = part
		beams[i] = beam
	end

	local light = Instance.new("PointLight")
	light.Color = COLOR_WHITE
	light.Range = 22
	light.Brightness = 0
	light.Enabled = false
	light.Parent = part

	return {
		part = part,
		tips = tips,
		beams = beams,
		light = light,
		enabled = false,
		lastColor = STYLES.Common.Main,
	}
end

local function setStarEnabled(rig: StarburstRig, enabled: boolean)
	if rig.enabled == enabled then
		return
	end
	rig.enabled = enabled
	for _, b in rig.beams do
		b.Enabled = enabled
	end
	rig.light.Enabled = enabled
end

local function updateStarVisual(rig: StarburstRig, size: number, transparency: number, color: Color3)
	local radius = math.max(0.05, size)
	local clamped = math.clamp(transparency, 0, 1)
	local transSeq = NumberSequence.new({
		NumberSequenceKeypoint.new(0, clamped),
		NumberSequenceKeypoint.new(0.4, math.clamp(clamped + 0.14, 0, 1)),
		NumberSequenceKeypoint.new(1, 1),
	})

	local colorSeq: ColorSequence? = nil
	if rig.lastColor ~= color then
		rig.lastColor = color
		colorSeq = ColorSequence.new(COLOR_WHITE, color)
		rig.light.Color = color
	end

	for i, spec in STAR_DIRS do
		rig.tips[i].Position = spec.dir * (radius * spec.scale)
		local b = rig.beams[i]
		b.Width0 = math.max(0.02, radius * 0.16 * spec.width)
		b.Transparency = transSeq
		if colorSeq then
			b.Color = colorSeq
		end
	end
	rig.light.Brightness = (1 - clamped) * 2.8
end

-- Raios aditivos finos com CENTRO VAZADO (atrás do pet ou saindo das rachaduras do ovo).
local function createSunburst(name: string, parent: Instance, maxCount: number): SunburstRig
	local part = makeAnchor(name, parent)
	local innerAtts: { Attachment } = table.create(maxCount)
	local outerAtts: { Attachment } = table.create(maxCount)
	local beams: { Beam } = table.create(maxCount)
	local defaultCol = STYLES.Common.Main
	local seq = ColorSequence.new(COLOR_WHITE, defaultCol)

	for i = 1, maxCount do
		local aIn = Instance.new("Attachment")
		aIn.Name = "RayIn" .. i
		aIn.Parent = part
		innerAtts[i] = aIn

		local aOut = Instance.new("Attachment")
		aOut.Name = "RayOut" .. i
		aOut.Parent = part
		outerAtts[i] = aOut

		local beam = Instance.new("Beam")
		beam.Name = "RayBeam" .. i
		beam.Attachment0 = aIn
		beam.Attachment1 = aOut
		beam.Segments = 1
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = seq
		beam.Enabled = false
		beam.Parent = part
		beams[i] = beam
	end

	return {
		part = part,
		innerAtts = innerAtts,
		outerAtts = outerAtts,
		beams = beams,
		enabled = false,
		lastColor = defaultCol,
	}
end

local function updateSunburst(
	rig: SunburstRig,
	activeCount: number,
	innerR: number,
	outerR: number,
	wIn: number,
	wOut: number,
	baseTransparency: number,
	mainColor: Color3,
	sparkColor: Color3,
	edgeColor: Color3
)
	local count = math.clamp(activeCount, 0, #rig.beams)
	local colorChanged = rig.lastColor ~= mainColor
	if colorChanged then
		rig.lastColor = mainColor
	end
	local mainSeq = if colorChanged
		then ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLOR_WHITE),
			ColorSequenceKeypoint.new(0.35, mainColor),
			ColorSequenceKeypoint.new(1, edgeColor),
		})
		else nil
	local sparkSeq = if colorChanged
		then ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLOR_WHITE),
			ColorSequenceKeypoint.new(0.4, sparkColor),
			ColorSequenceKeypoint.new(1, mainColor),
		})
		else nil

	local transStrong = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.18, math.clamp(baseTransparency, 0, 1)),
		NumberSequenceKeypoint.new(0.65, math.clamp(baseTransparency + 0.22, 0, 1)),
		NumberSequenceKeypoint.new(1, 1),
	})
	local transSoft = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.18, math.clamp(baseTransparency + 0.16, 0, 1)),
		NumberSequenceKeypoint.new(0.65, math.clamp(baseTransparency + 0.34, 0, 1)),
		NumberSequenceKeypoint.new(1, 1),
	})

	for i = 1, #rig.beams do
		local beam = rig.beams[i]
		if i <= count then
			local ang = ((i - 1) / count) * math.pi * 2
			local dir = Vector3.new(math.cos(ang), math.sin(ang), 0)
			local lenScale = if i % 2 == 1 then 1.0 else 0.76
			rig.innerAtts[i].Position = dir * innerR
			rig.outerAtts[i].Position = dir * (outerR * lenScale)
			beam.Width0 = wIn
			beam.Width1 = wOut * lenScale
			beam.Transparency = if i % 2 == 1 then transStrong else transSoft
			if mainSeq and sparkSeq then
				beam.Color = if i % 3 == 0 then sparkSeq else mainSeq
			end
			beam.Enabled = true
		else
			beam.Enabled = false
		end
	end
	rig.enabled = count > 0
end

-- Pilar vertical suave atrás do pet (desaparece macio no topo).
local function createLightPillar(parent: Instance): PillarRig
	local part = makeAnchor("RevealLightPillar", parent)
	local bot = Instance.new("Attachment")
	bot.Name = "PillarBot"
	bot.Parent = part
	local top = Instance.new("Attachment")
	top.Name = "PillarTop"
	top.Position = Vector3.new(0, 10, 0)
	top.Parent = part

	local beam = Instance.new("Beam")
	beam.Name = "PillarBeam"
	beam.Attachment0 = bot
	beam.Attachment1 = top
	beam.Segments = 1
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Enabled = false
	beam.Parent = part

	return {
		part = part,
		bottom = bot,
		top = top,
		beam = beam,
		enabled = false,
		lastColor = STYLES.Common.Main,
	}
end

-- Fita orbital curva (para pets Raro, Épico, Lendário e Mítico).
local function createOrbitRibbon(index: number, parent: Instance): OrbitRig
	local part = makeAnchor("RevealOrbit_" .. index, parent)
	local a0 = Instance.new("Attachment")
	a0.Name = "OrbitStart"
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Name = "OrbitEnd"
	a1.Parent = part

	local beam = Instance.new("Beam")
	beam.Name = "OrbitBeam"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Segments = 16
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.2),
		NumberSequenceKeypoint.new(0.75, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Enabled = false
	beam.Parent = part

	return {
		part = part,
		a0 = a0,
		a1 = a1,
		beam = beam,
		enabled = false,
		lastColor = STYLES.Common.Main,
	}
end

-- Cria o controlador visual da chocagem do ovo e do palco de revelação do pet.
-- params:
--   Target: Vector3          — posição na água onde o ovo surge e o pet aparece
--   Camera: Camera?          — câmera (padrão: Workspace.CurrentCamera)
--   FacePosition: Vector3?   — posição final da câmera para virar ovo/pet (evita ângulo errado durante tween)
--   Parent: Instance?        — container do folder de VFX (padrão: Workspace)
function HatchRevealVFX.Create(params: { [string]: any }): Handle
	local opts = params or {}
	local target: Vector3 = if typeof(opts.Target) == "Vector3" then opts.Target else Vector3.zero
	local camera: Camera? = if typeof(opts.Camera) == "Instance" and opts.Camera:IsA("Camera")
		then opts.Camera
		else Workspace.CurrentCamera
	local facePos: Vector3? = if typeof(opts.FacePosition) == "Vector3" then opts.FacePosition else nil
	local parentInstance: Instance = if typeof(opts.Parent) == "Instance" then opts.Parent else Workspace

	local folder = Instance.new("Folder")
	folder.Name = "HatchRevealVFX"
	folder.Parent = parentInstance

	-- 1) Palco na água (até 3 anéis concêntricos) + anel atrás do pet + 2 anéis de explosão
	local stageRings: { HaloRing } = table.create(3)
	for i = 1, 3 do
		stageRings[i] = createHaloRing("StageRing" .. i, folder)
	end
	local backHalo = createHaloRing("BackCenterHalo", folder)
	local burstPool: { HaloRing } = table.create(2)
	for i = 1, 2 do
		burstPool[i] = createHaloRing("HatchBurstRing" .. i, folder)
	end

	-- 2) Raios aditivos vazados atrás do pet + raios vazando das rachaduras do ovo + pilar + estrela
	local revealSunburst = createSunburst("RevealSunburst", folder, MAX_RAYS)
	local crackSunburst = createSunburst("CrackLeakRays", folder, MAX_CRACK_RAYS)
	local pillar = createLightPillar(folder)
	local starburst = createStarburst("HatchStarburst", folder)

	-- 3) Fitas orbitais (até 3 para Raro..Mítico)
	local orbits: { OrbitRig } = table.create(3)
	for i = 1, 3 do
		orbits[i] = createOrbitRibbon(i, folder)
	end

	-- 4) Rachaduras neon sobre a casca do ovo (6 blocos finos Neon)
	local cracks: { Part } = table.create(#CRACK_SPECS)
	for i = 1, #CRACK_SPECS do
		local c = Instance.new("Part")
		c.Name = "EggCrack" .. i
		c.Size = Vector3.new(0.14, 0.8, 0.14)
		c.CFrame = PARK_CF
		c.Color = COLOR_WHITE
		c.Material = Enum.Material.Neon
		c.Anchored = true
		c.CanCollide = false
		c.CanQuery = false
		c.CanTouch = false
		c.CastShadow = false
		c.Transparency = 1
		c.Parent = folder
		cracks[i] = c
	end

	-- 5) 16 cascas voxel 3D para a explosão do ovo
	local shards: { ShardState } = table.create(SHARD_COUNT)
	for i = 1, SHARD_COUNT do
		local s = Instance.new("Part")
		s.Name = "EggShard" .. i
		s.Size = Vector3.one * 0.5
		s.CFrame = PARK_CF
		s.Color = COLOR_WHITE
		s.Material = Enum.Material.Plastic
		s.TopSurface = Enum.SurfaceType.Studs
		s.BottomSurface = Enum.SurfaceType.Inlet
		s.Anchored = true
		s.CanCollide = false
		s.CanQuery = false
		s.CanTouch = false
		s.CastShadow = false
		s.Transparency = 1
		s.Parent = folder
		shards[i] = {
			part = s,
			origin = target,
			vel = Vector3.zero,
			rotSpeed = Vector3.zero,
			baseSize = Vector3.one * 0.5,
			active = false,
		}
	end

	-- 6) Partículas: estrelinhas subindo no palco + faíscas agulha na explosão do chocar
	local fxAnchor = makeAnchor("StageParticles", folder)
	fxAnchor.Size = Vector3.new(4.5, 0.3, 4.5)

	local motes = Instance.new("ParticleEmitter")
	motes.Name = "RevealMotes"
	motes.Color = ColorSequence.new(COLOR_WHITE, STYLES.Common.Main)
	motes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, 0.42),
		NumberSequenceKeypoint.new(1, 0),
	})
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes.LightEmission = 1
	motes.LightInfluence = 0
	motes.Lifetime = NumberRange.new(1.3, 2.2)
	motes.Speed = NumberRange.new(2.2, 4.2)
	motes.SpreadAngle = Vector2.new(16, 16)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Shape = Enum.ParticleEmitterShape.Cylinder
	motes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	motes.Rate = 14
	motes.Enabled = false
	motes.Parent = fxAnchor

	local hatchNeedles = Instance.new("ParticleEmitter")
	hatchNeedles.Name = "HatchSparks"
	hatchNeedles.Orientation = Enum.ParticleOrientation.VelocityParallel
	hatchNeedles.Color = ColorSequence.new(COLOR_WHITE, STYLES.Common.Main)
	hatchNeedles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.3, 0.58),
		NumberSequenceKeypoint.new(1, 0),
	})
	hatchNeedles.Squash = NumberSequence.new(1.75)
	hatchNeedles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.65, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	hatchNeedles.LightEmission = 1
	hatchNeedles.LightInfluence = 0
	hatchNeedles.Lifetime = NumberRange.new(0.32, 0.55)
	hatchNeedles.Speed = NumberRange.new(16, 30)
	hatchNeedles.SpreadAngle = Vector2.new(180, 180)
	hatchNeedles.Drag = 3.5
	hatchNeedles.Rate = 0
	hatchNeedles.Enabled = true
	hatchNeedles.Parent = fxAnchor

	-- Highlight reutilizado no ovo e depois no pet (contorno fino sem lavar as cores!)
	local auraHighlight = Instance.new("Highlight")
	auraHighlight.Name = "HatchAuraHighlight"
	auraHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
	auraHighlight.FillTransparency = 1
	auraHighlight.OutlineTransparency = 0.25
	auraHighlight.Enabled = false
	auraHighlight.Parent = folder

	local destroyed = false
	local activeHalos: { ActiveHalo } = {}
	local moveParts: { BasePart } = {}
	local moveCFrames: { CFrame } = {}

	local starActive = false
	local starStarted = 0
	local starDuration = 0.35
	local starOrigin = target
	local starMaxSize = 6
	local starColor = COLOR_WHITE

	local shardsStarted = 0
	local shardsRunning = false
	local eggLoopActive = false

	-- Estado contínuo do palco de revelação do pet (atualizado a cada quadro no RenderStepped)
	local revealActive = false
	local revealStarted = 0
	local revealStyle = STYLES.Common
	local revealPet: Model? = nil
	local revealPetBase = CFrame.new(target)
	local revealPetHeight = 3.0
	local revealPetRadius = 1.8
	local revealPetTargetScale = 1.0
	local revealFast = false

	local function queueMove(part: BasePart, cf: CFrame)
		table.insert(moveParts, part)
		table.insert(moveCFrames, cf)
	end

	local function flushMoves()
		if #moveParts > 0 then
			Workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(moveParts)
			table.clear(moveCFrames)
		end
	end

	local function spawnBurstHalo(
		origin: Vector3,
		mode: "billboard" | "ground",
		duration: number,
		startR: number,
		endR: number,
		width: number,
		color: Color3,
		edgeColor: Color3
	)
		local slot: HaloRing? = nil
		for _, ring in burstPool do
			if not ring.inUse then
				slot = ring
				break
			end
		end
		if not slot then
			return
		end
		slot.inUse = true
		setHaloEnabled(slot, true)
		table.insert(activeHalos, {
			ring = slot,
			started = os.clock(),
			duration = duration,
			origin = origin,
			mode = mode,
			startRadius = startR,
			endRadius = endR,
			width = width,
			color = color,
			edgeColor = edgeColor,
		})
	end

	local function triggerStar(origin: Vector3, duration: number, maxSize: number, color: Color3)
		starActive = true
		starStarted = os.clock()
		starDuration = duration
		starOrigin = origin
		starMaxSize = maxSize
		starColor = color
		setStarEnabled(starburst, true)
	end

	local function hideCracks()
		for _, c in cracks do
			if c.Transparency ~= 1 then
				c.Transparency = 1
				queueMove(c, PARK_CF)
			end
		end
	end

	local function stepShardsAndBursts(now: number)
		-- 1) Anéis pontuais de explosão/quique
		local writeH = 1
		for i = 1, #activeHalos do
			local item = activeHalos[i]
			local u = (now - item.started) / item.duration
			if u >= 1 then
				setHaloEnabled(item.ring, false)
				item.ring.inUse = false
				queueMove(item.ring.part, PARK_CF)
			else
				local ease = u ^ 0.62
				local r = item.startRadius + (item.endRadius - item.startRadius) * ease
				local cf = if item.mode == "billboard"
					then safeLookAt(item.origin, cameraPosition(camera, item.origin)) * CFrame.Angles(
						math.pi / 2,
						now * 3,
						0
					)
					else CFrame.new(item.origin) * CFrame.Angles(0, now * 1.8, 0)
				updateHaloVisual(
					item.ring,
					r,
					item.width * (1 - u * 0.65),
					0.08 + u * 0.92,
					item.color,
					item.edgeColor
				)
				queueMove(item.ring.part, cf)
				activeHalos[writeH] = item
				writeH += 1
			end
		end
		for i = writeH, #activeHalos do
			activeHalos[i] = nil
		end

		-- 2) Estrela sakuga de impacto
		if starActive then
			local su = (now - starStarted) / starDuration
			if su >= 1 then
				starActive = false
				setStarEnabled(starburst, false)
				queueMove(starburst.part, PARK_CF)
			else
				local pop = math.sin(su * math.pi)
				updateStarVisual(starburst, starMaxSize * pop, su * 0.85, starColor)
				queueMove(starburst.part, safeLookAt(starOrigin, cameraPosition(camera, starOrigin)))
			end
		end

		-- 3) 16 cascas voxel 3D em voo parabólico
		if shardsRunning then
			local age = now - shardsStarted
			if age >= 1.15 then
				shardsRunning = false
				for _, sh in shards do
					if sh.active then
						sh.active = false
						sh.part.Transparency = 1
						queueMove(sh.part, PARK_CF)
					end
				end
			else
				local shrink = math.clamp(1 - math.max(0, age - 0.55) / 0.6, 0, 1)
				for _, sh in shards do
					if sh.active then
						local pos = sh.origin + sh.vel * age + Vector3.new(0, -18 * age * age, 0)
						if pos.Y < target.Y - 1.2 or shrink <= 0.03 then
							sh.active = false
							sh.part.Transparency = 1
							queueMove(sh.part, PARK_CF)
						else
							sh.part.Size = sh.baseSize * shrink
							queueMove(
								sh.part,
								CFrame.new(pos)
									* CFrame.Angles(
										sh.rotSpeed.X * age,
										sh.rotSpeed.Y * age,
										sh.rotSpeed.Z * age
									)
							)
						end
					end
				end
			end
		end
	end

	local function stepPetReveal(now: number)
		if not revealActive then
			return
		end
		local age = now - revealStarted
		local bloom = math.clamp(age / (if revealFast then 0.12 else 0.28), 0, 1)
		local style = revealStyle
		local scaleUnit = math.max(1, revealPetRadius / 1.8)

		local petCenter = target + Vector3.new(0, revealPetHeight * 0.5, 0)
		local camPos = cameraPosition(camera, petCenter)
		local toCam = (camPos - petCenter)
		local toCamDir = if toCam.Magnitude > 0.01 then toCam.Unit else Vector3.new(0, 0, 1)
		-- Plano de luz fica ESTRITAMENTE ATRÁS do pet (nunca tampa nem lava o modelo!)
		local backCenter = petCenter - toCamDir * (revealPetRadius * 0.95)
		local faceCam = safeLookAt(backCenter, camPos)

		-- 1) Anéis suaves do palco na água sob o pet
		local ringSpecs = {
			{ r = 2.45 * scaleUnit, w = 0.34 * scaleUnit, t = 0.18, col = style.Main, spd = 1.1 },
			{ r = 3.45 * scaleUnit, w = 0.26 * scaleUnit, t = 0.38, col = style.Spark, spd = -0.9 },
			{ r = 4.45 * scaleUnit, w = 0.30 * scaleUnit, t = 0.34, col = style.Edge, spd = 1.4 },
		}
		for i = 1, 3 do
			local ring = stageRings[i]
			if i <= style.Rings then
				local s = ringSpecs[i]
				setHaloEnabled(ring, true)
				local pulse = 1 + math.sin(now * 2.4 + i) * 0.04
				updateHaloVisual(ring, s.r * pulse * bloom, s.w, s.t + (1 - bloom) * 0.8, s.col, style.Edge)
				queueMove(
					ring.part,
					CFrame.new(target + Vector3.new(0, 0.08 + i * 0.04, 0)) * CFrame.Angles(0, now * s.spd, 0)
				)
			else
				setHaloEnabled(ring, false)
			end
		end

		-- 2) Pilar vertical suave atrás do pet
		local pBase = target + Vector3.new(0, 0.06, 0) - toCamDir * (revealPetRadius * 0.9)
		local pH = (8.5 + style.Order * 1.4) * scaleUnit * bloom
		local pW = (3.0 + style.Order * 0.45) * scaleUnit
		if pillar.lastColor ~= style.Main then
			pillar.lastColor = style.Main
			pillar.beam.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, COLOR_WHITE:Lerp(style.Main, 0.45)),
				ColorSequenceKeypoint.new(0.4, style.Main),
				ColorSequenceKeypoint.new(1, style.Edge),
			})
		end
		pillar.top.Position = Vector3.new(0, math.max(0.5, pH), 0)
		pillar.beam.Width0 = pW
		pillar.beam.Width1 = pW * 1.35
		pillar.beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.95),
			NumberSequenceKeypoint.new(0.16, math.clamp(style.PillarAlpha + (1 - bloom) * 0.5, 0, 1)),
			NumberSequenceKeypoint.new(0.6, math.clamp(style.PillarAlpha + 0.25, 0, 1)),
			NumberSequenceKeypoint.new(1, 1),
		})
		pillar.beam.Enabled = true
		pillar.enabled = true
		queueMove(pillar.part, CFrame.new(pBase))

		-- 3) Raios finos aditivos com CENTRO VAZADO atrás do pet + halo delicado ligando a base
		local innerR = revealPetRadius * 0.78
		local outerR = (4.5 + style.Order * 0.55) * scaleUnit * bloom
		updateSunburst(
			revealSunburst,
			style.Rays,
			innerR,
			outerR,
			0.18 * scaleUnit,
			(0.75 + style.Order * 0.08) * scaleUnit,
			math.clamp(0.46 - style.Order * 0.04 + (1 - bloom) * 0.5, 0.18, 0.95),
			style.Main,
			style.Spark,
			style.Edge
		)
		queueMove(revealSunburst.part, faceCam * CFrame.Angles(0, 0, now * 0.42))

		setHaloEnabled(backHalo, true)
		updateHaloVisual(
			backHalo,
			revealPetRadius * 1.15 * bloom,
			0.26 * scaleUnit,
			0.5 + (1 - bloom) * 0.45,
			style.Main,
			style.Edge
		)
		queueMove(backHalo.part, faceCam * CFrame.Angles(math.pi / 2, now * 1.2, 0))

		-- 4) Fitas orbitais suaves (Raro, Épico, Lendário e Mítico)
		for i = 1, 3 do
			local orb = orbits[i]
			if i <= style.Orbits then
				local tilt = (i - (style.Orbits + 1) / 2) * 0.55
				local sgn = if i % 2 == 1 then 1 else -1
				local r = (2.45 + (i - 1) * 0.55) * scaleUnit * bloom
				local curve = r * 1.1
				orb.a0.CFrame = CFrame.fromMatrix(Vector3.new(r, 0, 0), Vector3.new(0, 0, 1), Vector3.yAxis)
				orb.a1.CFrame = CFrame.fromMatrix(Vector3.new(-r, 0, 0), Vector3.new(0, 0, 1), Vector3.yAxis)
				orb.beam.CurveSize0 = curve
				orb.beam.CurveSize1 = curve
				orb.beam.Width0 = 0.24 * scaleUnit
				orb.beam.Width1 = 0.24 * scaleUnit
				local col = if i % 2 == 1 then style.Main else style.Spark
				if orb.lastColor ~= col then
					orb.lastColor = col
					orb.beam.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, style.Edge),
						ColorSequenceKeypoint.new(0.5, col),
						ColorSequenceKeypoint.new(1, COLOR_WHITE),
					})
				end
				orb.beam.Enabled = true
				orb.enabled = true
				queueMove(
					orb.part,
					CFrame.new(petCenter) * CFrame.Angles(tilt, now * (1.7 + i * 0.4) * sgn, tilt * 0.5)
				)
			elseif orb.enabled then
				orb.enabled = false
				orb.beam.Enabled = false
				queueMove(orb.part, PARK_CF)
			end
		end

		-- 5) Pulo comemorativo elástico do pet + respiração suave
		local pet = revealPet
		if pet and pet.Parent then
			local popDur = if revealFast then 0.1 else 0.24
			local popU = math.clamp(age / popDur, 0, 1)
			local elastic = if popU < 1
				then 0.2 + 0.8 * (1 + 2.1 * (popU - 1) ^ 3 + 1.1 * (popU - 1) ^ 2)
				else 1.0
			local desiredScale = math.max(0.05, revealPetTargetScale * elastic)
			if math.abs(pet:GetScale() - desiredScale) > 0.008 then
				pet:ScaleTo(desiredScale)
			end

			local hop = 0
			local spinY = 0
			if not revealFast and age < 0.72 then
				local hopU = (age % 0.36) / 0.36
				hop = math.sin(hopU * math.pi) * revealPetHeight * (if age < 0.36 then 0.55 else 0.3)
				if age < 0.36 then
					spinY = (1 - (1 - hopU) ^ 3) * math.pi * 2
				end
			else
				hop = math.sin(now * 2.8) * revealPetHeight * 0.04
				spinY = math.sin(now * 0.9) * 0.22
			end
			pet:PivotTo(
				revealPetBase * CFrame.new(0, revealPetHeight * 0.5 + hop, 0) * CFrame.Angles(0, spinY, 0)
			)
		end
	end

	-- Loop RenderStepped: palco e animação do pet rodam a cada quadro (60+ fps, zero tremor com a câmera);
	-- cascas 3D e ondas pontuais rodam a 30 Hz, tudo consolidado em 1 BulkMoveTo por quadro.
	local poolAccumulator = 0
	local renderConn = RunService.RenderStepped:Connect(function(dt: number)
		if destroyed or eggLoopActive then
			return
		end
		poolAccumulator += dt
		local runPools = poolAccumulator >= UPDATE_INTERVAL
		if runPools then
			poolAccumulator = 0
		end
		if not revealActive and not runPools then
			return
		end

		local now = os.clock()
		table.clear(moveParts)
		table.clear(moveCFrames)
		if runPools then
			stepShardsAndBursts(now)
		end
		stepPetReveal(now)
		flushMoves()
	end)

	local handle: Handle = {} :: any

	function handle:PlayEggHatch(
		egg: Model,
		steps: { OddsStep },
		targetRarityId: string,
		shellColors: { Color3 },
		fast: boolean,
		callbacks: HatchCallbacks?
	)
		if destroyed then
			return
		end
		local cb = callbacks or ({} :: HatchCallbacks)
		local function cancelled(): boolean
			if destroyed or (cb.IsCancelled ~= nil and cb.IsCancelled()) then
				eggLoopActive = false
				return true
			end
			return false
		end
		eggLoopActive = true
		local lastPoolTick = 0

		local eggSize = egg:GetExtentsSize()
		local eggHeight = math.max(eggSize.Y, 2)
		local eggRadius = math.max(eggSize.X, eggSize.Z) * 0.5
		local baseScale = egg:GetScale()
		local lookRef = facePos or cameraPosition(camera, target)
		local camFlat = Vector3.new(lookRef.X, target.Y, lookRef.Z)
		local baseCF = safeLookAt(target, camFlat)
		local restOffsetY = eggHeight * 0.48

		local firstStyle = if #steps > 0 then styleFor(steps[1].rarityId) else styleFor(targetRarityId)
		local finalStyle = styleFor(targetRarityId)

		auraHighlight.Adornee = egg
		auraHighlight.OutlineColor = firstStyle.Main
		auraHighlight.OutlineTransparency = 0.35
		auraHighlight.FillTransparency = 1
		auraHighlight.Enabled = true

		local function updateEggStage(
			now: number,
			eggCF: CFrame,
			curScale: number,
			style: RarityStyle,
			crackLevel: number,
			leakAlpha: number
		)
			table.clear(moveParts)
			table.clear(moveCFrames)

			setHaloEnabled(stageRings[1], true)
			updateHaloVisual(
				stageRings[1],
				eggRadius * (1.2 + style.Order * 0.14) + math.sin(now * 4) * 0.12,
				0.34,
				0.22,
				style.Main,
				style.Edge
			)
			queueMove(
				stageRings[1].part,
				CFrame.new(target + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, now * 1.8, 0)
			)

			-- Rachaduras neon coladas na casca do ovo
			local activeCracks = if crackLevel >= 2 then #CRACK_SPECS elseif crackLevel == 1 then 2 else 0
			local crackColor = if crackLevel >= 2 then COLOR_WHITE else style.Main
			for i, spec in CRACK_SPECS do
				local c = cracks[i]
				if i <= activeCracks then
					if c.Color ~= crackColor then
						c.Color = crackColor
					end
					if c.Transparency ~= 0 then
						c.Transparency = 0
					end
					local rNow = eggRadius * curScale
					local hNow = eggHeight * curScale
					c.Size = Vector3.new(0.16 * curScale, hNow * spec.h, 0.16 * curScale)
					local localPos = Vector3.new(
						spec.offset.X * rNow * 0.92,
						spec.offset.Y * hNow,
						-spec.offset.Z * rNow * 0.92 -- frente do ovo é -Z em CFrame.lookAt!
					)
					local cf = eggCF
						* CFrame.new(localPos)
						* CFrame.Angles(math.rad(spec.rot.X), math.rad(spec.rot.Y), math.rad(spec.rot.Z))
					queueMove(c, cf)
				elseif c.Transparency ~= 1 then
					c.Transparency = 1
					queueMove(c, PARK_CF)
				end
			end

			-- Feixes vazando das rachaduras durante o suspense
			if leakAlpha > 0.02 then
				local center = eggCF.Position
				local cCam = cameraPosition(camera, center)
				updateSunburst(
					crackSunburst,
					math.min(MAX_CRACK_RAYS, 6 + style.Order),
					eggRadius * 0.25,
					eggRadius * (1.8 + leakAlpha * 3.2),
					0.12,
					0.35 + leakAlpha * 0.4,
					math.clamp(0.85 - leakAlpha * 0.72, 0.08, 0.95),
					COLOR_WHITE,
					style.Main,
					style.Edge
				)
				queueMove(crackSunburst.part, safeLookAt(center, cCam) * CFrame.Angles(0, 0, leakAlpha * 0.6))
			elseif crackSunburst.enabled then
				updateSunburst(crackSunburst, 0, 1, 2, 0.1, 0.1, 1, style.Main, style.Spark, style.Edge)
				queueMove(crackSunburst.part, PARK_CF)
			end

			if now - lastPoolTick >= UPDATE_INTERVAL then
				lastPoolTick = now
				stepShardsAndBursts(now)
			end

			flushMoves()
		end

		-- 1) Emergência girando da água com squash-and-stretch ao pousar
		local riseDur = if fast then 0.14 else 0.50
		local riseStart = os.clock()
		spawnBurstHalo(
			target + Vector3.new(0, 0.12, 0),
			"ground",
			0.5,
			eggRadius * 0.6,
			eggRadius * 2.5,
			0.38,
			COLOR_WHITE,
			firstStyle.Main
		)
		while true do
			if cancelled() then
				return
			end
			local now = os.clock()
			local u = math.clamp((now - riseStart) / riseDur, 0, 1)
			local easeOut = 1 - (1 - u) ^ 3
			local y = -eggHeight * (1 - easeOut) + restOffsetY + math.sin(u * math.pi) * (eggHeight * 0.26)
			local rotY = (1 - easeOut) * math.pi * 2
			local sq = if u > 0.78 then math.sin(((u - 0.78) / 0.22) * math.pi) * 0.12 else 0
			local curS = 1 - sq * 0.3
			local eggCF = baseCF * CFrame.new(0, y, 0) * CFrame.Angles(0, rotY, 0)
			egg:ScaleTo(baseScale * curS)
			egg:PivotTo(eggCF)
			updateEggStage(now, eggCF, curS, firstStyle, 0, 0)
			if u >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end

		-- 2) Escada de raridades: quiques elásticos + giro + ondas na água + rachaduras
		local currentScale = 1.0
		local activeStyle = firstStyle
		for i, step in steps do
			if cancelled() then
				return
			end
			local rar = Rarities.get(step.rarityId)
			activeStyle = styleFor(step.rarityId)
			auraHighlight.OutlineColor = activeStyle.Main
			auraHighlight.OutlineTransparency = math.clamp(0.45 - activeStyle.Order * 0.06, 0.08, 0.45)

			if cb.OnStepStart then
				cb.OnStepStart(i, step, rar)
			end

			local grow = 1 + (i - 1) * 0.07
			local hopDur = if fast then 0.12 else 0.56
			local hopStart = os.clock()
			local impacted = false
			local crackLvl = if i >= 3 then 2 elseif i >= 2 then 1 else 0
			local spins = if i >= 3 then math.pi * 2 else math.pi

			while true do
				if cancelled() then
					return
				end
				local now = os.clock()
				local u = math.clamp((now - hopStart) / hopDur, 0, 1)
				local y = restOffsetY
				local rotY = 0
				local rotZ = 0
				local sc = grow
				if u < 0.18 then
					sc = grow * (1 - math.sin((u / 0.18) * math.pi) * 0.12)
				elseif u < 0.82 then
					local ju = (u - 0.18) / 0.64
					y = restOffsetY + math.sin(ju * math.pi) * eggHeight * (0.42 + i * 0.05)
					rotY = ju * spins
					rotZ = math.sin(ju * math.pi * 2) * 0.16
					sc = grow * (1 + math.sin(ju * math.pi) * 0.09)
				else
					if not impacted then
						impacted = true
						spawnBurstHalo(
							target + Vector3.new(0, 0.14, 0),
							"ground",
							0.42,
							eggRadius * 0.9,
							eggRadius * (2.6 + i * 0.3),
							0.38,
							activeStyle.Spark,
							activeStyle.Main
						)
						if cb.OnStepImpact then
							cb.OnStepImpact(i, step, rar)
						end
					end
					local lu = (u - 0.82) / 0.18
					sc = grow * (1 - math.sin(lu * math.pi) * 0.12)
				end

				currentScale = sc
				local eggCF = baseCF * CFrame.new(0, y, 0) * CFrame.Angles(0, rotY, rotZ)
				egg:ScaleTo(baseScale * sc)
				egg:PivotTo(eggCF)
				updateEggStage(
					now,
					eggCF,
					sc,
					activeStyle,
					if impacted then math.max(crackLvl, 1) else crackLvl,
					0
				)
				if u >= 1 then
					break
				end
				RunService.RenderStepped:Wait()
			end
		end

		-- 3) Suspense: ovo levita tremendo + feixes vazando das rachaduras + micro-compressão
		if not fast then
			if cb.OnSuspenseStart then
				cb.OnSuspenseStart()
			end
			local suspDur = 0.72
			local compDur = 0.14
			local suspStart = os.clock()
			local compStarFired = false
			while true do
				if cancelled() then
					return
				end
				local now = os.clock()
				local elapsed = now - suspStart
				if elapsed >= suspDur + compDur then
					break
				end
				local eggCF: CFrame
				local sc: number
				local leak: number
				if elapsed < suspDur then
					local su = elapsed / suspDur
					local freq = 16 + su * 26
					local lift = restOffsetY + 0.3 + su * (eggHeight * 0.16)
					local rotZ = math.sin(elapsed * freq) * (0.12 + su * 0.22)
					local rotY = math.cos(elapsed * freq * 0.6) * (0.1 + su * 0.16)
					sc = currentScale * (1 + su * 0.12 + math.sin(elapsed * 24) * 0.05 * su)
					eggCF = baseCF * CFrame.new(0, lift, 0) * CFrame.Angles(0, rotY, rotZ)
					leak = su
				else
					local cu = (elapsed - suspDur) / compDur
					local lift = restOffsetY + eggHeight * 0.16 * (1 - cu * 0.4)
					sc = currentScale * (1.12 - cu * 0.18)
					eggCF = baseCF * CFrame.new(0, lift, 0)
					leak = 1
					if not compStarFired then
						compStarFired = true
						triggerStar(eggCF.Position, compDur + 0.18, eggRadius * 3.4, COLOR_WHITE)
					end
				end
				egg:ScaleTo(baseScale * sc)
				egg:PivotTo(eggCF)
				updateEggStage(now, eggCF, sc, finalStyle, 2, leak)
				RunService.RenderStepped:Wait()
			end
		end

		eggLoopActive = false

		-- 4) DETONAÇÃO: limpa rachaduras/feixes e explode 16 cascas voxel 3D + ondas + faíscas!
		local burstCenter = target + Vector3.new(0, restOffsetY, 0)
		table.clear(moveParts)
		table.clear(moveCFrames)
		hideCracks()
		updateSunburst(
			crackSunburst,
			0,
			1,
			2,
			0.1,
			0.1,
			1,
			finalStyle.Main,
			finalStyle.Spark,
			finalStyle.Edge
		)
		queueMove(crackSunburst.part, PARK_CF)
		auraHighlight.Enabled = false

		local paletteColors = if #shellColors > 0 then shellColors else { COLOR_WHITE, finalStyle.Main }
		local shardScale = math.max(0.45, eggHeight * 0.085)
		shardsStarted = os.clock()
		shardsRunning = true
		for i, sh in shards do
			local angle = (i / SHARD_COUNT) * math.pi * 2 + (i % 3) * 0.22
			local spd = (7.5 + (i % 5) * 2.1) * (eggHeight / 6)
			local vy = (8.5 + (i % 4) * 2.6) * (eggHeight / 6)
			sh.origin = burstCenter + Vector3.new(0, ((i % 4) - 1.5) * eggHeight * 0.14, 0)
			sh.vel = Vector3.new(math.cos(angle) * spd, vy, math.sin(angle) * spd)
			sh.rotSpeed = Vector3.new(
				(if i % 2 == 0 then 1 else -1) * (5.5 + i * 0.4),
				(if i % 3 == 0 then 1 else -1) * (4.8 + i * 0.35),
				2.5
			)
			local sz = shardScale * (0.85 + (i % 3) * 0.3)
			sh.baseSize = Vector3.new(sz, sz, sz * 0.7)
			sh.part.Color = paletteColors[((i - 1) % #paletteColors) + 1]
			sh.part.Size = sh.baseSize
			sh.part.Transparency = 0
			sh.active = true
			queueMove(sh.part, CFrame.new(sh.origin))
		end
		flushMoves()

		triggerStar(burstCenter, 0.34, eggRadius * 4.2, COLOR_WHITE)
		spawnBurstHalo(
			target + Vector3.new(0, 0.15, 0),
			"ground",
			0.55,
			eggRadius * 0.7,
			eggRadius * 4.2,
			0.5,
			finalStyle.Spark,
			finalStyle.Main
		)
		spawnBurstHalo(
			burstCenter,
			"billboard",
			0.48,
			eggRadius * 0.5,
			eggRadius * 3.4,
			0.44,
			finalStyle.Main,
			finalStyle.Edge
		)

		fxAnchor.CFrame = CFrame.new(burstCenter)
		hatchNeedles.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLOR_WHITE),
			ColorSequenceKeypoint.new(0.45, finalStyle.Main),
			ColorSequenceKeypoint.new(1, finalStyle.Spark),
		})
		hatchNeedles:Emit(if fast then 10 else 24)

		if cb.OnCrack then
			cb.OnCrack()
		end
	end

	function handle:StartPetReveal(pet: Model, rarityId: string, fast: boolean)
		if destroyed then
			return
		end
		local style = styleFor(rarityId)
		revealStyle = style
		revealFast = fast
		revealPet = pet
		revealPetTargetScale = pet:GetScale()

		local petSize = pet:GetExtentsSize()
		revealPetHeight = math.max(petSize.Y, 1.5)
		revealPetRadius = math.max(petSize.X, petSize.Z, revealPetHeight * 0.55) * 0.65

		local lookRef = facePos or cameraPosition(camera, target)
		revealPetBase = safeLookAt(target, Vector3.new(lookRef.X, target.Y, lookRef.Z))

		-- Contorno fino da raridade no pet (FillTransparency = 1 preserva 100% das cores voxel!)
		auraHighlight.Adornee = pet
		auraHighlight.OutlineColor = style.Main
		auraHighlight.OutlineTransparency = math.clamp(0.42 - style.Order * 0.04, 0.15, 0.45)
		auraHighlight.FillTransparency = 1
		auraHighlight.Enabled = true

		-- Estrelinhas subindo ao redor do palco do pet
		local spread = math.max(3.6, revealPetRadius * 2.4)
		fxAnchor.Size = Vector3.new(spread, 0.3, spread)
		fxAnchor.CFrame = CFrame.new(target + Vector3.new(0, 0.25, 0))
		motes.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLOR_WHITE),
			ColorSequenceKeypoint.new(0.5, style.Spark),
			ColorSequenceKeypoint.new(1, style.Main),
		})
		motes.Rate = 10 + style.Order * 3
		motes.Enabled = true

		revealStarted = os.clock()
		revealActive = true
		table.clear(moveParts)
		table.clear(moveCFrames)
		stepPetReveal(revealStarted)
		flushMoves()
	end

	function handle:Destroy()
		if destroyed then
			return
		end
		destroyed = true
		eggLoopActive = false
		revealActive = false
		shardsRunning = false
		starActive = false
		renderConn:Disconnect()
		table.clear(activeHalos)
		folder:Destroy()
	end

	return handle
end

return HatchRevealVFX
