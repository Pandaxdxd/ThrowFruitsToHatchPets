--!strict
-- Efeitos especiais 3D estilo anime (v2 — paleta padrão "Ocean" / Oceano Solar) para o arremesso de pesca.
-- Usa instâncias nativas suaves do Roblox (Trail, Beam curvo, ParticleEmitter com Squash, Highlight e PointLight),
-- sem texturas externas nem blocos poligonais pesados.
--
-- Contrato (AGENTS.md seção 5): o módulo não roda nada sozinho; o backend chama Create(params),
-- dispara cada marcador via Trigger(markerName, worldPosition?) e limpa tudo com Destroy().
-- Orçamento mobile: apenas 13 Parts âncora invisíveis, atualização a 30 Hz via workspace:BulkMoveTo.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AnimeCastVFX = {}

local UPDATE_INTERVAL = 1 / 30
local PARK_CF = CFrame.new(0, -10000, 0)
local CIRCLE_BEZIER_K = (4 / 3) * math.tan(math.pi / 8) -- ~0.55228 para círculo exato em 4 arcos de 90°

export type ThemeName = "Ocean" | "Sakura" | "Gold"

export type Handle = {
	Trigger: (self: Handle, markerName: string, worldPosition: Vector3?) -> (),
	StopAura: (self: Handle) -> (),
	Destroy: (self: Handle) -> (),
}

type Palette = {
	Core: Color3,
	Main: Color3,
	Edge: Color3,
	Spark: Color3,
}

local THEMES: { [string]: Palette } = {
	Ocean = {
		Core = Color3.fromHex("#FFFFFF"),
		Main = Color3.fromHex("#45E3FF"),
		Edge = Color3.fromHex("#3B6EFF"),
		Spark = Color3.fromHex("#FFE066"),
	},
	Sakura = {
		Core = Color3.fromHex("#FFFFFF"),
		Main = Color3.fromHex("#FF7AD9"),
		Edge = Color3.fromHex("#8B5CF6"),
		Spark = Color3.fromHex("#FFE28A"),
	},
	Gold = {
		Core = Color3.fromHex("#FFFFFF"),
		Main = Color3.fromHex("#FFD43B"),
		Edge = Color3.fromHex("#FF6B2B"),
		Spark = Color3.fromHex("#74F2FF"),
	},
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
	inUse: boolean,
}

type VortexRig = {
	part: Part,
	bottoms: { Attachment },
	tops: { Attachment },
	beams: { Beam },
	emitter: ParticleEmitter,
	enabled: boolean,
}

type ActiveHalo = {
	ring: HaloRing,
	started: number,
	duration: number,
	origin: Vector3,
	forward: Vector3,
	mode: "billboard" | "forward" | "ground",
	startRadius: number,
	endRadius: number,
	travel: number,
	width: number,
	color: Color3,
	followTip: boolean,
}

type ActiveStar = {
	rig: StarburstRig,
	started: number,
	duration: number,
	origin: Vector3,
	maxSize: number,
	color: Color3,
	follow: "none" | "leftHand" | "hook" | "tip",
}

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

local function findRoot(character: Model?): BasePart?
	if not character then
		return nil
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	return if hrp and hrp:IsA("BasePart") then hrp else character.PrimaryPart
end

local function findLeftHand(character: Model?): BasePart?
	if not character then
		return nil
	end
	local hand = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
	return if hand and hand:IsA("BasePart") then hand else nil
end

local function findRodTip(character: Model?, explicit: Attachment?): Attachment?
	if explicit and explicit.Parent then
		return explicit
	end
	if not character then
		return nil
	end
	local tool = character:FindFirstChild("FishingRod")
	if not tool then
		return nil
	end
	local pole = tool:FindFirstChild("Pole")
	local tip = pole and pole:FindFirstChild("RodTip")
	return if tip and tip:IsA("Attachment") then tip else nil
end

local function sampleTipPosition(character: Model?, explicit: Attachment?): Vector3?
	local tip = findRodTip(character, explicit)
	if tip then
		return tip.WorldPosition
	end
	local hrp = findRoot(character)
	if hrp then
		return (hrp.CFrame * CFrame.new(1.4, 3.2, -1.8)).Position
	end
	return nil
end

local function groundCenter(hrp: BasePart): Vector3
	return hrp.Position - Vector3.new(0, 2.65, 0)
end

local function cameraPosition(fallback: Vector3): Vector3
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else fallback + Vector3.new(0, 4, 12)
end

-- Cria um anel luminoso circular suave (4 arcos cúbicos de Bézier × 2 camadas: halo colorido + núcleo branco).
local function createHaloRing(name: string, parent: Instance, palette: Palette): HaloRing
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
	local outerSeq = ColorSequence.new({
		ColorSequenceKeypoint.new(0, palette.Edge),
		ColorSequenceKeypoint.new(0.5, palette.Main),
		ColorSequenceKeypoint.new(1, palette.Edge),
	})
	local coreSeq = ColorSequence.new(palette.Core)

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
		outer.Width0 = 0.45
		outer.Width1 = 0.45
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
		lastColor = palette.Main,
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

	local colorChanged = ring.lastColor ~= color
	local outerSeq: ColorSequence? = nil
	if colorChanged then
		ring.lastColor = color
		outerSeq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, edgeColor:Lerp(color, 0.4)),
			ColorSequenceKeypoint.new(0.5, color),
			ColorSequenceKeypoint.new(1, edgeColor:Lerp(color, 0.4)),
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

-- Cria uma estrela sakuga de 4 pontas principais + 4 diagonais curtas afinando até ponta agulha.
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

local function createStarburst(name: string, parent: Instance, palette: Palette): StarburstRig
	local part = makeAnchor(name, parent)
	local center = Instance.new("Attachment")
	center.Name = "StarCenter"
	center.Parent = part

	local tips: { Attachment } = table.create(#STAR_DIRS)
	local beams: { Beam } = table.create(#STAR_DIRS)
	local seq = ColorSequence.new(palette.Core, palette.Spark)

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
		beam.Width0 = 0.35
		beam.Width1 = 0
		beam.Enabled = false
		beam.Parent = part
		beams[i] = beam
	end

	local light = Instance.new("PointLight")
	light.Color = palette.Spark
	light.Range = 14
	light.Brightness = 0
	light.Enabled = false
	light.Parent = part

	return {
		part = part,
		tips = tips,
		beams = beams,
		light = light,
		enabled = false,
		lastColor = palette.Spark,
		inUse = false,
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
		NumberSequenceKeypoint.new(0.4, math.clamp(clamped + 0.12, 0, 1)),
		NumberSequenceKeypoint.new(1, 1),
	})

	local colorChanged = rig.lastColor ~= color
	local colorSeq: ColorSequence? = nil
	if colorChanged then
		rig.lastColor = color
		colorSeq = ColorSequence.new(Color3.new(1, 1, 1), color)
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
	rig.light.Brightness = (1 - clamped) * 2.2
end

-- Cria vórtice de 4 fitas curvas espirais + partículas agulha subindo durante a CargaEnergia.
local function createVortex(parent: Instance, palette: Palette): VortexRig
	local part = makeAnchor("ChargeVortex", parent)
	local bottoms: { Attachment } = table.create(4)
	local tops: { Attachment } = table.create(4)
	local beams: { Beam } = table.create(4)

	local mainSeq = ColorSequence.new({
		ColorSequenceKeypoint.new(0, palette.Edge),
		ColorSequenceKeypoint.new(0.45, palette.Main),
		ColorSequenceKeypoint.new(1, palette.Core),
	})
	local sparkSeq = ColorSequence.new({
		ColorSequenceKeypoint.new(0, palette.Main),
		ColorSequenceKeypoint.new(0.55, palette.Spark),
		ColorSequenceKeypoint.new(1, palette.Core),
	})

	for i = 1, 4 do
		local a0 = (i - 1) * (math.pi / 2)
		local a1 = a0 + 2.35
		local rBot = 2.6
		local rTop = 1.05

		local bot = Instance.new("Attachment")
		bot.Name = "VortexBot" .. i
		bot.CFrame = CFrame.fromMatrix(
			Vector3.new(math.cos(a0) * rBot, 0.15, math.sin(a0) * rBot),
			Vector3.new(-math.sin(a0), 0.45, math.cos(a0)).Unit,
			Vector3.yAxis
		)
		bot.Parent = part
		bottoms[i] = bot

		local top = Instance.new("Attachment")
		top.Name = "VortexTop" .. i
		top.CFrame = CFrame.fromMatrix(
			Vector3.new(math.cos(a1) * rTop, 5.8, math.sin(a1) * rTop),
			Vector3.new(-math.sin(a1), 0.65, math.cos(a1)).Unit,
			Vector3.yAxis
		)
		top.Parent = part
		tops[i] = top

		local beam = Instance.new("Beam")
		beam.Name = "VortexRibbon" .. i
		beam.Attachment0 = bot
		beam.Attachment1 = top
		beam.Segments = 16
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.CurveSize0 = 3.2
		beam.CurveSize1 = 2.6
		beam.Width0 = 0.06
		beam.Width1 = 0.42
		beam.Color = if i % 2 == 1 then mainSeq else sparkSeq
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.18),
			NumberSequenceKeypoint.new(0.75, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Enabled = false
		beam.Parent = part
		beams[i] = beam
	end

	-- Partículas agulha subindo em volta do personagem durante a carga
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "ChargeNeedles"
	emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, palette.Main),
		ColorSequenceKeypoint.new(0.6, palette.Core),
		ColorSequenceKeypoint.new(1, palette.Spark),
	})
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.35, 0.34),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Squash = NumberSequence.new(1.75)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(0.2, 0.05),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Lifetime = NumberRange.new(0.38, 0.62)
	emitter.Speed = NumberRange.new(9, 15)
	emitter.SpreadAngle = Vector2.new(18, 18)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Shape = Enum.ParticleEmitterShape.Cylinder
	emitter.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	emitter.Rate = 28
	emitter.Enabled = false
	emitter.Parent = part
	part.Size = Vector3.new(4.2, 0.4, 4.2)

	return {
		part = part,
		bottoms = bottoms,
		tops = tops,
		beams = beams,
		emitter = emitter,
		enabled = false,
	}
end

local function setVortexEnabled(vortex: VortexRig, enabled: boolean)
	if vortex.enabled == enabled then
		return
	end
	vortex.enabled = enabled
	for _, b in vortex.beams do
		b.Enabled = enabled
	end
	vortex.emitter.Enabled = enabled
end

local function makeBurstEmitter(
	name: string,
	parent: Instance,
	colorSeq: ColorSequence,
	sizePeak: number,
	squash: number,
	speed: NumberRange,
	lifetime: NumberRange,
	spread: Vector2,
	drag: number,
	accel: Vector3
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Color = colorSeq
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, sizePeak * 0.55),
		NumberSequenceKeypoint.new(0.25, sizePeak),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Squash = NumberSequence.new(squash)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.65, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Speed = speed
	e.Lifetime = lifetime
	e.SpreadAngle = spread
	e.Drag = drag
	e.Acceleration = accel
	e.EmissionDirection = Enum.NormalId.Front
	e.Rate = 0
	e.Enabled = true
	e.Parent = parent
	return e
end

-- Cria uma instância de efeitos anime (v2) vinculada a um personagem.
-- params opcionais:
--   Character: Model?        — personagem R15 do jogador
--   RodTip: Attachment?      — Attachment RodTip da vara (detectado automaticamente se omitido)
--   Theme: "Ocean" | "Sakura" | "Gold"? — paleta (padrão "Ocean")
--   PrimaryColor: Color3?    — sobrescreve cor principal (Main)
--   SecondaryColor: Color3?  — sobrescreve cor de faíscas (Spark)
--   EdgeColor: Color3?       — sobrescreve cor de borda (Edge)
--   Parent: Instance?        — container do folder de VFX (padrão Workspace)
function AnimeCastVFX.Create(params: { [string]: any }): Handle
	local opts = params or {}
	local character: Model? = if typeof(opts.Character) == "Instance" and opts.Character:IsA("Model")
		then opts.Character
		else nil
	local explicitTip: Attachment? = if typeof(opts.RodTip) == "Instance"
			and opts.RodTip:IsA("Attachment")
		then opts.RodTip
		else nil
	local parentInstance: Instance = if typeof(opts.Parent) == "Instance" then opts.Parent else Workspace

	local themeName = if type(opts.Theme) == "string" and THEMES[opts.Theme] then opts.Theme else "Ocean"
	local baseTheme = THEMES[themeName]
	local palette: Palette = {
		Core = baseTheme.Core,
		Main = if typeof(opts.PrimaryColor) == "Color3" then opts.PrimaryColor else baseTheme.Main,
		Edge = if typeof(opts.EdgeColor) == "Color3" then opts.EdgeColor else baseTheme.Edge,
		Spark = if typeof(opts.SecondaryColor) == "Color3" then opts.SecondaryColor else baseTheme.Spark,
	}

	local folder = Instance.new("Folder")
	folder.Name = "AnimeCastVFX"
	folder.Parent = parentInstance

	-- 1) Aura Highlight no personagem durante CargaEnergia e flash rápido no IscaNoAnzol
	local highlight: Highlight? = nil
	if character then
		local hl = Instance.new("Highlight")
		hl.Name = "AnimeAuraHighlight"
		hl.Adornee = character
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor = palette.Main
		hl.FillTransparency = 0.84
		hl.OutlineColor = palette.Main
		hl.OutlineTransparency = 0.15
		hl.Enabled = false
		hl.Parent = folder
		highlight = hl
	end

	-- 2) Rastro lâmina curvo (Trail nativo na ponta da vara — arco crescente suave de anime)
	local rodCleanup: { Instance } = {}
	local bladeOuter: Trail? = nil
	local bladeCore: Trail? = nil
	local attachedPole: BasePart? = nil

	local function ensureRodTrails()
		local tip = findRodTip(character, explicitTip)
		local pole = if tip and tip.Parent and tip.Parent:IsA("BasePart") then tip.Parent else nil
		if not tip or not pole or pole == attachedPole then
			return
		end
		for _, inst in rodCleanup do
			inst:Destroy()
		end
		table.clear(rodCleanup)
		attachedPole = pole

		local attOuter = Instance.new("Attachment")
		attOuter.Name = "AnimeBladeOuter"
		attOuter.Position = tip.Position + Vector3.new(0, 0.45, 0)
		attOuter.Parent = pole

		local attCoreInner = Instance.new("Attachment")
		attCoreInner.Name = "AnimeBladeCoreInner"
		attCoreInner.Position = tip.Position - Vector3.new(0, 0.8, 0)
		attCoreInner.Parent = pole

		local attInner = Instance.new("Attachment")
		attInner.Name = "AnimeBladeInner"
		attInner.Position = tip.Position - Vector3.new(0, 3.1, 0)
		attInner.Parent = pole

		local outer = Instance.new("Trail")
		outer.Name = "AnimeSlashOuter"
		outer.Attachment0 = attOuter
		outer.Attachment1 = attInner
		outer.FaceCamera = false
		outer.LightEmission = 1
		outer.LightInfluence = 0
		outer.MinLength = 0.15
		outer.Lifetime = 0.34
		outer.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, palette.Core),
			ColorSequenceKeypoint.new(0.28, palette.Main),
			ColorSequenceKeypoint.new(0.75, palette.Edge),
			ColorSequenceKeypoint.new(1, palette.Edge),
		})
		outer.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.14),
			NumberSequenceKeypoint.new(0.35, 1.0),
			NumberSequenceKeypoint.new(0.78, 0.62),
			NumberSequenceKeypoint.new(1, 0),
		})
		outer.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.08),
			NumberSequenceKeypoint.new(0.55, 0.28),
			NumberSequenceKeypoint.new(1, 1),
		})
		outer.Enabled = false
		outer.Parent = pole

		local core = Instance.new("Trail")
		core.Name = "AnimeSlashCore"
		core.Attachment0 = attOuter
		core.Attachment1 = attCoreInner
		core.FaceCamera = false
		core.LightEmission = 1
		core.LightInfluence = 0
		core.MinLength = 0.12
		core.Lifetime = 0.28
		core.Color = ColorSequence.new(palette.Core, palette.Main)
		core.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.38, 1.0),
			NumberSequenceKeypoint.new(1, 0),
		})
		core.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.02),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		core.Enabled = false
		core.Parent = pole

		table.insert(rodCleanup, attOuter)
		table.insert(rodCleanup, attCoreInner)
		table.insert(rodCleanup, attInner)
		table.insert(rodCleanup, outer)
		table.insert(rodCleanup, core)
		bladeOuter = outer
		bladeCore = core
	end

	-- 3) Vórtice de carga + anéis de aura no chão + foco na ponta da vara
	ensureRodTrails()
	local vortex = createVortex(folder, palette)
	local auraOuter = createHaloRing("AuraGroundOuter", folder, palette)
	local auraInner = createHaloRing("AuraGroundInner", folder, palette)
	local tipFocusRing = createHaloRing("TipFocusRing", folder, palette)
	local tipFocusStar = createStarburst("TipFocusStar", folder, palette)

	-- 4) Pools reutilizáveis de efeitos pontuais (6 halos + 2 estrelas sakuga)
	local shockPool: { HaloRing } = table.create(6)
	for i = 1, 6 do
		shockPool[i] = createHaloRing("ShockHalo" .. i, folder, palette)
	end
	local starPool: { StarburstRig } = table.create(2)
	for i = 1, 2 do
		starPool[i] = createStarburst("SakugaStar" .. i, folder, palette)
	end

	-- 5) Emissores de faíscas agulha (ParticleEmitter nativo — zero custo de Parts)
	local burstAnchor = makeAnchor("SparkEmitterAnchor", folder)
	local hookSparks = makeBurstEmitter(
		"HookSparks",
		burstAnchor,
		ColorSequence.new(palette.Core, palette.Spark),
		0.45,
		1.65,
		NumberRange.new(8, 15),
		NumberRange.new(0.24, 0.42),
		Vector2.new(180, 180),
		4,
		Vector3.zero
	)
	local launchSparks = makeBurstEmitter(
		"LaunchNeedles",
		burstAnchor,
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, palette.Core),
			ColorSequenceKeypoint.new(0.4, palette.Main),
			ColorSequenceKeypoint.new(1, palette.Spark),
		}),
		0.58,
		1.85,
		NumberRange.new(22, 38),
		NumberRange.new(0.32, 0.56),
		Vector2.new(28, 28),
		3.5,
		Vector3.zero
	)
	local splashDrops = makeBurstEmitter(
		"SplashArc",
		burstAnchor,
		ColorSequence.new(palette.Core, palette.Main),
		0.65,
		1.45,
		NumberRange.new(14, 24),
		NumberRange.new(0.45, 0.72),
		Vector2.new(38, 38),
		1.5,
		Vector3.new(0, -42, 0)
	)
	splashDrops.EmissionDirection = Enum.NormalId.Top

	local destroyed = false
	local auraMode: "none" | "ready" | "charge" = "none"
	local auraStart = 0
	local flashHighlightUntil = 0
	local trailDisableAt = 0

	local activeHalos: { ActiveHalo } = {}
	local activeStars: { ActiveStar } = {}
	local moveParts: { BasePart } = {}
	local moveCFrames: { CFrame } = {}

	local function borrowHalo(): HaloRing?
		for _, ring in shockPool do
			if not ring.inUse then
				ring.inUse = true
				return ring
			end
		end
		return nil
	end

	local function borrowStar(): StarburstRig?
		for _, rig in starPool do
			if not rig.inUse then
				rig.inUse = true
				return rig
			end
		end
		return nil
	end

	local function spawnHalo(spec: {
		origin: Vector3,
		forward: Vector3,
		mode: "billboard" | "forward" | "ground",
		duration: number,
		startRadius: number,
		endRadius: number,
		travel: number?,
		width: number,
		color: Color3,
		followTip: boolean?,
	})
		local ring = borrowHalo()
		if not ring then
			return
		end
		setHaloEnabled(ring, true)
		table.insert(activeHalos, {
			ring = ring,
			started = os.clock(),
			duration = spec.duration,
			origin = spec.origin,
			forward = spec.forward,
			mode = spec.mode,
			startRadius = spec.startRadius,
			endRadius = spec.endRadius,
			travel = spec.travel or 0,
			width = spec.width,
			color = spec.color,
			followTip = spec.followTip == true,
		})
	end

	local function spawnStar(spec: {
		origin: Vector3,
		duration: number,
		maxSize: number,
		color: Color3,
		follow: "none" | "leftHand" | "hook" | "tip",
	})
		local rig = borrowStar()
		if not rig then
			return
		end
		setStarEnabled(rig, true)
		table.insert(activeStars, {
			rig = rig,
			started = os.clock(),
			duration = spec.duration,
			origin = spec.origin,
			maxSize = spec.maxSize,
			color = spec.color,
			follow = spec.follow,
		})
	end

	local function setTrails(enabled: boolean, lifetime: number?)
		if bladeOuter then
			if lifetime then
				bladeOuter.Lifetime = lifetime
			end
			bladeOuter.Enabled = enabled
		end
		if bladeCore then
			if lifetime then
				bladeCore.Lifetime = lifetime * 0.82
			end
			bladeCore.Enabled = enabled
		end
	end

	local function park(part: BasePart)
		table.insert(moveParts, part)
		table.insert(moveCFrames, PARK_CF)
	end

	local function queueMove(part: BasePart, cf: CFrame)
		table.insert(moveParts, part)
		table.insert(moveCFrames, cf)
	end

	local poolAccumulator = 0
	-- RenderStepped: tudo que segue o personagem/vara (aura, foco na ponta, estrelas presas à mão/anzol)
	-- atualiza a cada quadro; anéis e estrelas fixos no mundo seguem a 30 Hz no mesmo BulkMoveTo.
	local connection = RunService.RenderStepped:Connect(function(dt: number)
		if destroyed then
			return
		end
		poolAccumulator += dt
		local run30Hz = poolAccumulator >= UPDATE_INTERVAL
		if run30Hz then
			poolAccumulator = 0
		end

		local now = os.clock()
		table.clear(moveParts)
		table.clear(moveCFrames)

		if trailDisableAt > 0 and now >= trailDisableAt then
			trailDisableAt = 0
			setTrails(false, nil)
		end

		local hrp = findRoot(character)

		-- 1) Aura Highlight no personagem (a cada quadro)
		if highlight then
			if auraMode == "charge" then
				local cu = math.clamp((now - auraStart) / 0.58, 0, 1)
				local pulse = 0.5 + 0.5 * math.sin(now * 26)
				highlight.Enabled = true
				highlight.OutlineTransparency = math.clamp(0.45 - cu * 0.35 - pulse * 0.1, 0, 0.9)
				highlight.FillTransparency = math.clamp(0.94 - cu * 0.14, 0.72, 0.98)
			elseif now < flashHighlightUntil then
				local rem = math.clamp((flashHighlightUntil - now) / 0.24, 0, 1)
				highlight.Enabled = true
				highlight.OutlineTransparency = 1 - rem * 0.85
				highlight.FillTransparency = 1 - rem * 0.14
			elseif highlight.Enabled then
				highlight.Enabled = false
			end
		end

		-- 2) Aura contínua e foco na ponta da vara (a cada quadro, sem lag atrás do rig R15 a 60fps)
		if auraMode == "ready" and hrp then
			local ground = groundCenter(hrp)
			local r = 2.75 + math.sin(now * 4) * 0.14
			setHaloEnabled(auraOuter, true)
			updateHaloVisual(auraOuter, r, 0.32, 0.42, palette.Spark, palette.Main)
			queueMove(
				auraOuter.part,
				CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, now * 1.4, 0)
			)

			setHaloEnabled(auraInner, false)
			setVortexEnabled(vortex, false)
			setHaloEnabled(tipFocusRing, false)
			setStarEnabled(tipFocusStar, false)
		elseif auraMode == "charge" and hrp then
			local ground = groundCenter(hrp)
			local cu = math.clamp((now - auraStart) / 0.58, 0, 1)
			local rOut = 2.7 + cu * 1.15 + math.sin(now * 22) * 0.12

			setHaloEnabled(auraOuter, true)
			updateHaloVisual(auraOuter, rOut, 0.42 + cu * 0.18, 0.14, palette.Main, palette.Edge)
			queueMove(
				auraOuter.part,
				CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, now * 3.2, 0)
			)

			setHaloEnabled(auraInner, true)
			updateHaloVisual(auraInner, rOut * 0.62, 0.32, 0.22, palette.Spark, palette.Main)
			queueMove(
				auraInner.part,
				CFrame.new(ground + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, -now * 5.0, 0)
			)

			setVortexEnabled(vortex, true)
			queueMove(vortex.part, CFrame.new(ground) * CFrame.Angles(0, now * 5.2, 0))

			local tipPos = sampleTipPosition(character, explicitTip)
			if tipPos then
				local camPos = cameraPosition(tipPos)
				local faceCam = safeLookAt(tipPos, camPos)
				setHaloEnabled(tipFocusRing, true)
				updateHaloVisual(tipFocusRing, 2.2 * (1 - cu * 0.65), 0.26, 0.18, palette.Main, palette.Edge)
				queueMove(tipFocusRing.part, faceCam * CFrame.Angles(math.pi / 2, now * 5.5, 0))

				local starS = 1.1 + cu * 1.9 + math.sin(now * 36) * 0.28
				setStarEnabled(tipFocusStar, true)
				updateStarVisual(tipFocusStar, starS, 0.08, palette.Main)
				queueMove(tipFocusStar.part, faceCam)
			end
		else
			if auraOuter.enabled then
				setHaloEnabled(auraOuter, false)
				park(auraOuter.part)
			end
			if auraInner.enabled then
				setHaloEnabled(auraInner, false)
				park(auraInner.part)
			end
			if vortex.enabled then
				setVortexEnabled(vortex, false)
				park(vortex.part)
			end
			if tipFocusRing.enabled then
				setHaloEnabled(tipFocusRing, false)
				park(tipFocusRing.part)
			end
			if tipFocusStar.enabled then
				setStarEnabled(tipFocusStar, false)
				park(tipFocusStar.part)
			end
		end

		-- 3) Anéis pontuais (os que seguem a vara vão a 60fps; os fixos no mundo vão a 30 Hz)
		local writeHalo = 1
		for i = 1, #activeHalos do
			local item = activeHalos[i]
			local u = (now - item.started) / item.duration
			if u >= 1 then
				setHaloEnabled(item.ring, false)
				item.ring.inUse = false
				park(item.ring.part)
			else
				if item.followTip or run30Hz then
					local ease = u ^ 0.65
					local r = item.startRadius + (item.endRadius - item.startRadius) * ease
					local center = item.origin
					if item.followTip then
						local tipNow = sampleTipPosition(character, explicitTip)
						if tipNow then
							center = tipNow - Vector3.new(0, 0.9, 0)
						end
					elseif item.travel ~= 0 then
						center = item.origin + item.forward * (ease * item.travel)
					end

					local cf: CFrame
					if item.mode == "billboard" then
						cf = safeLookAt(center, cameraPosition(center))
							* CFrame.Angles(math.pi / 2, now * 3, 0)
					elseif item.mode == "forward" then
						cf = safeLookAt(center, center + item.forward)
							* CFrame.Angles(math.pi / 2, now * 2.5, 0)
					else
						cf = CFrame.new(center) * CFrame.Angles(0, now * 1.8, 0)
					end

					updateHaloVisual(
						item.ring,
						r,
						item.width * (1 - u * 0.65),
						0.08 + u * 0.92,
						item.color,
						palette.Edge
					)
					queueMove(item.ring.part, cf)
				end
				activeHalos[writeHalo] = item
				writeHalo += 1
			end
		end
		for i = writeHalo, #activeHalos do
			activeHalos[i] = nil
		end

		-- 4) Estrelas Sakuga pontuais (as que seguem mão/anzol/vara vão a 60fps; fixas vão a 30 Hz)
		local writeStar = 1
		for i = 1, #activeStars do
			local item = activeStars[i]
			local u = (now - item.started) / item.duration
			if u >= 1 then
				setStarEnabled(item.rig, false)
				item.rig.inUse = false
				park(item.rig.part)
			else
				if item.follow ~= "none" or run30Hz then
					local pos = item.origin
					if item.follow == "leftHand" then
						local hand = findLeftHand(character)
						if hand then
							pos = hand.Position
						end
					elseif item.follow == "hook" then
						local tipNow = sampleTipPosition(character, explicitTip)
						if tipNow then
							pos = tipNow - Vector3.new(0, 0.9, 0)
						end
					elseif item.follow == "tip" then
						local tipNow = sampleTipPosition(character, explicitTip)
						if tipNow then
							pos = tipNow
						end
					end

					local pop = math.sin(u * math.pi)
					updateStarVisual(item.rig, item.maxSize * pop, u * 0.88, item.color)
					queueMove(item.rig.part, safeLookAt(pos, cameraPosition(pos)))
				end
				activeStars[writeStar] = item
				writeStar += 1
			end
		end
		for i = writeStar, #activeStars do
			activeStars[i] = nil
		end

		if #moveParts > 0 then
			Workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)

	local handle: Handle = {} :: any

	function handle:Trigger(markerName: string, worldPosition: Vector3?)
		if destroyed then
			return
		end
		local now = os.clock()
		local hrp = findRoot(character)
		local forward = if hrp then hrp.CFrame.LookVector else Vector3.new(0, 0, -1)

		if markerName == "PegarVara" then
			ensureRodTrails()
			setTrails(true, 0.26)
			trailDisableAt = now + 0.42
		elseif markerName == "PegarIsca" then
			local hand = findLeftHand(character)
			local pos = worldPosition
				or (if hand then hand.Position else nil)
				or (if hrp then hrp.Position else Vector3.zero)
			spawnStar({
				origin = pos,
				duration = 0.36,
				maxSize = 2.3,
				color = palette.Spark,
				follow = if worldPosition then "none" else "leftHand",
			})
		elseif markerName == "IscaNoAnzol" then
			local tip = worldPosition or sampleTipPosition(character, explicitTip) or Vector3.zero
			local hookPos = if worldPosition then worldPosition else tip - Vector3.new(0, 0.9, 0)
			flashHighlightUntil = now + 0.24
			spawnStar({
				origin = hookPos,
				duration = 0.32,
				maxSize = 3.4,
				color = palette.Spark,
				follow = if worldPosition then "none" else "hook",
			})
			spawnHalo({
				origin = hookPos,
				forward = forward,
				mode = "billboard",
				duration = 0.46,
				startRadius = 0.55,
				endRadius = 3.3,
				width = 0.36,
				color = palette.Spark,
				followTip = worldPosition == nil,
			})
			burstAnchor.CFrame = CFrame.new(hookPos)
			hookSparks:Emit(14)
		elseif markerName == "ReadyTime" or markerName == "Ready" then
			auraMode = "ready"
			auraStart = now
		elseif markerName == "CargaEnergia" then
			ensureRodTrails()
			setTrails(true, 0.40)
			trailDisableAt = 0
			auraMode = "charge"
			auraStart = now
		elseif markerName == "SoltarLinha" then
			auraMode = "none"
			-- Mantém o rastro lâmina ligado por 0.18s (animação 1x) para concluir o arco crescente e dissolver
			trailDisableAt = now + 0.18

			local origin = worldPosition or sampleTipPosition(character, explicitTip) or Vector3.zero
			spawnStar({
				origin = origin,
				duration = 0.28,
				maxSize = 5.0,
				color = palette.Core,
				follow = "none",
			})

			-- 3 ondas sônicas suaves avançando em direção ao mar (-Z)
			local sonicSpecs = {
				{ color = palette.Core, startR = 0.9, endR = 5.2, travel = 4.2, dur = 0.48, w = 0.44 },
				{ color = palette.Main, startR = 0.8, endR = 4.4, travel = 7.4, dur = 0.56, w = 0.42 },
				{ color = palette.Spark, startR = 0.7, endR = 3.6, travel = 10.2, dur = 0.64, w = 0.34 },
			}
			for _, s in sonicSpecs do
				spawnHalo({
					origin = origin,
					forward = forward,
					mode = "forward",
					duration = s.dur,
					startRadius = s.startR,
					endRadius = s.endR,
					travel = s.travel,
					width = s.w,
					color = s.color,
				})
			end

			-- Onda de vento rasgando o deck ao redor dos pés
			if hrp then
				spawnHalo({
					origin = groundCenter(hrp) + Vector3.new(0, 0.14, 0),
					forward = forward,
					mode = "ground",
					duration = 0.52,
					startRadius = 1.2,
					endRadius = 6.0,
					width = 0.42,
					color = palette.Main,
				})
			end

			-- Cone de faíscas agulha disparando para frente
			burstAnchor.CFrame = safeLookAt(origin, origin + forward)
			launchSparks:Emit(22)
		elseif markerName == "SplashMar" then
			local pos = worldPosition
				or (if hrp then hrp.Position + forward * 30 - Vector3.new(0, 2, 0) else Vector3.zero)
			spawnHalo({
				origin = pos + Vector3.new(0, 0.12, 0),
				forward = forward,
				mode = "ground",
				duration = 0.72,
				startRadius = 1.4,
				endRadius = 9.5,
				width = 0.55,
				color = palette.Core,
			})
			spawnHalo({
				origin = pos + Vector3.new(0, 0.16, 0),
				forward = forward,
				mode = "ground",
				duration = 0.62,
				startRadius = 0.8,
				endRadius = 6.2,
				width = 0.42,
				color = palette.Main,
			})
			burstAnchor.CFrame = CFrame.new(pos)
			splashDrops:Emit(18)
		end
	end

	function handle:StopAura()
		auraMode = "none"
		trailDisableAt = 0
		setTrails(false, nil)
		if highlight then
			highlight.Enabled = false
		end
	end

	function handle:Destroy()
		if destroyed then
			return
		end
		destroyed = true
		auraMode = "none"
		connection:Disconnect()
		setTrails(false, nil)
		for _, inst in rodCleanup do
			inst:Destroy()
		end
		table.clear(rodCleanup)
		table.clear(activeHalos)
		table.clear(activeStars)
		folder:Destroy()
	end

	return handle
end

return AnimeCastVFX
