--!strict
-- Cutscene de captura da Amaterasu, a Imperatriz das Cerejeiras (só visual, no cliente). Não roda sozinha: o
-- controller chama Play(), que espera até o fim. Sequência: a fruta cai e a água vira um espelho → olhos no
-- reflexo, e nada em cima da água → nove aparições de luz → a verdadeira surge flutuando e abre as caudas →
-- anda até a fruta, agarra com a cauda e puxa a linha → salta por cima do jogador e vira pétalas → aparece num
-- galho gigante com a lua e o nome. Não pede clique do jogador.
-- Tempos (quadros de 30 por segundo) e câmeras vêm da prévia tools/blender/divine_fox_cine2.py.
-- O cenário é montado bem acima do mapa, com céu próprio. O reflexo é um truque: cópias de cabeça para baixo
-- sob uma lâmina de água translúcida (malha não pode ser espelhada, então a raposa do espelho é girada).
-- Reduced = true (animações desligadas ou menos movimento) corta os clarões e quase todo o tremor.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cena1 = require(Shared.Animations.AmaterasuCena1) :: any
local Cena2 = require(Shared.Animations.AmaterasuCena2) :: any
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)
local SakuraTree = require(Shared.Models.Map.SakuraTree)
local BoneAnimator = require(script.Parent.BoneAnimator)
local LeviathanCatch = require(script.Parent.LeviathanCatch)

local FoxCatch = {}

local TEMPLATE_ID = "divine_fox"
local STAGE_HEIGHT = 900
local HIDDEN = CFrame.new(0, 6000, 0) -- lugar do que está escondido
local FPS = 30
local VOXEL = 0.1

-- Quadros
local SPLASH, STILL, PETAL = 24, 92, 118
local S2, EYES, UP, BACK, FULL, WINK, VANISH = 150, 178, 212, 250, 256, 296, 308
local S3, ORBIT, RUN, JUMP, BLAST = 332, 345, 392, 456, 474
local S4, GROW, OPEN, FAN, HALO, STORM, DOWN = 480, 492, 566, 582, 606, 628, 664
local S5, SNIFF, STARE, GRAB, PULL2, LEAP = 692, 772, 806, 832, 872, 908
local OVER, FINAL, TITLE, END = 946, 970, 996, 1100

local STEP, STRIDE = 32, 1.35 -- andar da raposa (tools/blender/divine_fox_anim.py)
local SPEED = 2 * STRIDE / 0.62 / 64 -- studs por quadro
local WALKED = SPEED * (SNIFF - S5)
-- pata: posição de descanso e fase do passo
local PAWS = {
	{ x = 0.8, y = -1.8, phase = 0.75 },
	{ x = -0.8, y = -1.8, phase = 0.25 },
	{ x = 0.8, y = 2.5, phase = 0.5 },
	{ x = -0.8, y = 2.5, phase = 0 },
}

-- Eixos da prévia: x = direita da tela, y = para dentro da tela, z = altura
local FRUIT_A = Vector3.new(0, 0, 0.25)
local FRUIT_B = Vector3.new(1.5, -10.6, 0.25)
local BRANCH = Vector3.new(0, 0, 130)
local DOCK_Y, DECK = -19.5, 1.6

local function hex(value: string): Color3
	return Color3.fromHex(value)
end
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local PINKS = { hex("#FF8AC4"), hex("#FFC2E0"), hex("#F47BB8"), hex("#FF9AD2"), hex("#FFE3F2") }
local RING, LILAC = hex("#FF8AD0"), hex("#A98CF2")
local GHOSTS = { hex("#A34C7C"), hex("#7C66A6"), hex("#8F7F8C") }
local LID_COLORS: { [string]: Color3 } = { lilac = LILAC, black = hex("#1B0F2B"), eyeG = hex("#FF2E55") }
local TAU = math.pi * 2

---------------------------------------------------------------------
-- Utilitários
---------------------------------------------------------------------

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function outBack(t: number): number
	local u = math.clamp(t, 0, 1) - 1
	return 1 + 2.2 * u * u * u + 1.2 * u * u
end

-- Valor por pontos { tempo, valor, tempo, valor... }; hard = sem suavizar
local function keys(t: number, points: { number }, hard: boolean?): number
	if t <= points[1] then
		return points[2]
	end
	for i = 1, #points - 2, 2 do
		local a, va, b, vb = points[i], points[i + 1], points[i + 2], points[i + 3]
		if t <= b then
			local u = (t - a) / (b - a)
			return va + (vb - va) * (if hard then u else smooth(u))
		end
	end
	return points[#points]
end

local function V(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function block(parent: Instance, size: Vector3, color: Color3, neon: boolean?): Part
	local part = Instance.new("Part")
	part.Size = size
	part.Color = color
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- Lente da prévia (mm, sensor de 36 mm na horizontal) → FieldOfView, que é vertical no Roblox.
local function fieldOfView(cam: Camera, lens: number): number
	local size = cam.ViewportSize
	local aspect = math.clamp(size.X / math.max(size.Y, 1), 0.8, 16 / 9)
	return math.deg(2 * math.atan(18 / lens / aspect))
end

---------------------------------------------------------------------
-- Palco: posição, espelho e grupos de peças
---------------------------------------------------------------------

type Group = {
	parts: { BasePart },
	twins: { [number]: BasePart }, -- cópia do reflexo de cada peça que reflete, pelo índice da peça
	offsets: { CFrame },
	sizes: { Vector3 },
	hidden: boolean,
}

local function newStage(parent: Instance, origin: Vector3)
	local stage = {}

	-- eixos da prévia → Roblox (a raposa olha para -Z e a câmera fica em -Z)
	function stage.world(v: Vector3): Vector3
		return origin + Vector3.new(-v.X, v.Z, v.Y)
	end

	-- O mesmo CFrame visto no espelho d'água. Peças e a raposa são simétricas em X, então trocar o lado
	-- mantém a rotação válida.
	function stage.mirror(cf: CFrame): CFrame
		local p, x, y, z = cf.Position, cf.XVector, cf.YVector, cf.ZVector
		return CFrame.fromMatrix(
			Vector3.new(p.X, 2 * origin.Y - p.Y, p.Z),
			Vector3.new(-x.X, x.Y, -x.Z),
			Vector3.new(y.X, -y.Y, y.Z),
			Vector3.new(z.X, -z.Y, z.Z)
		)
	end

	-- peça parada, com reflexo opcional. size e pos nos eixos da prévia.
	function stage.box(pos: Vector3, size: Vector3, color: Color3, neon: boolean?, reflect: boolean?): Part
		local part = block(parent, Vector3.new(size.X, size.Z, size.Y), color, neon)
		part.CFrame = CFrame.new(stage.world(pos))
		if reflect then
			local twin = part:Clone()
			twin.CFrame = stage.mirror(part.CFrame)
			twin.Parent = parent
		end
		return part
	end

	function stage.group(): Group
		return { parts = {}, twins = {}, offsets = {}, sizes = {}, hidden = true }
	end

	-- offset e size já nos eixos do Roblox, relativos ao grupo
	function stage.add(
		group: Group,
		reflect: boolean,
		offset: CFrame,
		size: Vector3,
		color: Color3,
		neon: boolean?
	)
		local part = block(parent, size, color, neon)
		part.CFrame = HIDDEN
		table.insert(group.parts, part)
		table.insert(group.offsets, offset)
		table.insert(group.sizes, size)
		if reflect then
			local twin = part:Clone()
			twin.Parent = parent
			group.twins[#group.parts] = twin
		end
	end

	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	-- As mudanças de lugar do quadro vão todas juntas no flush.
	function stage.move(part: BasePart, cf: CFrame)
		table.insert(parts, part)
		table.insert(frames, cf)
	end
	function stage.flush()
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			table.clear(parts)
			table.clear(frames)
		end
	end

	-- scale: escala do grupo por eixo (muda tamanho das peças); sem ela só move
	function stage.place(group: Group, cf: CFrame, scale: Vector3?)
		group.hidden = false
		for i, part in group.parts do
			local offset = group.offsets[i]
			if scale then
				offset = CFrame.new(offset.Position * scale) * offset.Rotation
				local size = group.sizes[i]
				local even = math.min(scale.X, scale.Y)
				part.Size = Vector3.new(size.X * scale.X, size.Y * scale.Y, size.Z * even)
					:Max(Vector3.one * 0.05)
			end
			local at = cf * offset
			stage.move(part, at)
			local twin = group.twins[i]
			if twin then
				if scale then
					twin.Size = part.Size
				end
				stage.move(twin, stage.mirror(at))
			end
		end
	end
	function stage.hide(group: Group)
		if group.hidden then
			return
		end
		group.hidden = true
		for _, list in { group.parts, group.twins } do
			for _, part in list do
				stage.move(part, HIDDEN)
			end
		end
	end

	return stage
end

---------------------------------------------------------------------
-- Cinemática
---------------------------------------------------------------------

type Bit = {
	part: BasePart,
	from: Vector3,
	velocity: Vector3,
	born: number,
	life: number,
	gravity: number,
	spin: number,
	phase: number,
}
type Ring = {
	parts: { BasePart },
	at: Vector3,
	born: number,
	life: number,
	from: number,
	to: number,
	thick: number,
}
type Bloom = { group: Group, at: Vector3, born: number }

-- Toca tudo e espera terminar. Devolve false se foi cancelada (ou se o modelo não está no jogo).
function FoxCatch.Play(params: LeviathanCatch.Params): boolean
	local models = ReplicatedStorage:FindFirstChild("CharacterModels")
	local template = models and models:FindFirstChild(TEMPLATE_ID)
	if not template or not template:IsA("Model") then
		warn("[FoxCatch] modelo", TEMPLATE_ID, "não está em ReplicatedStorage.CharacterModels")
		return false
	end
	local cam = params.Camera
	local rng = Random.new()
	local origin = Vector3.new(params.Target.X, STAGE_HEIGHT, params.Target.Z)

	local folder = Instance.new("Folder")
	folder.Name = "FoxCatch"
	folder.Parent = Workspace
	local stage = newStage(folder, origin)
	local world = stage.world

	local played: { [string]: boolean } = {}
	local function sound(name: string, volume: number?)
		played[name] = true
		params.Sound(name, volume)
	end

	-- Luz: guarda e devolve no fim. O céu do jogo fica escondido, então o "sol" serve de refletor.
	local savedLight: { [string]: any } = {}
	for _, name in
		{
			"ClockTime",
			"GeographicLatitude",
			"Brightness",
			"Ambient",
			"OutdoorAmbient",
			"ExposureCompensation",
			"ColorShift_Top",
		}
	do
		savedLight[name] = (Lighting :: any)[name]
	end
	Lighting.ClockTime = 9.6
	Lighting.GeographicLatitude = 60
	Lighting.ExposureCompensation = -0.1
	Lighting.ColorShift_Top = BLACK
	local savedDensity: { [Atmosphere]: number } = {}
	for _, item in Lighting:GetChildren() do
		if item:IsA("Atmosphere") then
			savedDensity[item] = item.Density
			item.Density = 0
		end
	end
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "FoxGrade"
	grade.Saturation = -0.28 -- o jogo é bem saturado; de noite isso estoura os lilases
	grade.Parent = Lighting
	local savedFov, savedView = cam.FieldOfView, cam.CFrame

	-- Interface
	local gui = Instance.new("ScreenGui")
	gui.Name = "FoxCatchGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 19 -- embaixo das barras de cinema
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local white = Instance.new("Frame")
	white.Size = UDim2.fromScale(1, 1)
	white.BackgroundColor3 = hex("#FFD9EE")
	white.BackgroundTransparency = 1
	white.BorderSizePixel = 0
	white.Parent = gui
	local function text(
		value: string,
		size: UDim2,
		y: number,
		color: Color3,
		font: Enum.Font,
		stroke: number
	): TextLabel
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Size = size
		label.Position = UDim2.fromScale(0.5, y)
		label.BackgroundTransparency = 1
		label.Font = font
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = value
		label.TextTransparency = 1
		local outline = Instance.new("UIStroke")
		outline.Thickness = stroke
		outline.Color = hex("#2A0F4A")
		outline.Transparency = 1
		outline.Parent = label
		label.Parent = gui
		return label
	end
	local titles = {
		text(
			string.upper(Localization.T("Rarity_Divine")),
			UDim2.fromScale(0.5, 0.045),
			0.645,
			hex("#FF9AD2"),
			Enum.Font.FredokaOne,
			3
		),
		text(
			Localization.T("Divine_Fox"),
			UDim2.fromScale(0.86, 0.13),
			0.73,
			hex("#FFD66B"),
			Enum.Font.Merriweather,
			5
		),
		text(
			Localization.T("Divine_Fox_Title"),
			UDim2.fromScale(0.7, 0.05),
			0.815,
			hex("#FFC2E0"),
			Enum.Font.Merriweather,
			3
		),
		text(params.Details or "", UDim2.fromScale(0.5, 0.04), 0.865, WHITE, Enum.Font.FredokaOne, 3),
	}

	-----------------------------------------------------------------
	-- Cenário
	-----------------------------------------------------------------
	local box = stage.box
	local sky: { BasePart } = {
		box(V(0, 260, 0), V(700, 2, 640), BLACK, true),
		box(V(0, -260, 0), V(700, 2, 640), BLACK, true),
		box(V(-340, 0, 0), V(2, 700, 640), BLACK, true),
		box(V(340, 0, 0), V(2, 700, 640), BLACK, true),
		box(V(0, 0, 310), V(700, 700, 2), BLACK, true),
		box(V(0, 0, -310), V(700, 700, 2), BLACK, true),
	}
	local stars = stage.group()
	for _ = 1, 110 do
		local s = rng:NextNumber(0.6, 1.3)
		local p = V(rng:NextNumber(-230, 230), 256, rng:NextNumber(6, 190))
		stage.add(stars, true, CFrame.new(world(p) - origin), Vector3.new(s, s, 0.5), hex("#E7DCFF"), true)
	end
	local water = box(V(0, 0, -0.05), V(1000, 1000, 0.1), WHITE)
	local waves: { { part: BasePart, x: number, y: number, length: number, phase: number } } = {}
	for i = 1, 80 do
		table.insert(waves, {
			part = block(folder, Vector3.one, if i % 3 == 0 then WHITE else hex("#7FD0F2")),
			x = rng:NextNumber(-30, 30),
			y = rng:NextNumber(-20, 55),
			length = rng:NextNumber(1.5, 6),
			phase = rng:NextNumber(0, 6),
		})
	end
	-- margens
	local dirt, grass = hex("#4A3A6E"), hex("#6D56A8")
	for y = -34, 88, 3 do
		local edge = 33 - math.max(0, y - 40) * 0.7 + 1.5 * math.sin(y * 0.35) + 1.2 * math.sin(y * 0.15)
		for _, s in { -1, 1 } do
			box(V(s * (edge + 45), y, 0.5), V(90, 3, 1), dirt, false, true)
			box(V(s * (edge + 45), y, 1.4), V(90.6, 3, 0.8), grass, false, true)
		end
	end
	local trees: { { model: Model, base: CFrame } } = {}
	for i, tree in
		{
			{ -37, 6, 1.1 },
			{ -43, 24, 1.4 },
			{ -38, 44, 1.2 },
			{ 38, 14, 1.2 },
			{ 42, 34, 1.4 },
			{ -30, 64, 1.6 },
			{ 27, 62, 1.6 },
			{ 0, 80, 1.8 },
		}
	do
		local model = SakuraTree.build({ Scale = tree[3] })
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CastShadow = false
				part.Material = Enum.Material.SmoothPlastic
			end
		end
		local base = CFrame.new(world(V(tree[1], tree[2], 1.8))) * CFrame.Angles(0, i, 0)
		model:PivotTo(base)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				local twin = part:Clone()
				twin:ClearAllChildren()
				twin.CFrame = stage.mirror(part.CFrame)
				twin.Parent = folder
			end
		end
		model.Parent = folder
		table.insert(trees, { model = model, base = base })
	end
	-- doca
	for i = 0, 15 do
		local color = if i % 2 == 0 then hex("#9C6B42") else hex("#8A5A34")
		box(V(0, DOCK_Y - 1.2 - i * 2.4, DECK - 0.4), V(10.4, 2.3, 0.8), color, false, true)
	end
	for _, y in { 0, -12, -24 } do
		for _, x in { -5, 5 } do
			box(V(x, DOCK_Y - 0.5 + y, 0.8), V(0.9, 0.9, 4), hex("#5F3B20"), false, true)
		end
	end

	-- lua (e o reflexo dela)
	local moon = stage.group()
	for y = -25, 25 do
		local w = math.floor(math.sqrt(25.5 ^ 2 - y * y)) * 2 + 1
		stage.add(moon, true, CFrame.new(0, y, 0), Vector3.new(w, 1, 1), hex("#A8946A"), true)
	end
	for _, c in { { -9, 8, 5 }, { 10, -4, 6 }, { 3, 14, 3 }, { -6, -13, 4 } } do
		local r = c[3]
		for y = -r + 1, r - 1 do
			local w = math.floor(math.sqrt((r - 0.4) ^ 2 - y * y)) * 2 + 1
			stage.add(
				moon,
				true,
				CFrame.new(c[1], c[2] + y, -0.2),
				Vector3.new(w, 1, 1),
				hex("#86714A"),
				true
			)
		end
	end

	-- cerejeira espiritual: cresce de uma vez. Medidas em studs, y para cima.
	local big = stage.group()
	local function limb(group: Group, a: Vector3, b: Vector3, thick: number, color: Color3, reflect: boolean)
		local cf = CFrame.lookAt(
			(a + b) / 2,
			b,
			if math.abs((b - a).Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
		)
		stage.add(
			group,
			reflect,
			cf * CFrame.Angles(math.pi / 2, 0, 0),
			Vector3.new(thick, (b - a).Magnitude + thick * 0.6, thick),
			color
		)
	end
	local function clump(
		group: Group,
		at: Vector3,
		count: number,
		spread: number,
		size: number,
		reflect: boolean
	)
		for _ = 1, count do
			local offset = rng:NextUnitVector() * rng:NextNumber(0, spread)
			local s = rng:NextNumber(0.75, 1.25) * size
			local turn = CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 8, 0)
			stage.add(
				group,
				reflect,
				CFrame.new(at + offset) * turn,
				Vector3.new(s, s * 0.85, s),
				PINKS[rng:NextInteger(1, #PINKS)]
			)
		end
	end
	do
		local bark = hex("#4B3486")
		local spine = { V(0, -0.5, 0), V(-1.2, 5, 0), V(1.2, 10, 0), V(0, 15, 0) }
		for i = 1, 3 do
			limb(big, spine[i], spine[i + 1], 4.6 - i * 0.7, bark, true)
		end
		for i = 0, 6 do
			local a = i / 7 * TAU
			limb(big, V(0, 1.2, 0), V(math.cos(a) * 5, 0, math.sin(a) * 3.6), 1.2, bark, false)
		end
		for i = 0, 10 do
			local a = -0.25 + i / 10 * (math.pi + 0.5)
			local reach = rng:NextNumber(10, 15)
			local tip = V(math.cos(a) * reach, 14 + math.sin(a) * reach * 0.75, rng:NextNumber(-2.5, 2.5))
			limb(big, V(0, 11.5, 0), tip, 1.1, bark, false)
			clump(big, tip, 4, 2.8, 4.2, true)
			clump(big, V(tip.X * 0.62, 13 + (tip.Y - 13) * 0.68, tip.Z), 3, 2.4, 3.8, false)
		end
	end
	local treeBase = CFrame.new(world(V(0, 12, 0)))

	-- galho da revelação
	local branch = stage.group()
	do
		local bark = hex("#6F57B5")
		local k = 0.42
		local spine = { V(70, -17, 6), V(34, -9, 2), V(0, -5.5, 1), V(-34, -10, 2), V(-62, 1, 8) }
		for i = 1, 4 do
			limb(branch, spine[i] * k, spine[i + 1] * k, (10.4 - i * 1.2) * k, bark, false)
		end
		limb(branch, V(30, -9, 2) * k, V(46, 14, 6) * k, 2.2, bark, false)
		limb(branch, V(46, 14, 6) * k, V(60, 36, 4) * k, 1.4, bark, false)
		limb(branch, V(-30, -10, 2) * k, V(-54, 28, 6) * k, 1.8, bark, false)
		stage.add(branch, false, CFrame.new(0, -0.85, 0.6), Vector3.new(5, 1.7, 7), bark)
		for _, c in
			{
				{ 60, 38, 4 },
				{ 50, 24, 6 },
				{ 66, 18, 8 },
				{ -54, 32, 6 },
				{ -62, 14, 8 },
				{ -46, 18, 4 },
				{ 64, -14, 8 },
				{ -64, 2, 8 },
				{ 36, -15, 2 },
				{ -30, -18, 0 },
				{ 24, -4, -4 },
				{ -23, -5, -4 },
			}
		do
			clump(branch, V(c[1], c[2], c[3]) * k, 5, 3, 3.4, false)
		end
	end

	-----------------------------------------------------------------
	-- Raposa, reflexo dela e pálpebras
	-----------------------------------------------------------------
	local data = {
		Bones = Cena1.Bones,
		Moved = Cena1.Moved,
		Clips = {
			Reflexo = Cena1.Clips.Reflexo,
			Imperatriz = Cena1.Clips.Imperatriz,
			Galho = Cena1.Clips.Galho,
			Captura = Cena2.Clips.Captura,
		},
	}
	type Fox = { model: Model, anim: BoneAnimator.Animator, head: Bone, halo: Bone, tail: Bone, turn: CFrame }
	local function newFox(name: string): Fox
		local model = template:Clone()
		model.Name = name
		model.Parent = folder
		local head = model:FindFirstChild("Head", true) :: Bone
		return {
			model = model,
			anim = BoneAnimator.new(model, data),
			head = head,
			halo = model:FindFirstChild("Halo", true) :: Bone,
			tail = model:FindFirstChild("TailR3_4", true) :: Bone,
			turn = model:GetPivot():ToObjectSpace(head.WorldCFrame).Rotation:Inverse(),
		}
	end
	local fox, twin = newFox("Amaterasu"), newFox("AmaterasuReflexo")
	local function pose(f: Fox, clip: string, frame: number)
		if f.anim.Current ~= clip then
			f.anim:Play(clip, 0)
		end
		f.anim.Time = frame / FPS
		f.anim:Step(0)
	end
	local tipOffset = Vector3.new(Cena2.Tip[1], Cena2.Tip[2], Cena2.Tip[3])

	type Lid = { parts: { BasePart }, offsets: { CFrame }, hidden: boolean }
	local lids: { [string]: Lid } = {}
	for kind, rows in Cena1.Lids do
		local lid: Lid = { parts = {}, offsets = {}, hidden = false }
		for _, row in rows do
			local size = Vector3.new(row[4], 1, 1) * VOXEL
			table.insert(lid.parts, block(folder, size, LID_COLORS[row[5]], row[5] == "eyeG"))
			table.insert(lid.offsets, CFrame.new(Vector3.new(row[1], row[2], row[3]) * VOXEL))
		end
		lids[kind] = lid
	end
	local function showLid(kind: string, owner: Fox?)
		local lid = lids[kind]
		if not owner then
			if not lid.hidden then
				lid.hidden = true
				for _, part in lid.parts do
					stage.move(part, HIDDEN)
				end
			end
			return
		end
		lid.hidden = false
		local at = owner.head.TransformedWorldCFrame * owner.turn
		for i, part in lid.parts do
			stage.move(part, at * lid.offsets[i])
		end
	end

	-----------------------------------------------------------------
	-- Fruta, linha e jogador
	-----------------------------------------------------------------
	local fruit = Fruits.makePart(params.FruitId)
	fruit.Anchored = true
	fruit.CanCollide = false
	fruit.CanQuery = false
	fruit.Parent = folder
	local fruitTwin = fruit:Clone()
	fruitTwin.Parent = folder
	local line = block(folder, Vector3.new(0.06, 0.06, 1), WHITE)
	local lonely = block(folder, Vector3.new(0.6, 0.12, 0.5), PINKS[1])

	local hero: Model? = nil
	local rodTip: Attachment? = nil
	if params.Character then
		params.Character.Archivable = true
		local clone = params.Character:Clone()
		clone.Name = "Pescador"
		for _, item in clone:GetDescendants() do
			if item:IsA("LuaSourceContainer") then
				item:Destroy()
			elseif item:IsA("BasePart") then
				item.CanCollide = false
				item.CanQuery = false
			end
		end
		local root = clone:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.Anchored = true
			clone.Parent = folder
			hero = clone
			if params.RodPose then
				params.RodPose(clone)
			end
			local rod = clone:FindFirstChild("FishingRod")
			local pole = rod and rod:FindFirstChild("Pole")
			local tip = pole and pole:FindFirstChild("RodTip")
			rodTip = if tip and tip:IsA("Attachment") then tip else nil
		end
	end

	-----------------------------------------------------------------
	-- Nove aparições: chamas que viram raposas de luz (poucas peças, para rodar no celular)
	-----------------------------------------------------------------
	local flames: { Group } = {}
	type Ghost = { group: Group, legs: { number }, tails: { number } }
	local ghosts: { Ghost } = {}
	for i = 1, 9 do
		local color = GHOSTS[(i - 1) % 3 + 1]
		local flame = stage.group()
		for k, s in { 0.55, 0.85, 0.6, 0.3 } do
			stage.add(
				flame,
				true,
				CFrame.new(math.sin(k) * 0.08, k * 0.45, 0),
				Vector3.new(s, 0.5, s),
				color,
				true
			)
		end
		table.insert(flames, flame)

		local group = stage.group()
		local function piece(
			x: number,
			y: number,
			z: number,
			sx: number,
			sy: number,
			sz: number,
			turn: CFrame?
		): number
			stage.add(
				group,
				true,
				CFrame.new(x, y, z) * (turn or CFrame.new()),
				Vector3.new(sx, sy, sz) * 0.6,
				color,
				true
			)
			return #group.parts
		end
		local tilt = CFrame.Angles(math.rad(-35), 0, 0)
		piece(0, 2.3, 0.2, 1.7, 1.9, 5)
		piece(0, 2.5, -1.1, 2.3, 2.5, 2)
		piece(0, 3.3, -1.6, 1.4, 2.2, 1.4, tilt)
		piece(0, 4.0, -2.1, 2.1, 1.7, 1.8)
		piece(0, 3.75, -3.0, 0.9, 0.7, 1.5)
		piece(-0.42, 4.9, -1.9, 0.6, 1.7, 0.35, CFrame.Angles(0, 0, 0.18))
		piece(0.42, 4.9, -1.9, 0.6, 1.7, 0.35, CFrame.Angles(0, 0, -0.18))
		local legs, tails = {}, {}
		for _, z in { -1.1, 1.4 } do
			for _, x in { -0.4, 0.4 } do
				table.insert(legs, piece(x, 1.7, z, 0.7, 3.0, 0.7))
			end
		end
		for _ = 1, 5 do
			table.insert(tails, piece(0, 2.6, 1.6, 1.15, 1.15, 5.4))
		end
		table.insert(ghosts, { group = group, legs = legs, tails = tails })
	end
	local function ghostAt(i: number, f: number): (Vector3, Vector3)
		local d = f - ORBIT
		local turn = if f < RUN then 0.0021 * d * d else 0.0021 * (RUN - ORBIT) ^ 2 + 0.047 * (f - RUN)
		local a = i / 9 * TAU + turn
		local radius = keys(f, { RUN - 6, 3.6, RUN + 16, 16, JUMP, 16, BLAST, 1.5 })
		local up = if f > JUMP
			then 7 * math.sin(math.pi * 0.8 * keys(f, { JUMP, 0, BLAST + 4, 1 }, true))
			else 0
		local ahead = V(-math.sin(a), math.cos(a), 0):Lerp(
			V(-math.cos(a), -math.sin(a), 0),
			keys(f, { JUMP - 4, 0, JUMP + 5, 1 })
		)
		return V(math.cos(a) * radius, math.sin(a) * radius, up), ahead
	end

	-----------------------------------------------------------------
	-- Partículas, anéis e flores
	-----------------------------------------------------------------
	local now = if params.Landed then SPLASH else 0
	local bits: { Bit } = {}
	local rings: { Ring } = {}
	local blooms: { Bloom } = {}
	local function pink(): Color3
		return PINKS[rng:NextInteger(1, #PINKS)]
	end
	local function between(a: number, b: number): number
		return rng:NextNumber(a, b)
	end
	local function bit(
		size: number,
		color: Color3,
		from: Vector3,
		velocity: Vector3,
		life: number,
		gravity: number,
		neon: boolean?
	)
		table.insert(bits, {
			part = block(folder, Vector3.new(size, size, size * 0.4), color, neon),
			from = from,
			velocity = velocity,
			born = now,
			life = life,
			gravity = gravity,
			spin = between(3, 7),
			phase = between(0, 6),
		})
	end
	local function ring(at: Vector3, from: number, to: number, life: number, color: Color3, thick: number)
		local parts: { BasePart } = {}
		for _ = 1, 30 do
			table.insert(parts, block(folder, Vector3.one * 0.1, color, true))
		end
		table.insert(
			rings,
			{ parts = parts, at = at, born = now, life = life, from = from, to = to, thick = thick }
		)
	end
	local function bloom(at: Vector3)
		local group = stage.group()
		for i = 0, 4 do
			local turn = CFrame.Angles(0, i / 5 * TAU, 0)
			stage.add(
				group,
				false,
				turn * CFrame.new(0, 0, 0.75),
				Vector3.new(0.8, 0.08, 0.95),
				hex("#D9709F"),
				true
			)
		end
		stage.add(group, false, CFrame.new(0, 0.05, 0), Vector3.new(0.6, 0.1, 0.6), hex("#D9A93A"), true)
		table.insert(blooms, { group = group, at = at, born = now })
	end
	local function stepEffects()
		for i = #bits, 1, -1 do
			local b = bits[i]
			local t = (now - b.born) / FPS
			if t > b.life then
				b.part:Destroy()
				table.remove(bits, i)
				continue
			end
			local travel = if b.life < 3 then (1 - math.exp(-1.5 * t)) / 1.5 else t
			local p = b.from + b.velocity * travel
			p += V(
				0.3 * math.sin(t * 2 + b.phase),
				0,
				b.gravity * t * t / 2 + 0.3 * math.cos(t * 2.3 + b.phase)
			)
			stage.move(
				b.part,
				CFrame.new(world(p)) * CFrame.Angles(t * b.spin + b.phase, t * b.spin * 0.7, b.phase)
			)
			local fade = (t / b.life - 0.7) / 0.3
			if fade > 0 then
				b.part.Transparency = smooth(fade)
			end
		end
		for i = #rings, 1, -1 do
			local r = rings[i]
			local u = (now - r.born) / FPS / r.life
			if u >= 1 then
				for _, part in r.parts do
					part:Destroy()
				end
				table.remove(rings, i)
				continue
			end
			local radius = r.from + (r.to - r.from) * (1 - (1 - u) ^ 2)
			local center = CFrame.new(world(r.at))
			for k, part in r.parts do
				part.Size = Vector3.new(radius * 3.8 / #r.parts, 0.08, r.thick)
				part.Transparency = u * u
				stage.move(part, center * CFrame.Angles(0, k / #r.parts * TAU, 0) * CFrame.new(0, 0, radius))
			end
		end
		for _, b in blooms do
			local s = outBack((now - b.born) / 9) * (1 - smooth((now - b.born - 70) / 20))
			if s < 0.03 then
				stage.hide(b.group)
			else
				stage.place(
					b.group,
					CFrame.new(world(b.at)) * CFrame.Angles(0, b.born, 0),
					Vector3.new(s, 1, s)
				)
			end
		end
	end

	-----------------------------------------------------------------
	-- Acontecimentos, cada um no seu quadro
	-----------------------------------------------------------------
	type Cue = { at: number, run: () -> () }
	local cues: { Cue } = {}
	local function cue(frame: number, run: () -> ())
		table.insert(cues, { at = frame, run = run })
	end
	local function around(): Vector3
		local a = between(0, TAU)
		return V(math.cos(a), math.sin(a), 0)
	end
	cue(SPLASH, function()
		if not params.Landed then -- na pescaria o splash de verdade acabou de tocar
			sound("WaterSplash", 0.8)
		end
		for _ = 1, 30 do
			bit(
				between(0.15, 0.4),
				WHITE,
				FRUIT_A,
				around() * between(1, 5) + V(0, 0, between(4, 10)),
				1.2,
				-16
			)
		end
	end)
	for k = 0, 2 do
		cue(SPLASH + k * 7, function()
			ring(V(0, 0, 0.08), 0.5, 9, 1.6, WHITE, 0.14)
		end)
	end
	cue(PETAL, function()
		sound("TrainGain", 0.5)
		ring(V(0, 0, 0.09), 0.4, 34, 1.9, RING, 0.4)
	end)
	cue(PETAL + 8, function()
		ring(V(0, 0, 0.09), 0.4, 24, 1.9, RING, 0.25)
	end)
	cue(EYES, function()
		sound("EggSuspense", 0.6)
	end)
	cue(UP, function()
		sound("Throw", 0.5)
	end)
	cue(FULL, function()
		sound("Hit", 0.5)
	end)
	cue(VANISH, function()
		sound("Throw", 0.7)
		for _ = 1, 150 do
			local p = V(between(-3, 3), between(1.5, 9), -between(0.5, 11))
			bit(between(0.2, 0.5), pink(), p, rng:NextUnitVector() * between(2, 8) + V(0, 0, 3), 1.6, 0)
		end
	end)
	for f = S3, S5 + 150, 3 do -- ventania
		cue(f, function()
			bit(
				between(0.2, 0.4),
				pink(),
				V(-36, between(-14, 34), between(1, 18)),
				V(between(20, 32), between(-3, 3), between(-1, 2)),
				3.4,
				0
			)
		end)
	end
	for i = 0, 8, 3 do
		cue(ORBIT - 8 + i, function()
			sound("TrainGain", 0.3)
		end)
	end
	cue(RUN, function()
		sound("Throw", 0.8)
	end)
	for f = RUN + 6, BLAST, 4 do -- rastro das aparições
		cue(f, function()
			for i = 1, 9 do
				local p = ghostAt(i, now)
				local v = rng:NextUnitVector() * 1.4 + V(0, 0, 0.8)
				bit(between(0.2, 0.45), pink(), p + V(0, 0, between(0.6, 3)), v, 1, -1)
			end
		end)
	end
	cue(BLAST - 4, function()
		sound("ImpactoAnime", 0.8)
	end)
	cue(BLAST, function()
		for _ = 1, 110 do
			bit(between(0.3, 0.8), pink(), V(0, 0, 4), rng:NextUnitVector() * between(10, 34), 1.8, -4)
		end
	end)
	cue(GROW, function()
		sound("ChargeLoop", 0.5)
	end)
	cue(OPEN, function()
		sound("Hit", 0.6)
	end)
	for i = 0, 8 do
		cue(math.floor(FAN + i * 4.5), function()
			sound("Hit", 0.25 + i * 0.05)
		end)
	end
	cue(HALO, function()
		sound("DiceConverge", 0.8)
	end)
	for f = STORM, STORM + 32, 4 do
		cue(f, function()
			for _ = 1, 24 do
				local a = between(0, math.pi)
				local p =
					V(math.cos(a) * between(4, 17), 12 + between(-4, 3), 15 + math.sin(a) * between(0, 13))
				bit(
					between(0.25, 0.55),
					pink(),
					p,
					V(between(-9, 9), -between(8, 30), between(-6, 5)),
					2.4,
					-3
				)
			end
		end)
	end
	cue(STORM, function()
		sound("Legendary", 1)
	end)
	for _, paw in PAWS do -- uma flor de luz em cada passo
		for n = 0, 3 do
			local f = S5 + (n + 1 - paw.phase) * STEP
			if f > S5 + 3 and f < SNIFF - 3 then
				cue(math.floor(f), function()
					local spot = V(paw.x, paw.y - 0.5 - STRIDE / 2 - SPEED * (now - S5), 0.08)
					bloom(spot)
					ring(spot, 0.3, 3, 0.8, RING, 0.12)
					sound("TrainGain", 0.25)
				end)
			end
		end
	end
	cue(GRAB, function()
		sound("ImpactoAnime", 0.8)
		sound("TrainStart", 1)
	end)
	for f = GRAB, LEAP - 1, 9 do
		local even = (f - GRAB) % 18 == 0
		cue(f, function()
			ring(V(0, -4, 0.1), 2, 24, 0.9, if even then RING else LILAC, 0.45)
			if even then
				sound("TrainPull", 0.7)
			end
			for _ = 1, 9 do
				local d = around()
				bit(
					between(0.2, 0.5),
					pink(),
					d * 6 + V(0, -3, 0.3),
					d * 5 + V(0, 0, between(4, 12)),
					1.3,
					-5
				)
			end
		end)
	end
	cue(LEAP + 10, function()
		sound("Throw", 1)
	end)
	cue(OVER, function()
		sound("WaterSplash", 0.4)
		sound("Throw", 0.8)
		for _ = 1, 230 do
			local p = V(between(-3, 3), -35 + between(-5, 4), 13 + between(-3, 4))
			bit(between(0.3, 0.65), pink(), p, V(between(-9, 9), between(-9, 5), -between(4, 17)), 1.3, -3)
		end
	end)
	cue(FINAL, function()
		sound("Legendary", 0.8)
	end)
	for f = FINAL, END - 20, 4 do
		cue(f, function()
			for _ = 1, 2 do
				bit(
					between(0.2, 0.45),
					pink(),
					BRANCH + V(between(-26, 14), between(-12, 10), between(8, 22)),
					V(2.4, -0.4, -1.8),
					5,
					0
				)
			end
		end)
	end
	cue(TITLE, function()
		sound("Hatch")
	end)

	-----------------------------------------------------------------
	-- Câmera
	-----------------------------------------------------------------
	local function look(from: Vector3, to: Vector3, lens: number, roll: number?)
		cam.CFrame = CFrame.lookAt(world(from), world(to)) * CFrame.Angles(0, 0, math.rad(roll or 0))
		cam.FieldOfView = fieldOfView(cam, lens)
	end
	local foxSpot = V(0, 0, 0)
	-- Devolve tremor e clarão (0..1)
	local function camera(f: number): (number, number)
		if f < S2 then -- 1) o silêncio
			local k = smooth(f / S2)
			look(V(-9 + 7 * k, -21 + 9 * k, 7 - 3.4 * k), V(0, 2 - 1.5 * k, 1.8 - 1.6 * k), 32 + 4 * k)
			return 0, 0
		elseif f < S3 then -- 2) o reflexo: desce, sobe (nada), volta
			local up = keys(f, { UP, 0, UP + 9, 1, BACK, 1, BACK + 8, 0 })
			local k = smooth((f - S2) / 26)
			local wide = keys(f, { BACK, 0, BACK + 1, 1 })
			local close = keys(f, { FULL + 8, 0, WINK - 8, 1 })
			local from =
				V(-2, -12, 3.6):Lerp(V(0, -11 - 3.5 * wide, 5.6 + 1.6 * wide), k):Lerp(V(0, -9.5, 3.4), close)
			local low = V(0, 0.5, 0.2):Lerp(V(0, 2.4, -4.4 - 1.2 * wide), k):Lerp(V(0, 3.2, -6.6), close)
			look(from, low:Lerp(V(0, 14, 6.5), up), 34 - 3 * wide + 3 * close)
			return 0.1 * keys(f, { UP, 0, UP + 5, 1, UP + 14, 0 }), 0
		elseif f < S4 then -- 3) gira junto com as aparições
			local k = (f - S3) / (S4 - S3)
			local a = -math.pi / 2 - 0.3 + 1.05 * smooth(k)
			local d = keys(f, { S3, 14, RUN - 8, 16, RUN + 14, 34, JUMP, 33, S4, 28 })
			look(V(math.cos(a) * d, math.sin(a) * d, 2.5 + d * 0.28), V(0, 0, 1.4 + 1.2 * k), 30)
			return 0.35 * keys(f, { JUMP, 0, BLAST, 1 }), keys(f, { BLAST - 5, 0, BLAST + 1, 1 }, true)
		elseif f < S5 then -- 4) das patas ao rosto; abre para as caudas
			local k = smooth((f - S4) / (OPEN - 12 - S4))
			local w = keys(f, { FAN - 6, 0, FAN + 26, 1 })
			local from = V(-3.2 + 1.4 * k, -10.5 - 0.5 * k, 1.6 + 6.6 * k):Lerp(V(0, -29, 6), w)
			look(from, V(0, -2.4, 2 + 6 * k):Lerp(V(0, 2, 8.6), w), 38 - 9 * w)
			return 0.16 * keys(f, { STORM, 0, STORM + 5, 1, STORM + 30, 0 }),
				keys(f, { S4, 1, S4 + 16, 0 }, true) + 0.45 * keys(
					f,
					{ STORM - 1, 0, STORM, 1, STORM + 8, 0 },
					true
				)
		elseif f < SNIFF then -- 5) os passos
			local k = (f - S5) / (SNIFF - S5)
			look(V(-15 + 3 * k, -19 + 1.5 * k, 3.2), V(0, -4.5 - 3 * k, 4.2), 32)
			return 0, 0
		elseif f < GRAB - 2 then -- cheira e encara
			local k = keys(f, { STARE - 4, 0, STARE + 8, 1 })
			look(
				V(-10.5, -19, 3.4):Lerp(V(0.2, -18.5, 5.8), k),
				V(-0.6, -8.6, 3):Lerp(V(0, -8.5, 7.3), k),
				36 + 5 * k
			)
			return 0, 0
		elseif f < PULL2 then -- disputa, de trás do jogador
			local k = (f - GRAB) / (PULL2 - GRAB)
			look(V(6.5 - 2 * k, -37, 6.8), V(0, -8, 6), 32, 2 * math.sin(k * 4))
			return 0.16, 0.6 * keys(f, { GRAB - 1, 0, GRAB, 1, GRAB + 6, 0 }, true)
		elseif f < LEAP then -- de lado: a linha esticada e o jogador arrastado
			local k = (f - PULL2) / (LEAP - PULL2)
			look(V(27, -20 + 2 * k, 5.2), V(0, -14, 4.6), 30)
			return 0.14, 0
		elseif f < FINAL then -- salta por cima da câmera e vira pétalas
			local fly = if f < OVER then foxSpot + V(0, -1, 4) else V(0, -36.5, 14)
			look(V(1.5, -37.5, 4.4), V(0, -8, 6):Lerp(fly, keys(f, { LEAP + 6, 0, LEAP + 20, 1 })), 28)
			return 0.3 * keys(f, { OVER - 8, 0, OVER, 1, OVER + 12, 0 }),
				keys(f, { FINAL - 9, 0, FINAL, 1 }, true)
		end
		local k = smooth((f - FINAL) / (END - FINAL)) -- 6) revelação
		look(BRANCH + V(-6 + 6 * k, -37 + 4 * k, 0.5), BRANCH + V(0, 0, 4.4), 31)
		return 0, keys(f, { FINAL, 1, FINAL + 12, 0 }, true)
	end

	-----------------------------------------------------------------
	-- Um quadro
	-----------------------------------------------------------------
	local hiddenFox: { [Fox]: boolean } = {}
	local function setFox(f: Fox, cf: CFrame?)
		if cf then
			hiddenFox[f] = nil
			f.model:PivotTo(cf)
		elseif not hiddenFox[f] then
			hiddenFox[f] = true
			f.model:PivotTo(HIDDEN)
		end
	end
	local slow, samples = 0, 0 -- mede o aparelho: se estiver lento, tira o reflexo da raposa nas cenas pesadas
	local lastNight = -1
	local function draw(dt: number)
		local f = now
		if f > S2 and f < S4 then
			samples += 1
			slow += if dt > 1 / 38 then 1 else 0
		end
		local light = samples > 30 and slow / samples > 0.4

		-- do dia para a noite
		local night = smooth((f - PETAL) / 34)
		local calm = smooth((f - SPLASH - 14) / (STILL - SPLASH - 14))
		if night ~= lastNight then
			lastNight = night
			local tone = hex("#3B6F8E"):Lerp(hex("#2B1D55"), night)
			for _, wall in sky do
				wall.Color = tone
			end
			water.Color = hex("#2F93C6"):Lerp(hex("#2B2080"), night)
			Lighting.Brightness = 1.7 - 0.6 * night
			Lighting.Ambient = hex("#A6A3B8"):Lerp(hex("#6A5F96"), night)
			Lighting.OutdoorAmbient = hex("#B4B2C6"):Lerp(hex("#766BA6"), night)
		end
		water.Transparency = 0.07 + 0.4 * calm + 0.28 * night
		if night < 0.5 or f >= FINAL then
			stage.hide(stars)
		elseif stars.hidden then
			stage.place(stars, CFrame.new(origin))
		end
		if f >= FINAL and stars.hidden then
			for i, part in stars.parts do -- só as de cima, sem o reflexo
				stage.move(part, CFrame.new(origin + Vector3.new(0, 60, 0)) * stars.offsets[i])
			end
			stars.hidden = false
		end

		-- ondas somem, árvores param de balançar
		for _, w in waves do
			local amp = (1 - calm) * (0.6 + 0.4 * math.sin(f * 0.13 + w.phase))
			if amp < 0.03 then
				if w.length > 0 then
					w.length = 0
					stage.move(w.part, HIDDEN)
				end
			elseif w.length > 0 then
				w.part.Size = Vector3.new(w.length * amp, 0.06, 0.28)
				stage.move(w.part, CFrame.new(world(V(w.x + 0.5 * math.sin(f * 0.05 + w.phase), w.y, 0.04))))
			end
		end
		if calm < 1 then
			for i, tree in trees do
				local sway = 0.035 * (1 - calm) * math.sin(f * 0.12 + i)
				tree.model:PivotTo(
					CFrame.new(tree.base.Position) * CFrame.Angles(0, 0, sway) * tree.base.Rotation
				)
			end
		end
		local fall = math.clamp((f - 70) / (PETAL - 70), 0, 1)
		if f >= 70 and f < S3 then
			local p = V(-2.2 * (1 - fall) + 0.8 * math.sin(fall * 9) * (1 - fall), -0.3, 1 + 7.5 * (1 - fall))
			local turn = CFrame.Angles(
				math.sin(fall * 11) * 0.8 * (1 - fall),
				fall * 3,
				math.sin(fall * 8) * 0.7 * (1 - fall)
			)
			stage.move(lonely, CFrame.new(world(p)) * turn)
		else
			stage.move(lonely, HIDDEN)
		end

		-- raposa e reflexo
		local owner: Fox? = nil
		local lid: string? = nil
		local base = CFrame.new()
		if f < S3 then
			base = CFrame.new(world(V(0, 5.5, 0)))
			pose(twin, "Reflexo", math.clamp(f - FULL, 0, VANISH - FULL))
			setFox(fox, nil)
			local seen = f >= FULL and f < VANISH + 1
			-- os olhos soltos precisam da cabeça no lugar: o reflexo fica lá, mas bem no fundo
			setFox(twin, if seen then stage.mirror(base) else nil)
			if seen then
				owner, lid = twin, if f >= WINK + 3 then "closed" elseif f >= WINK then "half" else nil
			end
		elseif f < S4 or (f >= OVER and f < FINAL) then
			setFox(fox, nil)
			setFox(twin, nil)
		else
			if f < S5 then
				foxSpot = V(0, 0, 0)
				pose(fox, "Imperatriz", f - S4)
				if f < OPEN + 4 then
					owner, lid = fox, if f < OPEN then "closed" else "half"
				end
			elseif f < OVER then
				foxSpot = V(0, -SPEED * math.min(f - S5, SNIFF - S5), 0)
				if f >= LEAP then
					local clock = math.min(f - LEAP, 48)
					local u = math.clamp((clock - 10) / 34, 0, 1.25)
					foxSpot = V(0, -WALKED - 31 * u, 13.5 * math.sin(math.pi * math.min(u * 0.62, 1)))
				end
				pose(fox, "Captura", f - S5)
			else
				foxSpot = BRANCH
				pose(fox, "Galho", f - FINAL)
			end
			if f < HALO then
				fox.halo.Transform *= CFrame.new(0, 500, 0) -- a auréola ainda não apareceu
			end
			base = CFrame.new(world(foxSpot))
			setFox(fox, base)
			if f < OVER and not light then
				for i, bone in fox.anim._bones do
					twin.anim._bones[i].Transform = bone.Transform
				end
				twin.halo.Transform = fox.halo.Transform
				setFox(twin, stage.mirror(base))
			else
				setFox(twin, nil)
			end
		end
		showLid("half", if lid == "half" then owner else nil)
		showLid("closed", if lid == "closed" then owner else nil)
		if f >= EYES and f < BACK then -- só os olhos, no reflexo de uma cabeça que não aparece
			local head = stage.mirror(CFrame.new(world(V(0, 5.5 - 2.3, 6.35))))
			lids.eyes.hidden = false
			for i, part in lids.eyes.parts do
				stage.move(part, head * lids.eyes.offsets[i])
			end
		else
			showLid("eyes", nil)
		end

		-- jogador, fruta e linha
		local drag = keys(f, { GRAB, 0, GRAB + 10, 0.8, PULL2 - 6, 1.1, PULL2 + 24, 2.6 })
		if hero then
			local seen = f < S3 or (f >= SNIFF and f < STARE - 6) or (f >= GRAB - 2 and f < OVER + 4)
			local lean = -9 * keys(f, { GRAB, 0, GRAB + 5, 1 })
				+ (if f > GRAB and f < LEAP then 2.5 * math.sin(f * 0.9) else 0)
			local spot = world(V(0, -24.5 + drag, DECK + 3))
			hero:PivotTo(
				if seen
					then CFrame.lookAlong(spot, Vector3.zAxis) * CFrame.new(0, -3, 0) * CFrame.Angles(
						math.rad(-lean),
						0,
						0
					) * CFrame.new(0, 3, 0)
					else HIDDEN
			)
		end
		local spot = FRUIT_A
		if f < SPLASH then
			local u = f / SPLASH
			spot = V(-2, -16, 9):Lerp(FRUIT_A, u) + V(0, 0, 4 * math.sin(math.pi * u))
		elseif f < S4 then
			spot = FRUIT_A + V(0, 0, 0.1 * math.sin(f * 0.12) * (1 - calm))
		else
			spot = FRUIT_B
		end
		local at = world(spot)
		if f >= GRAB - 1 and f < LEAP + 18 then
			local tip = fox.tail.TransformedWorldCFrame * (fox.turn * tipOffset)
			at = at:Lerp(tip, keys(f, { GRAB - 1, 0, GRAB + 4, 1 }))
		end
		local shown = f < S4 or (f >= DOWN and f < LEAP + 18)
		local fruitCf = CFrame.new(at) * CFrame.Angles(0.25, if f < SPLASH then f * 0.15 else 3.6, 0.2)
		fruit.CFrame = if shown then fruitCf else HIDDEN
		fruitTwin.CFrame = if shown then stage.mirror(fruitCf) else HIDDEN
		if shown and rodTip and (f < S2 + 6 or f >= S5) and not (f >= STARE - 6 and f < GRAB - 2) then
			local from = rodTip.WorldPosition
			if from.Y > origin.Y + 1000 then -- jogador fora de cena: a linha sai de onde ele estaria
				from = world(V(0, -18.5, 9.6))
			end
			line.Size = Vector3.new(0.06, 0.06, (at - from).Magnitude)
			line.CFrame = CFrame.lookAt((from + at) / 2, at)
		else
			line.CFrame = HIDDEN
		end

		-- cerejeira espiritual e galho
		local grow = (f - GROW) / 46
		if grow > 0 and f < FINAL then
			if grow < 1.1 or big.hidden then
				local up = math.max(outBack(grow * 0.95), 0.02)
				local wide = if grow > 0.18
					then math.max(outBack((grow - 0.18) / 0.82), 0.05)
					else 0.05 + 0.2 * grow
				stage.place(big, treeBase, Vector3.new(wide, up, wide))
			end
		else
			stage.hide(big)
		end
		if f >= FINAL then
			if branch.hidden then
				stage.place(branch, CFrame.new(world(BRANCH + V(0, 0, -0.05))))
			end
		else
			stage.hide(branch)
		end

		-- aparições
		for i = 1, 9 do
			local p, ahead = ghostAt(i, f)
			local s = if f >= ORBIT - 8 + i then outBack((f - ORBIT + 8 - i) / 9) else 0
			s *= 1 - smooth((f - RUN) / 10)
			if s > 0.03 and f < S4 then
				local tall = s * (1 + 0.18 * math.sin(f * 0.9 + i * 1.3))
				local spotF = p + V(0, 0, 0.5 + 0.25 * math.sin(f * 0.3 + i * 2))
				stage.place(
					flames[i],
					CFrame.new(world(spotF)) * CFrame.Angles(0, f * 0.2, 0),
					Vector3.new(s, tall, s)
				)
			else
				stage.hide(flames[i])
			end
			local ghost = ghosts[i]
			local g = if f >= RUN then outBack((f - RUN) / 12) else 0
			if g > 0.03 and f < S4 then
				local run = f * 0.42 + i * 1.7
				local bounce = CFrame.new(0, 0.3 + 0.3 * math.sin(run), 0)
					* CFrame.Angles(0.18 * math.cos(run), 0, 0)
				local group = ghost.group
				for n, index in ghost.legs do
					local hind = n > 2
					local swing =
						math.cos(run + (if hind then math.pi * 0.9 else 0) + (if n % 2 == 0 then 0.35 else 0))
					group.offsets[index] = CFrame.new(
						if n % 2 == 0 then 0.4 else -0.4,
						1.7,
						if hind then 1.4 else -1.1
					) * CFrame.Angles(swing * 0.95, 0, 0) * CFrame.new(0, -0.8, 0)
				end
				for n, index in ghost.tails do
					local side = (n - 3) * 0.36
					group.offsets[index] = CFrame.new(0, 2.5, 1.6)
						* CFrame.Angles(
							0.25 + 0.12 * math.sin(run + n),
							side + 0.1 * math.sin(run * 0.7 + n),
							0
						)
						* CFrame.new(0, 0, 1.6)
				end
				local eye = world(p)
				local cf = CFrame.lookAt(eye, eye + Vector3.new(-ahead.X, 0, ahead.Y)) * bounce
				stage.place(group, cf, if g < 0.999 then Vector3.new(g, g, g) else nil)
			else
				stage.hide(ghost.group)
			end
		end
		stepEffects()

		local shake, flash = camera(f)
		-- lua: fixa no céu, menos na revelação, em que fica atrás dela
		if night < 0.75 then
			stage.hide(moon)
		elseif f >= FINAL then
			local eye = cam.CFrame.Position
			local spotM = eye + (world(BRANCH + V(0, 0, 8.5)) - eye).Unit * 165
			stage.place(moon, CFrame.lookAt(spotM, eye), Vector3.new(1.55, 1.55, 1.55))
		elseif moon.hidden then
			local spotM = world(V(34, 160, 62))
			stage.place(moon, CFrame.lookAlong(spotM, -Vector3.zAxis))
		end
		stage.flush()

		if params.Reduced then
			shake *= 0.25
			flash *= 0.35
		end
		-- o clarão rosa também esconde a troca de cenário
		white.BackgroundTransparency = 1 - math.clamp(flash, 0, 1)
		if shake > 0.01 then
			cam.CFrame *= CFrame.new(between(-shake, shake), between(-shake, shake), 0)
		end
		for i, label in titles do
			local a = 1 - smooth((f - TITLE - (i - 1) * 8) / 16)
			label.TextTransparency = a;
			(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = a
		end
	end

	local function sequence(): boolean
		table.sort(cues, function(a, b)
			return a.at < b.at
		end)
		local nextCue = 1
		while now < END do
			local dt = RunService.RenderStepped:Wait()
			if params.IsCancelled() then
				return false
			end
			now += math.min(dt, 0.1) * FPS
			while cues[nextCue] and cues[nextCue].at <= now do
				cues[nextCue].run()
				nextCue += 1
			end
			draw(dt)
		end
		return true
	end

	local ok, result = pcall(sequence)
	if not ok then
		warn("[FoxCatch]", result)
	end
	if not (ok and result) then
		for name in played do
			params.FadeSound(name, 0.2)
		end
	end
	folder:Destroy()
	gui:Destroy()
	grade:Destroy()
	for name, value in savedLight do
		(Lighting :: any)[name] = value
	end
	for atmosphere, density in savedDensity do
		atmosphere.Density = density
	end
	cam.FieldOfView, cam.CFrame = savedFov, savedView -- senão sobra um instante olhando o céu, sem o cenário
	return ok and result == true
end

return FoxCatch
