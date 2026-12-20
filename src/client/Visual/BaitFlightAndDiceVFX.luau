--!strict
-- Animação 3D e efeitos especiais (paleta Oceano Solar) para:
--   1) Dados da Sorte em 3D orbitando a fruta-isca em câmera lenta, travando na face decidida pelo
--      servidor com explosão sakuga + feixe de energia carregando a isca e convergindo nela.
--   2) Disparo sônico + voo estilo cometa com dupla hélice de vento sobre o mar até o splash luminoso.
--
-- Contrato (AGENTS.md seção 5): o módulo não roda nada sozinho e não decide sorte/valores (apenas anima
-- os dados informados pelo backend). Atualiza peças em lote a 30 Hz via Workspace:BulkMoveTo, com ~19 Parts
-- no total e cor trocada só quando muda. Não mexe em Terrain, Workspace.Map nem no servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dice = require(Shared.Dice)
local Zones = require(Shared.Zones)
local ModelsFolder = Shared:FindFirstChild("Models")
local DiceModelsFolder = if ModelsFolder then ModelsFolder:FindFirstChild("Dice") else nil

local BaitFlightAndDiceVFX = {}

local UPDATE_INTERVAL = 1 / 30
local PARK_CF = CFrame.new(0, -10000, 0)
local CIRCLE_BEZIER_K = (4 / 3) * math.tan(math.pi / 8)

local COLOR_CORE = Color3.fromHex("#FFFFFF")
local COLOR_MAIN = Color3.fromHex("#45E3FF")
local COLOR_EDGE = Color3.fromHex("#3B6EFF")
local COLOR_SPARK = Color3.fromHex("#FFE066")

local TIER_GLOW: { [string]: Color3 } = {
	common = Color3.fromHex("#94A3B8"),
	golden = Color3.fromHex("#FFE066"),
	diamond = Color3.fromHex("#45E3FF"),
	cosmic = Color3.fromHex("#C084FC"),
}

local ALL_FACES: { Enum.NormalId } = {
	Enum.NormalId.Front,
	Enum.NormalId.Back,
	Enum.NormalId.Left,
	Enum.NormalId.Right,
	Enum.NormalId.Top,
	Enum.NormalId.Bottom,
}

local PIP_LAYOUTS: { [number]: { Vector2 } } = {
	[1] = { Vector2.new(0.5, 0.5) },
	[2] = { Vector2.new(0.28, 0.28), Vector2.new(0.72, 0.72) },
	[3] = { Vector2.new(0.28, 0.28), Vector2.new(0.5, 0.5), Vector2.new(0.72, 0.72) },
	[4] = {
		Vector2.new(0.28, 0.28),
		Vector2.new(0.72, 0.28),
		Vector2.new(0.28, 0.72),
		Vector2.new(0.72, 0.72),
	},
	[5] = {
		Vector2.new(0.28, 0.28),
		Vector2.new(0.72, 0.28),
		Vector2.new(0.5, 0.5),
		Vector2.new(0.28, 0.72),
		Vector2.new(0.72, 0.72),
	},
	[6] = {
		Vector2.new(0.28, 0.24),
		Vector2.new(0.72, 0.24),
		Vector2.new(0.28, 0.5),
		Vector2.new(0.72, 0.5),
		Vector2.new(0.28, 0.76),
		Vector2.new(0.72, 0.76),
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

export type RollEntry = {
	tier: string,
	face: number,
}

export type DiceCallbacks = {
	OnDieLocked: ((index: number, roll: RollEntry, runningLuck: number) -> ())?,
	OnConverge: ((totalDiceLuck: number) -> ())?,
	IsCancelled: (() -> boolean)?,
}

export type FlightCallbacks = {
	OnLaunch: (() -> ())?,
	OnProgress: ((alpha: number, position: Vector3, zone: Zones.Zone) -> ())?,
	OnSplash: ((position: Vector3) -> ())?,
	IsCancelled: (() -> boolean)?,
}

export type Handle = {
	PlayDiceSequence: (
		self: Handle,
		dice: { RollEntry },
		fast: boolean,
		callbacks: DiceCallbacks?
	) -> number,
	PlayFlight: (
		self: Handle,
		target: Vector3,
		flightSeconds: number,
		fast: boolean,
		callbacks: FlightCallbacks?
	) -> (),
	Destroy: (self: Handle) -> (),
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

type DieFaceUi = {
	pips: { Frame },
	numberLabel: TextLabel,
}

type DiePartRef = {
	part: BasePart,
	relPos: Vector3,
	relRot: CFrame,
	baseSize: Vector3,
}

type DieRig = {
	root: Instance,
	part: BasePart,
	parts: { DiePartRef },
	tier: Dice.Tier,
	glowColor: Color3,
	faces: { DieFaceUi },
	shownFace: number,
	linkBeam: Beam,
	popupGui: BillboardGui,
	popupLabel: TextLabel,
	highlight: Highlight,
	lastSize: number,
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
}

type ActiveStar = {
	rig: StarburstRig,
	started: number,
	duration: number,
	origin: Vector3,
	maxSize: number,
	color: Color3,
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

local function cameraPosition(camera: Camera?, fallback: Vector3): Vector3
	local cam = camera or Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else fallback + Vector3.new(0, 4, 12)
end

-- Cria um anel circular suave (4 arcos cúbicos de Bézier × 2 camadas: halo colorido + núcleo branco).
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
	local outerSeq = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COLOR_EDGE),
		ColorSequenceKeypoint.new(0.5, COLOR_MAIN),
		ColorSequenceKeypoint.new(1, COLOR_EDGE),
	})
	local coreSeq = ColorSequence.new(COLOR_CORE)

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
		lastColor = COLOR_MAIN,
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
	color: Color3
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
			ColorSequenceKeypoint.new(0, COLOR_EDGE:Lerp(color, 0.45)),
			ColorSequenceKeypoint.new(0.5, color),
			ColorSequenceKeypoint.new(1, COLOR_EDGE:Lerp(color, 0.45)),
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

-- Estrela sakuga de 4 pontas + 4 diagonais afiladas com brilho aditivo.
local function createStarburst(name: string, parent: Instance): StarburstRig
	local part = makeAnchor(name, parent)
	local center = Instance.new("Attachment")
	center.Name = "StarCenter"
	center.Parent = part

	local tips: { Attachment } = table.create(#STAR_DIRS)
	local beams: { Beam } = table.create(#STAR_DIRS)
	local seq = ColorSequence.new(COLOR_CORE, COLOR_MAIN)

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
	light.Color = COLOR_MAIN
	light.Range = 16
	light.Brightness = 0
	light.Enabled = false
	light.Parent = part

	return {
		part = part,
		tips = tips,
		beams = beams,
		light = light,
		enabled = false,
		lastColor = COLOR_MAIN,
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

	local colorSeq: ColorSequence? = nil
	if rig.lastColor ~= color then
		rig.lastColor = color
		colorSeq = ColorSequence.new(COLOR_CORE, color)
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
	rig.light.Brightness = (1 - clamped) * 2.4
end

-- Cria um cubo de Dado da Sorte 3D com SurfaceGui reciclável nas 6 faces (sem alocar durante o giro).
local function buildDieFace(part: BasePart, normalId: Enum.NormalId, tier: Dice.Tier): DieFaceUi
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Face_" .. normalId.Name
	gui.Face = normalId
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(128, 128)
	gui.LightInfluence = 0.25
	gui.Parent = part

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = tier.Color
	bg.BackgroundTransparency = 1
	bg.BorderSizePixel = 0
	bg.ClipsDescendants = true
	bg.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 5
	stroke.Transparency = 0.55
	stroke.Color = tier.Color:Lerp(Color3.new(0, 0, 0), 0.5)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = bg

	if tier.Shine then
		local shine = Instance.new("Frame")
		shine.Name = "Shine"
		shine.AnchorPoint = Vector2.new(0.5, 0.5)
		shine.Position = UDim2.fromScale(0.62, 0.5)
		shine.Size = UDim2.fromScale(0.18, 1.65)
		shine.Rotation = 32
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BackgroundTransparency = 0.65
		shine.BorderSizePixel = 0
		shine.ZIndex = 1
		shine.Parent = bg
	end

	local pips: { Frame } = table.create(6)
	for i = 1, 6 do
		local dot = Instance.new("Frame")
		dot.Name = "Pip" .. i
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Size = UDim2.fromScale(0.2, 0.2)
		dot.BackgroundColor3 = tier.Pip
		dot.BorderSizePixel = 0
		dot.Visible = false
		dot.ZIndex = 3
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.18, 0)
		corner.Parent = dot
		dot.Parent = bg
		pips[i] = dot
	end

	local num = Instance.new("TextLabel")
	num.Name = "Number"
	num.BackgroundTransparency = 1
	num.Size = UDim2.fromScale(0.84, 0.84)
	num.Position = UDim2.fromScale(0.08, 0.08)
	num.Font = Enum.Font.FredokaOne
	num.TextScaled = true
	num.TextColor3 = tier.Pip
	num.TextStrokeTransparency = 0.45
	num.TextStrokeColor3 = Color3.fromHex("#120F1D")
	num.Visible = false
	num.ZIndex = 3
	num.Parent = bg

	return { pips = pips, numberLabel = num }
end

local function setDieFace(die: DieRig, face: number)
	if die.shownFace == face then
		return
	end
	die.shownFace = face
	local layout = PIP_LAYOUTS[face]
	for _, faceUi in die.faces do
		if layout then
			faceUi.numberLabel.Visible = false
			for i = 1, 6 do
				local pt = layout[i]
				local dot = faceUi.pips[i]
				if pt then
					dot.Position = UDim2.fromScale(pt.X, pt.Y)
					dot.Visible = true
				else
					dot.Visible = false
				end
			end
		else
			for i = 1, 6 do
				faceUi.pips[i].Visible = false
			end
			faceUi.numberLabel.Text = tostring(face)
			faceUi.numberLabel.Visible = true
		end
	end
end

local function buildVoxelDieModel(tierId: string): Model?
	if not DiceModelsFolder then
		return nil
	end
	local mod = DiceModelsFolder:FindFirstChild(tierId) or DiceModelsFolder:FindFirstChild("common")
	if not mod or not mod:IsA("ModuleScript") then
		return nil
	end
	local ok, builder = pcall(require, mod :: any)
	if not ok or type(builder) ~= "table" or type(builder.build) ~= "function" then
		return nil
	end
	local okBuild, model = pcall(builder.build, { DynamicFace = true })
	if okBuild and typeof(model) == "Instance" and model:IsA("Model") then
		return model
	end
	return nil
end

local function createDieRig(
	index: number,
	tierId: string,
	fruitCenterAtt: Attachment,
	parent: Instance
): DieRig
	local tier = Dice.get(tierId) or Dice.List[1]
	local glow = TIER_GLOW[tier.Id] or COLOR_MAIN

	local root: Instance
	local primaryPart: BasePart
	local partRefs: { DiePartRef } = {}
	local faceHostX: BasePart
	local faceHostY: BasePart
	local faceHostZ: BasePart

	local voxelModel = buildVoxelDieModel(tier.Id)
	if voxelModel and voxelModel.PrimaryPart then
		voxelModel.Name = "LuckDie3D_" .. index
		local body = voxelModel.PrimaryPart
		local invBody = body.CFrame:Inverse()
		for _, desc in voxelModel:GetDescendants() do
			if desc:IsA("WeldConstraint") then
				desc:Destroy()
			elseif desc:IsA("BasePart") then
				local rel = invBody * desc.CFrame
				desc.Anchored = true
				desc.CanCollide = false
				desc.CanQuery = false
				desc.CanTouch = false
				desc.CastShadow = false
				table.insert(partRefs, {
					part = desc,
					relPos = rel.Position,
					relRot = rel - rel.Position,
					baseSize = desc.Size,
				})
				desc.Size = desc.Size * 1.28
				desc.CFrame = PARK_CF
			end
		end
		voxelModel.Parent = parent
		root = voxelModel
		primaryPart = body
		local fx = voxelModel:FindFirstChild("FaceAxisX")
		local fy = voxelModel:FindFirstChild("FaceAxisY")
		local fz = voxelModel:FindFirstChild("FaceAxisZ")
		faceHostX = if fx and fx:IsA("BasePart") then fx else body
		faceHostY = if fy and fy:IsA("BasePart") then fy else body
		faceHostZ = if fz and fz:IsA("BasePart") then fz else body
	else
		local fallback = Instance.new("Part")
		fallback.Name = "LuckDie3D_" .. index
		fallback.Size = Vector3.one * 1.28
		fallback.CFrame = PARK_CF
		fallback.Color = tier.Color
		fallback.Material = Enum.Material.Plastic
		fallback.TopSurface = Enum.SurfaceType.Studs
		fallback.BottomSurface = Enum.SurfaceType.Inlet
		fallback.Anchored = true
		fallback.CanCollide = false
		fallback.CanQuery = false
		fallback.CanTouch = false
		fallback.CastShadow = false
		fallback.Parent = parent
		root = fallback
		primaryPart = fallback
		faceHostX = fallback
		faceHostY = fallback
		faceHostZ = fallback
		table.insert(partRefs, {
			part = fallback,
			relPos = Vector3.zero,
			relRot = CFrame.identity,
			baseSize = Vector3.one,
		})
	end

	local faces: { DieFaceUi } = table.create(#ALL_FACES)
	for i, normalId in ALL_FACES do
		local host = if normalId == Enum.NormalId.Left or normalId == Enum.NormalId.Right
			then faceHostX
			elseif normalId == Enum.NormalId.Top or normalId == Enum.NormalId.Bottom then faceHostY
			else faceHostZ
		faces[i] = buildDieFace(host, normalId, tier)
	end

	local dieAtt = Instance.new("Attachment")
	dieAtt.Name = "EnergyOrigin"
	dieAtt.Axis = Vector3.new(0, 1, 0)
	dieAtt.Parent = primaryPart

	local linkBeam = Instance.new("Beam")
	linkBeam.Name = "EnergyLink"
	linkBeam.Attachment0 = dieAtt
	linkBeam.Attachment1 = fruitCenterAtt
	linkBeam.Segments = 12
	linkBeam.FaceCamera = true
	linkBeam.LightEmission = 1
	linkBeam.LightInfluence = 0
	linkBeam.CurveSize0 = 1.6
	linkBeam.CurveSize1 = 1.2
	linkBeam.Width0 = 0.34
	linkBeam.Width1 = 0.14
	linkBeam.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COLOR_CORE),
		ColorSequenceKeypoint.new(0.45, glow),
		ColorSequenceKeypoint.new(1, COLOR_MAIN),
	})
	linkBeam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 0.85),
	})
	linkBeam.Enabled = false
	linkBeam.Parent = primaryPart

	local hl = Instance.new("Highlight")
	hl.Name = "DieGlow"
	hl.Adornee = root
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillColor = glow
	hl.FillTransparency = 0.86
	hl.OutlineColor = glow
	hl.OutlineTransparency = 0.25
	hl.Enabled = false
	hl.Parent = root

	local popupGui = Instance.new("BillboardGui")
	popupGui.Name = "DiePopup"
	popupGui.Adornee = primaryPart
	popupGui.Size = UDim2.fromScale(2.6, 1.3)
	popupGui.StudsOffset = Vector3.new(0, 1.25, 0)
	popupGui.AlwaysOnTop = true
	popupGui.LightInfluence = 0
	popupGui.Enabled = false
	popupGui.Parent = primaryPart

	local popupLabel = Instance.new("TextLabel")
	popupLabel.Name = "Text"
	popupLabel.BackgroundTransparency = 1
	popupLabel.Size = UDim2.fromScale(1, 1)
	popupLabel.Font = Enum.Font.FredokaOne
	popupLabel.TextScaled = true
	popupLabel.TextColor3 = tier.Color
	popupLabel.TextStrokeTransparency = 0.1
	popupLabel.TextStrokeColor3 = Color3.fromHex("#120F1D")
	popupLabel.Text = ""
	popupLabel.Parent = popupGui

	local rig: DieRig = {
		root = root,
		part = primaryPart,
		parts = partRefs,
		tier = tier,
		glowColor = glow,
		faces = faces,
		shownFace = -1,
		linkBeam = linkBeam,
		popupGui = popupGui,
		popupLabel = popupLabel,
		highlight = hl,
		lastSize = 1.28,
	}
	setDieFace(rig, tier.Faces[1] or 1)
	return rig
end

-- Cria vórtice de 2 fitas helicoidais ao redor da fruta durante o slow-mo.
local function createFruitVortex(parent: Instance): (Part, { Beam })
	local anchor = makeAnchor("FruitVortexAnchor", parent)
	local beams: { Beam } = table.create(2)
	for i = 1, 2 do
		local a0 = (i - 1) * math.pi
		local a1 = a0 + 2.6
		local r = 1.65

		local bot = Instance.new("Attachment")
		bot.Name = "VBot" .. i
		bot.CFrame = CFrame.fromMatrix(
			Vector3.new(math.cos(a0) * r, -1.0, math.sin(a0) * r),
			Vector3.new(-math.sin(a0), 0.35, math.cos(a0)).Unit,
			Vector3.yAxis
		)
		bot.Parent = anchor

		local top = Instance.new("Attachment")
		top.Name = "VTop" .. i
		top.CFrame = CFrame.fromMatrix(
			Vector3.new(math.cos(a1) * r, 1.0, math.sin(a1) * r),
			Vector3.new(-math.sin(a1), 0.35, math.cos(a1)).Unit,
			Vector3.yAxis
		)
		top.Parent = anchor

		local beam = Instance.new("Beam")
		beam.Name = "VortexRibbon" .. i
		beam.Attachment0 = bot
		beam.Attachment1 = top
		beam.Segments = 16
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.CurveSize0 = 2.4
		beam.CurveSize1 = 2.4
		beam.Width0 = 0.22
		beam.Width1 = 0.22
		beam.Color = if i == 1
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, COLOR_EDGE),
				ColorSequenceKeypoint.new(0.5, COLOR_MAIN),
				ColorSequenceKeypoint.new(1, COLOR_CORE),
			})
			else ColorSequence.new({
				ColorSequenceKeypoint.new(0, COLOR_MAIN),
				ColorSequenceKeypoint.new(0.5, COLOR_SPARK),
				ColorSequenceKeypoint.new(1, COLOR_CORE),
			})
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.15),
			NumberSequenceKeypoint.new(0.75, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Enabled = false
		beam.Parent = anchor
		beams[i] = beam
	end
	return anchor, beams
end

local function makeSpeedEmitter(
	name: string,
	parent: Instance,
	colorSeq: ColorSequence,
	sizePeak: number,
	squash: number,
	speed: NumberRange,
	lifetime: NumberRange,
	spread: Vector2,
	drag: number,
	accel: Vector3,
	direction: Enum.NormalId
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
	e.EmissionDirection = direction
	e.Rate = 0
	e.Enabled = true
	e.Parent = parent
	return e
end

-- Cria o controlador visual para a sequência de Dados 3D + voo da fruta até o mar.
-- params:
--   Fruit: BasePart         — peça da fruta-isca já criada pelo backend
--   Start: Vector3?         — posição inicial no ar (padrão: Fruit.Position)
--   Direction: Vector3?     — direção horizontal do arremesso (padrão: (0, 0, -1))
--   Camera: Camera?         — câmera a controlar (padrão: Workspace.CurrentCamera)
--   ControlCamera: boolean? — se true (padrão), anima câmera cinema durante dados e voo
--   Parent: Instance?       — container do folder de VFX (padrão: Workspace)
function BaitFlightAndDiceVFX.Create(params: { [string]: any }): Handle
	local opts = params or {}
	local fruit: BasePart? = if typeof(opts.Fruit) == "Instance" and opts.Fruit:IsA("BasePart")
		then opts.Fruit
		else nil
	local startPos: Vector3 = if typeof(opts.Start) == "Vector3"
		then opts.Start
		elseif fruit then fruit.Position
		else Vector3.new(0, 7, -96)
	local rawDir: Vector3 = if typeof(opts.Direction) == "Vector3"
		then Vector3.new(opts.Direction.X, 0, opts.Direction.Z)
		else Vector3.new(0, 0, -1)
	local direction = if rawDir.Magnitude > 0.01 then rawDir.Unit else Vector3.new(0, 0, -1)
	local side = direction:Cross(Vector3.yAxis).Unit
	local camera: Camera? = if typeof(opts.Camera) == "Instance" and opts.Camera:IsA("Camera")
		then opts.Camera
		else Workspace.CurrentCamera
	local controlCamera = opts.ControlCamera ~= false
	local parentInstance: Instance = if typeof(opts.Parent) == "Instance" then opts.Parent else Workspace

	local folder = Instance.new("Folder")
	folder.Name = "BaitFlightAndDiceVFX"
	folder.Parent = parentInstance

	-- Acessórios ligados à fruta (limpos em Destroy)
	local fruitCleanup: { Instance } = {}
	local fruitCenterAtt = Instance.new("Attachment")
	fruitCenterAtt.Name = "DiceEnergyTarget"
	fruitCenterAtt.Parent = if fruit then fruit else makeAnchor("FruitFallback", folder)
	if fruit then
		table.insert(fruitCleanup, fruitCenterAtt)
	end

	local fruitHighlight: Highlight? = nil
	local cometTrail: Trail? = nil
	local fruitSparks: ParticleEmitter? = nil

	if fruit then
		local hl = Instance.new("Highlight")
		hl.Name = "FruitAuraHighlight"
		hl.Adornee = fruit
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor = COLOR_MAIN
		hl.FillTransparency = 0.86
		hl.OutlineColor = COLOR_MAIN
		hl.OutlineTransparency = 0.25
		hl.Enabled = true
		hl.Parent = folder
		fruitHighlight = hl

		local tTop = Instance.new("Attachment")
		tTop.Name = "CometTop"
		tTop.Position = Vector3.new(0, 0.9, 0)
		tTop.Parent = fruit
		local tBot = Instance.new("Attachment")
		tBot.Name = "CometBot"
		tBot.Position = Vector3.new(0, -0.9, 0)
		tBot.Parent = fruit

		local trail = Instance.new("Trail")
		trail.Name = "OceanCometTrail"
		trail.Attachment0 = tTop
		trail.Attachment1 = tBot
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.Lifetime = 0.42
		trail.MinLength = 0.1
		trail.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLOR_CORE),
			ColorSequenceKeypoint.new(0.28, COLOR_MAIN),
			ColorSequenceKeypoint.new(0.75, COLOR_EDGE),
			ColorSequenceKeypoint.new(1, COLOR_EDGE),
		})
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.0),
			NumberSequenceKeypoint.new(0.55, 0.65),
			NumberSequenceKeypoint.new(1, 0),
		})
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.5, 0.22),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.Enabled = false
		trail.Parent = fruit
		cometTrail = trail

		local sparks = makeSpeedEmitter(
			"CometSparks",
			fruit,
			ColorSequence.new({
				ColorSequenceKeypoint.new(0, COLOR_CORE),
				ColorSequenceKeypoint.new(0.45, COLOR_MAIN),
				ColorSequenceKeypoint.new(1, COLOR_SPARK),
			}),
			0.42,
			1.8,
			NumberRange.new(10, 18),
			NumberRange.new(0.22, 0.38),
			Vector2.new(35, 35),
			3,
			Vector3.zero,
			Enum.NormalId.Back
		)
		sparks.Rate = 0
		fruitSparks = sparks

		table.insert(fruitCleanup, tTop)
		table.insert(fruitCleanup, tBot)
		table.insert(fruitCleanup, trail)
		table.insert(fruitCleanup, sparks)
	end

	-- Dupla hélice de vento orbitando a fruta durante o voo (2 Parts com Trail fino)
	local helixNodes: { Part } = table.create(2)
	local helixTrails: { Trail } = table.create(2)
	for i = 1, 2 do
		local node = makeAnchor("HelixNode" .. i, folder)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.18, 0)
		a0.Parent = node
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.18, 0)
		a1.Parent = node

		local tr = Instance.new("Trail")
		tr.Name = "HelixTrail" .. i
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.Lifetime = 0.36
		tr.MinLength = 0.08
		tr.Color = if i == 1
			then ColorSequence.new(COLOR_CORE, COLOR_MAIN)
			else ColorSequence.new(COLOR_SPARK, COLOR_MAIN)
		tr.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0),
		})
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.08),
			NumberSequenceKeypoint.new(1, 1),
		})
		tr.Enabled = false
		tr.Parent = node
		helixNodes[i] = node
		helixTrails[i] = tr
	end

	-- Vórtice de slow-mo + aura da fruta + pools de halos, estrelas e emissores de impacto
	local vortexAnchor, vortexBeams = createFruitVortex(folder)
	local fruitHalo = createHaloRing("FruitAuraHalo", folder)
	local haloPool: { HaloRing } = table.create(6)
	for i = 1, 6 do
		haloPool[i] = createHaloRing("BurstHalo" .. i, folder)
	end
	local starPool: { StarburstRig } = table.create(2)
	for i = 1, 2 do
		starPool[i] = createStarburst("SakugaStar" .. i, folder)
	end

	local burstAnchor = makeAnchor("ImpactBurstAnchor", folder)
	local launchNeedles = makeSpeedEmitter(
		"LaunchNeedles",
		burstAnchor,
		ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLOR_CORE),
			ColorSequenceKeypoint.new(0.45, COLOR_MAIN),
			ColorSequenceKeypoint.new(1, COLOR_SPARK),
		}),
		0.56,
		1.85,
		NumberRange.new(20, 36),
		NumberRange.new(0.28, 0.52),
		Vector2.new(30, 30),
		3.2,
		Vector3.zero,
		Enum.NormalId.Front
	)
	local splashArc = makeSpeedEmitter(
		"SplashArc",
		burstAnchor,
		ColorSequence.new(COLOR_CORE, COLOR_MAIN),
		0.7,
		1.45,
		NumberRange.new(16, 28),
		NumberRange.new(0.45, 0.72),
		Vector2.new(40, 40),
		1.4,
		Vector3.new(0, -45, 0),
		Enum.NormalId.Top
	)

	local destroyed = false
	local diceRigs: { DieRig } = {}
	local activeHalos: { ActiveHalo } = {}
	local activeStars: { ActiveStar } = {}
	local moveParts: { BasePart } = {}
	local moveCFrames: { CFrame } = {}
	local currentFruitPos = startPos

	local function borrowHalo(): HaloRing?
		for _, ring in haloPool do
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
		})
	end

	local function spawnStar(origin: Vector3, duration: number, maxSize: number, color: Color3)
		local rig = borrowStar()
		if not rig then
			return
		end
		setStarEnabled(rig, true)
		table.insert(activeStars, {
			rig = rig,
			started = os.clock(),
			duration = duration,
			origin = origin,
			maxSize = maxSize,
			color = color,
		})
	end

	local function queueMove(part: BasePart, cf: CFrame)
		table.insert(moveParts, part)
		table.insert(moveCFrames, cf)
	end

	local function stepPools(now: number)
		local writeH = 1
		for i = 1, #activeHalos do
			local item = activeHalos[i]
			local u = (now - item.started) / item.duration
			if u >= 1 then
				setHaloEnabled(item.ring, false)
				item.ring.inUse = false
				queueMove(item.ring.part, PARK_CF)
			else
				local ease = u ^ 0.65
				local r = item.startRadius + (item.endRadius - item.startRadius) * ease
				local center = if item.travel ~= 0
					then item.origin + item.forward * (ease * item.travel)
					else item.origin
				local cf: CFrame
				if item.mode == "billboard" then
					cf = safeLookAt(center, cameraPosition(camera, center))
						* CFrame.Angles(math.pi / 2, now * 3, 0)
				elseif item.mode == "forward" then
					cf = safeLookAt(center, center + item.forward) * CFrame.Angles(math.pi / 2, now * 2.5, 0)
				else
					cf = CFrame.new(center) * CFrame.Angles(0, now * 1.8, 0)
				end
				updateHaloVisual(item.ring, r, item.width * (1 - u * 0.65), 0.08 + u * 0.92, item.color)
				queueMove(item.ring.part, cf)
				activeHalos[writeH] = item
				writeH += 1
			end
		end
		for i = writeH, #activeHalos do
			activeHalos[i] = nil
		end

		local writeS = 1
		for i = 1, #activeStars do
			local item = activeStars[i]
			local u = (now - item.started) / item.duration
			if u >= 1 then
				setStarEnabled(item.rig, false)
				item.rig.inUse = false
				queueMove(item.rig.part, PARK_CF)
			else
				local pop = math.sin(u * math.pi)
				updateStarVisual(item.rig, item.maxSize * pop, u * 0.88, item.color)
				queueMove(item.rig.part, safeLookAt(item.origin, cameraPosition(camera, item.origin)))
				activeStars[writeS] = item
				writeS += 1
			end
		end
		for i = writeS, #activeStars do
			activeStars[i] = nil
		end
	end

	local function flushMoves()
		if #moveParts > 0 then
			Workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(moveParts)
			table.clear(moveCFrames)
		end
	end

	local function clearDiceRigs()
		for _, rig in diceRigs do
			rig.root:Destroy()
		end
		table.clear(diceRigs)
	end

	local function parkDieRig(rig: DieRig)
		for _, ref in rig.parts do
			queueMove(ref.part, PARK_CF)
		end
	end

	local function moveDieRig(rig: DieRig, cf: CFrame, size: number)
		local rescale = math.abs(rig.lastSize - size) > 0.015
		if rescale then
			rig.lastSize = size
		end
		for _, ref in rig.parts do
			if rescale then
				ref.part.Size = ref.baseSize * size
			end
			queueMove(ref.part, cf * CFrame.new(ref.relPos * size) * ref.relRot)
		end
	end

	local function setVortexVisible(visible: boolean)
		for _, b in vortexBeams do
			b.Enabled = visible
		end
		setHaloEnabled(fruitHalo, visible)
		if not visible then
			queueMove(vortexAnchor, PARK_CF)
			queueMove(fruitHalo.part, PARK_CF)
		end
	end

	local handle: Handle = {} :: any

	function handle:PlayDiceSequence(dice: { RollEntry }, fast: boolean, callbacks: DiceCallbacks?): number
		if destroyed then
			return 1
		end
		local cb = callbacks or ({} :: DiceCallbacks)
		local function cancelled(): boolean
			return destroyed or (cb.IsCancelled ~= nil and cb.IsCancelled())
		end

		local count = #dice
		if count == 0 then
			return 1
		end

		if fast then
			local luck = 1
			for i, roll in dice do
				local face = tonumber(roll.face) or 1
				luck *= face
				if cb.OnDieLocked then
					cb.OnDieLocked(i, roll, luck)
				end
			end
			if cb.OnConverge then
				cb.OnConverge(luck)
			end
			return luck
		end

		clearDiceRigs()
		for i, roll in dice do
			table.insert(diceRigs, createDieRig(i, tostring(roll.tier), fruitCenterAtt, folder))
		end

		setVortexVisible(true)

		local slotDuration = math.clamp(2.35 / math.max(1, count), 0.45, 0.72)
		local diceStart = 0.24
		local absorbStart = diceStart + count * slotDuration + 0.14
		local absorbDuration = 0.48
		local totalDuration = absorbStart + absorbDuration

		local locked: { boolean } = table.create(count, false)
		local runningLuck = 1
		local convergeFired = false

		local t0 = os.clock()
		local lastPoolStep = 0
		local prevFrame = t0

		while true do
			if cancelled() then
				setVortexVisible(false)
				clearDiceRigs()
				flushMoves()
				return runningLuck
			end

			local now = os.clock()
			local dt = math.min(now - prevFrame, 0.05)
			prevFrame = now
			local elapsed = now - t0
			if elapsed >= totalDuration then
				break
			end

			-- Posição da fruta em slow-mo (pairando suavemente à frente da doca)
			currentFruitPos = startPos
				+ direction * (elapsed * 0.85)
				+ Vector3.new(0, math.sin(elapsed * 2.4) * 0.22, 0)

			-- Câmera suavizada (começa de onde está, sem grudar nem dar tranco na transição do backend)
			if controlCamera and camera then
				local sway = math.sin(elapsed * 0.75) * 1.4
				local targetCamPos = currentFruitPos - direction * 9.4 + side * sway + Vector3.new(0, 1.85, 0)
				local targetCF = CFrame.lookAt(targetCamPos, currentFruitPos + Vector3.new(0, 1.1, 0))
				local camAlpha = 1 - math.exp(-dt * 8)
				camera.CFrame = camera.CFrame:Lerp(targetCF, camAlpha)
				camera.FieldOfView += (54 - camera.FieldOfView) * camAlpha
			end

			-- Tudo que a câmera acompanha (fruta, vórtice, halo e dados 3D) move a cada quadro (1 BulkMoveTo/quadro)
			table.clear(moveParts)
			table.clear(moveCFrames)

			local lockedCount = 0
			for i = 1, count do
				if locked[i] then
					lockedCount += 1
				end
			end
			local charge = lockedCount / count

			if fruit then
				queueMove(fruit, CFrame.new(currentFruitPos) * CFrame.Angles(elapsed * 1.2, elapsed * 1.8, 0))
			end
			if fruitHighlight then
				fruitHighlight.Enabled = true
				fruitHighlight.OutlineTransparency = math.clamp(0.45 - charge * 0.35, 0.05, 0.7)
				fruitHighlight.FillTransparency = math.clamp(0.92 - charge * 0.16, 0.72, 0.96)
			end
			queueMove(
				vortexAnchor,
				CFrame.new(currentFruitPos) * CFrame.Angles(0, elapsed * (3.6 + charge * 3.0), 0)
			)
			updateHaloVisual(
				fruitHalo,
				1.35 + charge * 0.95,
				0.26 + charge * 0.14,
				0.45 - charge * 0.28,
				COLOR_MAIN
			)
			queueMove(
				fruitHalo.part,
				safeLookAt(currentFruitPos, cameraPosition(camera, currentFruitPos))
					* CFrame.Angles(math.pi / 2, elapsed * 2.4, 0)
			)

			-- Atualiza cada dado 3D a cada quadro (mesmo ritmo e easings do preview HTML)
			local camPos = cameraPosition(camera, currentFruitPos)
			for i, rig in diceRigs do
				local roll = dice[i]
				local faceVal = tonumber(roll.face) or 1
				local tStart = diceStart + (i - 1) * slotDuration
				local tLock = tStart + slotDuration * 0.52
				local spread = (i - (count + 1) / 2) * 2.45
				local restPos = currentFruitPos
					+ side * spread
					+ Vector3.new(0, 2.35 + math.sin(elapsed * 3 + i) * 0.14, 0)
					+ direction * 0.5

				if elapsed < tStart - 0.08 then
					parkDieRig(rig)
				elseif elapsed < tLock then
					local ru = math.clamp((elapsed - tStart) / math.max(0.01, tLock - tStart), 0, 1)
					local pos = restPos + Vector3.new(0, math.sin(ru * math.pi) * 2.3, 0)
					local size = 1.28
						* (
							if elapsed < tStart
								then math.clamp((elapsed - (tStart - 0.08)) / 0.08, 0.1, 1)
								else 1 + math.sin(ru * math.pi) * 0.16
						)
					local facesList = rig.tier.Faces
					local previewFace = facesList[(math.floor(elapsed * 22 + i) % #facesList) + 1]
					setDieFace(rig, previewFace)
					rig.highlight.Enabled = true
					moveDieRig(rig, CFrame.new(pos) * CFrame.Angles(ru * 12.5 + i, ru * 15.5, ru * 9.2), size)
				elseif elapsed < absorbStart then
					if not locked[i] then
						locked[i] = true
						runningLuck *= faceVal
						setDieFace(rig, faceVal)
						rig.linkBeam.Enabled = true
						rig.popupLabel.Text = "x" .. tostring(faceVal) .. "!"
						rig.popupGui.Enabled = true
						spawnStar(restPos, 0.34, 3.6, rig.glowColor)
						spawnHalo({
							origin = restPos,
							forward = direction,
							mode = "billboard",
							duration = 0.42,
							startRadius = 0.8,
							endRadius = 2.8,
							width = 0.34,
							color = rig.glowColor,
						})
						if cb.OnDieLocked then
							cb.OnDieLocked(i, roll, runningLuck)
						end
					end
					local lu = math.clamp((elapsed - tLock) / 0.28, 0, 1)
					local size = 1.28 * (1 + math.sin(lu * math.pi) * 0.34 * (1 - lu))
					local popU = math.clamp((elapsed - tLock) / 0.72, 0, 1)
					rig.popupGui.StudsOffset = Vector3.new(0, 1.2 + popU * 1.2, 0)
					rig.popupLabel.TextTransparency = popU * popU
					rig.popupLabel.TextStrokeTransparency = 0.1 + popU * 0.9
					if popU >= 0.99 then
						rig.popupGui.Enabled = false
					end
					local faceCam = safeLookAt(restPos, camPos)
						* CFrame.Angles(
							math.sin(elapsed * 3 + i) * 0.08,
							math.sin(elapsed * 2.2 + i) * 0.12,
							0
						)
					moveDieRig(rig, faceCam, size)
				else
					if not convergeFired then
						convergeFired = true
						spawnStar(currentFruitPos, absorbDuration * 0.94, 4.6, COLOR_CORE)
						if cb.OnConverge then
							cb.OnConverge(runningLuck)
						end
					end
					rig.popupGui.Enabled = false
					local au = math.clamp((elapsed - absorbStart) / absorbDuration, 0, 1)
					local ease = au * au * au
					local swirl = au * 4.5 + i * 1.5
					local pos = restPos:Lerp(currentFruitPos, ease)
						+ side * (math.cos(swirl) * (1 - ease) * 0.7)
						+ Vector3.new(0, math.sin(swirl) * (1 - ease) * 0.5, 0)
					local size = math.max(0.12, 1.28 * (1 - ease * 0.88))
					moveDieRig(rig, CFrame.new(pos) * CFrame.Angles(au * 7, au * 9, 0), size)
				end
			end

			-- Anéis e estrelas pontuais fora do alvo da câmera seguem a 30 Hz no mesmo BulkMoveTo
			if now - lastPoolStep >= UPDATE_INTERVAL then
				lastPoolStep = now
				stepPools(now)
			end
			flushMoves()

			RunService.RenderStepped:Wait()
		end

		setVortexVisible(false)
		clearDiceRigs()
		-- Encerra bursts residuais da fase dos dados para nada ficar congelado durante a pausa antes do voo
		stepPools(os.clock() + 10)
		flushMoves()
		return runningLuck
	end

	function handle:PlayFlight(
		target: Vector3,
		flightSeconds: number,
		fast: boolean,
		callbacks: FlightCallbacks?
	)
		if destroyed then
			return
		end
		local cb = callbacks or ({} :: FlightCallbacks)
		local function cancelled(): boolean
			return destroyed or (cb.IsCancelled ~= nil and cb.IsCancelled())
		end

		local from = if fruit then fruit.Position else currentFruitPos
		local flat = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		local flyDir = if flat.Magnitude > 0.1 then flat.Unit else direction
		local flySide = flyDir:Cross(Vector3.yAxis).Unit
		local arc = math.clamp((target - from).Magnitude * 0.12, 8, 56)
		local duration = math.clamp(flightSeconds, 0.4, 4.2)

		-- Disparo sônico: estrela sakuga + 3 ondas sônicas suaves + cone de agulhas
		if cb.OnLaunch then
			cb.OnLaunch()
		end
		if not fast then
			spawnStar(from, 0.28, 6.2, COLOR_CORE)
			local sonicSpecs = {
				{ color = COLOR_CORE, startR = 1.0, endR = 5.4, travel = 4.2, dur = 0.48, w = 0.46 },
				{ color = COLOR_MAIN, startR = 0.9, endR = 4.6, travel = 7.6, dur = 0.56, w = 0.42 },
				{ color = COLOR_SPARK, startR = 0.8, endR = 3.8, travel = 10.6, dur = 0.64, w = 0.34 },
			}
			for _, s in sonicSpecs do
				spawnHalo({
					origin = from,
					forward = flyDir,
					mode = "forward",
					duration = s.dur,
					startRadius = s.startR,
					endRadius = s.endR,
					travel = s.travel,
					width = s.w,
					color = s.color,
				})
			end
			burstAnchor.CFrame = safeLookAt(from, from + flyDir)
			launchNeedles:Emit(22)
		end

		if cometTrail then
			cometTrail.Enabled = true
		end
		if fruitSparks then
			fruitSparks.Rate = if fast then 12 else 36
		end
		for i = 1, 2 do
			helixNodes[i].CFrame = CFrame.new(from)
			helixTrails[i].Enabled = not fast
		end

		local t0 = os.clock()
		local lastPoolStep = 0
		local prevFrame = t0
		while true do
			if cancelled() then
				break
			end
			local now = os.clock()
			local dt = math.min(now - prevFrame, 0.05)
			prevFrame = now
			local u = math.clamp((now - t0) / duration, 0, 1)
			-- Curva suave de voo: arranque forte no disparo e chegada macia no splash
			local alpha = 1 - (1 - u) * (1 - u)
			local pos = from:Lerp(target, alpha) + Vector3.new(0, 4 * arc * alpha * (1 - alpha), 0)
			currentFruitPos = pos

			-- Câmera persegue suavemente (começa de onde está, sem grudar nem dar tranco)
			if controlCamera and camera then
				local sideOffset = math.sin(alpha * math.pi) * 4.2 + 2.0
				local targetCamPos = pos - flyDir * 11.5 + flySide * sideOffset + Vector3.new(0, 3.4, 0)
				local targetCF = CFrame.lookAt(targetCamPos, pos + flyDir * 14 - Vector3.new(0, 0.5, 0))
				local camAlpha = 1 - math.exp(-dt * 9)
				camera.CFrame = camera.CFrame:Lerp(targetCF, camAlpha)
				local targetFov = 76 - alpha * 10
				camera.FieldOfView += (targetFov - camera.FieldOfView) * camAlpha
			end

			if cb.OnProgress then
				cb.OnProgress(alpha, pos, Zones.forDistance(Zones.seaDistance(pos)))
			end

			-- Fruta e nós da dupla hélice atualizam a cada quadro (1 BulkMoveTo/quadro)
			table.clear(moveParts)
			table.clear(moveCFrames)
			if fruit then
				queueMove(fruit, CFrame.new(pos) * CFrame.Angles(alpha * 16, alpha * 11, 0))
			end
			if not fast then
				local ang = (now - t0) * 24
				local r = 0.85 * math.sin(math.clamp(alpha * 1.1, 0.1, 0.95) * math.pi)
				local upOffset = Vector3.new(0, math.sin(ang) * r, 0)
				local sideOff = flySide * (math.cos(ang) * r)
				queueMove(helixNodes[1], CFrame.new(pos + sideOff + upOffset))
				queueMove(helixNodes[2], CFrame.new(pos - sideOff - upOffset))
			end

			-- Anéis sônicos e estrelas pontuais que não seguem a fruta continuam a 30 Hz
			if now - lastPoolStep >= UPDATE_INTERVAL or u >= 1 then
				lastPoolStep = now
				stepPools(now)
			end
			flushMoves()

			if u >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end

		if cometTrail then
			cometTrail.Enabled = false
		end
		if fruitSparks then
			fruitSparks.Rate = 0
		end
		for i = 1, 2 do
			helixTrails[i].Enabled = false
		end
		if fruitHighlight then
			fruitHighlight.Enabled = false
		end

		if cancelled() then
			return
		end

		-- Splash luminoso no mar (estrela + 2 anéis suaves + arco de gotas)
		spawnStar(target + Vector3.new(0, 1.4, 0), 0.3, 6.8, COLOR_CORE)
		spawnHalo({
			origin = target + Vector3.new(0, 0.16, 0),
			forward = flyDir,
			mode = "ground",
			duration = 0.72,
			startRadius = 1.6,
			endRadius = 12.5,
			width = 0.58,
			color = COLOR_CORE,
		})
		spawnHalo({
			origin = target + Vector3.new(0, 0.2, 0),
			forward = flyDir,
			mode = "ground",
			duration = 0.62,
			startRadius = 0.9,
			endRadius = 8.5,
			width = 0.44,
			color = COLOR_MAIN,
		})
		burstAnchor.CFrame = CFrame.new(target)
		splashArc:Emit(if fast then 10 else 22)

		if cb.OnSplash then
			cb.OnSplash(target)
		end

		-- Deixa os anéis do splash expandirem suavemente enquanto o próximo passo da cinemática começa
		local tailDuration = if fast then 0.12 else 0.45
		local splashStart = os.clock()
		local splashLast = 0
		while os.clock() - splashStart < tailDuration do
			if cancelled() then
				break
			end
			local now = os.clock()
			if now - splashLast >= UPDATE_INTERVAL then
				splashLast = now
				table.clear(moveParts)
				table.clear(moveCFrames)
				stepPools(now)
				flushMoves()
			end
			RunService.RenderStepped:Wait()
		end
	end

	function handle:Destroy()
		if destroyed then
			return
		end
		destroyed = true
		clearDiceRigs()
		for _, inst in fruitCleanup do
			if inst.Parent then
				inst:Destroy()
			end
		end
		table.clear(fruitCleanup)
		table.clear(activeHalos)
		table.clear(activeStars)
		folder:Destroy()
	end

	return handle
end

return BaitFlightAndDiceVFX
