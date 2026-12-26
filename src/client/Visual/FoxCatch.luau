--!strict
-- Cinemática de captura da Raposa de Nove Caudas (só visual, no cliente). Não roda sozinha: o controller
-- chama Play(), que espera até o fim. Sequência: a isca voa em direção à lua → a raposa salta de uma margem
-- à outra e morde a isca no ar → pousa no telhado de um templo → o olho abre → ela vira para a câmera →
-- grita abrindo as caudas → uiva para o céu. Não pede clique do jogador.
-- O roteiro (tempos e câmeras, em quadros de 30 por segundo) veio da prévia tools/blender/divine_fox_cine.py.
-- O cenário é montado bem acima do mapa, com céu próprio, então fica igual em qualquer lugar.
-- Reduced = true (animações desligadas ou menos movimento) corta os clarões e quase todo o tremor.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaposaDivina = require(Shared.Animations.RaposaDivina) :: any
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)
local SakuraTree = require(Shared.Models.Map.SakuraTree)
local BoneAnimator = require(script.Parent.BoneAnimator)
local LeviathanCatch = require(script.Parent.LeviathanCatch)

local FoxCatch = {}

local TEMPLATE_ID = "divine_fox"
local STAGE_HEIGHT = 900 -- o cenário fica acima do mapa
local EYE_HEIGHT = 700 -- e a cena do olho, acima do cenário
local FPS = 30

-- Quadros em que cada parte começa
local T_LEAP, T_LAND, T_EYE, T_TURN, T_HOWL = 44, 122, 168, 236, 282
local BITE = T_LEAP + 42 -- mordida no alto do arco
local TOUCH = T_LAND + 14 -- pouso no telhado
local ROAR = T_HOWL + 30 -- as caudas abrem
local SKY = T_HOWL + 78 -- uivo para cima
local HOWL_END = T_HOWL + 126
local END = T_HOWL + 176

-- Palco, nos eixos da prévia: x = direita da tela, y = para dentro da tela, z = altura
local ROOF = Vector3.new(34, 0, 15.5)
local START = Vector3.new(-44, 0, 3)
local APEX = Vector3.new(-4, 0, 30)
local MOON_DISTANCE = 165

local function hex(value: string): Color3
	return Color3.fromHex(value)
end
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local GOLD = hex("#FFB727")
local PINKS = { hex("#FF8AC4"), hex("#FFC2E0"), hex("#E85BA8") }
local RING = hex("#FF8AD0")
local LILAC_L, LILAC, LILAC_D = hex("#CBB6FF"), hex("#A98CF2"), hex("#8063D6")
local LINER = hex("#140A22")

---------------------------------------------------------------------
-- Utilitários
---------------------------------------------------------------------

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Valor por pontos { tempo, valor, tempo, valor... }; soft suaviza cada trecho
local function keys(t: number, points: { number }, soft: boolean?): number
	if t <= points[1] then
		return points[2]
	end
	for i = 1, #points - 2, 2 do
		local a, va, b, vb = points[i], points[i + 1], points[i + 2], points[i + 3]
		if t <= b then
			local u = (t - a) / (b - a)
			return va + (vb - va) * (if soft then smooth(u) else u)
		end
	end
	return points[#points]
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
-- Em telas estreitas abre o ângulo para nada sair dos lados.
local function fieldOfView(cam: Camera, lens: number): number
	local size = cam.ViewportSize
	local aspect = math.clamp(size.X / math.max(size.Y, 1), 0.8, 16 / 9)
	return math.deg(2 * math.atan(18 / lens / aspect))
end

---------------------------------------------------------------------
-- Cenário
---------------------------------------------------------------------

type Place = (x: number, y: number, z: number) -> Vector3

local function buildStage(parent: Instance, at: Place)
	local rng = Random.new(7)
	local function box(
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		color: Color3,
		neon: boolean?
	): Part
		local part = block(parent, Vector3.new(sx, sz, sy), color, neon)
		part.CFrame = CFrame.new(at(x, y, z))
		return part
	end
	-- céu: caixa de cor chapada com estrelas (Neon escuro não recebe luz nem névoa de sombra)
	local night = hex("#2B1D55")
	box(0, 260, 100, 700, 2, 420, night, true)
	box(0, -260, 100, 700, 2, 420, night, true)
	box(-340, 0, 100, 2, 700, 420, night, true)
	box(340, 0, 100, 2, 700, 420, night, true)
	box(0, 0, 300, 700, 700, 2, night, true)
	for _ = 1, 130 do
		local s = rng:NextNumber(0.6, 1.3)
		box(rng:NextNumber(-230, 230), 256, rng:NextNumber(6, 170), s, 0.5, s, hex("#E7DCFF"), true)
	end
	-- mar com faixas de onda
	box(0, 0, -3, 1000, 1000, 6, hex("#2A2170"))
	for _ = 1, 170 do
		local light = rng:NextNumber() < 0.35
		box(
			rng:NextNumber(-110, 110),
			rng:NextNumber(-60, 160),
			0.04,
			rng:NextInteger(3, 12),
			rng:NextInteger(1, 2),
			0.12,
			if light then hex("#6E5BD0") else hex("#372C8A")
		)
	end
	-- margem de onde ela salta
	local dirt, grass = hex("#2E2458"), hex("#5A469F")
	for y = -30, 44, 2 do
		local edge = math.round(-40 + 1.5 * math.sin(y * 0.35) + 1.5 * math.sin(y * 0.13 + 2))
		box((edge - 110) / 2, y, 0, edge + 110, 2, 4, dirt)
		box((edge - 110) / 2, y, 2.4, edge + 110 + 0.6, 2, 0.8, grass)
	end
	-- ilha do templo
	for y = -20, 20, 2 do
		local half = math.round(math.sqrt(math.max(0, 21 ^ 2 - y * y)) + math.sin(y * 0.9))
		box(ROOF.X, y, -0.6, half * 2, 2, 3.2, dirt)
		box(ROOF.X, y, 1.2, half * 2 + 0.6, 2, 0.6, grass)
	end
	for i, tree in
		{
			{ -52, 14, 1.3 },
			{ -62, -4, 1.5 },
			{ -49, 27, 1.1 },
			{ -68, 22, 1.6 },
			{ -57, -17, 1.1 },
			{ 19, 13, 0.8 },
			{ 50, 13, 0.9 },
			{ 47, -15, 0.7 },
		}
	do
		local model = SakuraTree.build({ Scale = tree[3] })
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CastShadow = false
			end
		end
		model:PivotTo(
			CFrame.new(at(tree[1], tree[2], if tree[1] < 0 then 2.8 else 1.5)) * CFrame.Angles(0, i, 0)
		)
		model.Parent = parent
	end

	-- templo de dois andares. Medidas em blocos de U; a base fica em z = U / 2
	local U = 0.5
	local top = math.round(ROOF.Z / U)
	local function temple(
		x0: number,
		x1: number,
		y0: number,
		y1: number,
		z0: number,
		z1: number,
		color: Color3,
		neon: boolean?
	)
		local part = box(
			ROOF.X + (x0 + x1) / 2 * U,
			(y0 + y1) / 2 * U,
			(z0 + z1 + 1) / 2 * U,
			(x1 - x0 + 1) * U,
			(y1 - y0 + 1) * U,
			(z1 - z0 + 1) * U,
			color,
			neon
		)
		part.CastShadow = true
	end
	local tiles = { hex("#3A2A78"), hex("#4E3A9A") }
	local function roof(z: number, half: number, rise: number, flatTop: number)
		for k = 0, rise do
			local h = math.round(half - (half - flatTop) * (k / rise) ^ 0.75)
			temple(-h, h, -h, h, z + k, z + k, tiles[k % 2 + 1])
			if k == 0 then
				for _, s in { -1, 1 } do
					temple(-h, h, s * (h + 1), s * (h + 1), z, z, GOLD)
					temple(s * (h + 1), s * (h + 1), -h - 1, h + 1, z, z, GOLD)
				end
			end
		end
		for _, sx in { -1, 1 } do -- pontas viradas para cima
			for _, sy in { -1, 1 } do
				for i = 0, 6, 2 do
					local q = half + i // 2
					local cx, cy = sx * (q + 0.5), sy * (q + 0.5)
					temple(cx - 0.5, cx + 0.5, cy - 0.5, cy + 0.5, z + i, z + i + 1, GOLD)
				end
			end
		end
	end
	local stone, wall, wood, beam, lamp =
		hex("#6B5F99"), hex("#F3E3D2"), hex("#A3182F"), hex("#5A1226"), hex("#FFC45A")
	temple(-22, 22, -22, 22, 2, 5, stone)
	temple(-19, 19, -19, 19, 6, 6, stone)
	for _, floor in { { 7, 14, 14 }, { 20, top - 6, 10 } } do
		local z0, z1, h = floor[1], floor[2], floor[3]
		temple(-h + 2, h - 2, -h + 2, h - 2, z0, z1, wall)
		temple(-h - 1, h + 1, -h - 1, h + 1, z1, z1, beam)
		for _, a in { -h, -h // 3, h // 3, h } do
			for _, b in { -h, h } do
				temple(a - 1, a + 1, b - 1, b + 1, z0, z1, wood)
				if math.abs(a) ~= h then
					temple(b - 1, b + 1, a - 1, a + 1, z0, z1, wood)
				end
			end
		end
		temple(-2, 2, -h + 1, -h + 1, z0, z1 - 2, lamp, true)
	end
	roof(15, 23, 5, 11)
	roof(top - 5, 19, 4, 14)
	for _, x in { -15, 15 } do
		temple(x - 1, x + 1, -20, -18, 8, 11, lamp, true)
		temple(x, x, -19, -19, 12, 15, beam)
	end
end

-- Lua em voxel: um disco virado para a câmera. Devolve quem a posiciona.
local function buildMoon(parent: Instance): (cf: CFrame, size: number) -> ()
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local sizes: { Vector3 } = {}
	local function add(x: number, y: number, w: number, h: number, depth: number, color: Color3)
		local size = Vector3.new(w, h, 1)
		table.insert(parts, block(parent, size, color, true))
		table.insert(sizes, size)
		table.insert(offsets, CFrame.new(x, y, depth))
	end
	local pale, dark = hex("#A8946A"), hex("#86714A")
	for y = -25, 25 do
		add(0, y, math.floor(math.sqrt(25.5 ^ 2 - y * y)) * 2 + 1, 1, 0, pale)
	end
	for _, c in { { -9, 8, 5 }, { 10, -4, 6 }, { 3, 14, 3 }, { -6, -13, 4 } } do
		local r = c[3]
		for y = -r + 1, r - 1 do
			add(c[1], c[2] + y, math.floor(math.sqrt((r - 0.4) ^ 2 - y * y)) * 2 + 1, 1, 0.2, dark)
		end
	end
	local frames: { CFrame } = table.create(#parts)
	local current = 0
	return function(cf: CFrame, size: number)
		if size ~= current then
			current = size
			for i, part in parts do
				part.Size = sizes[i] * Vector3.new(size, size, 1)
			end
		end
		for i, offset in offsets do
			frames[i] = cf * CFrame.new(offset.X * size, offset.Y * size, -offset.Z)
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------------
-- Olho gigante
---------------------------------------------------------------------

-- Pálpebras felpudas em colunas que deslizam, íris em anéis e pupila em fenda. x cresce para a direita da tela.
local function buildEye(parent: Instance, center: CFrame): (open: number, pupil: number, gaze: number) -> ()
	block(parent, Vector3.new(120, 80, 1), BLACK).CFrame = center * CFrame.new(0, 0, -6)
	local iris: { BasePart } = {}
	local irisAt: { CFrame } = {}
	for x = -10, 10 do
		for y = -10, 10 do
			local d = math.sqrt(x * x + y * y)
			if d <= 9.8 then
				local ray = math.round(math.deg(math.atan2(y, x)) / 18) % 2 == 0
				local color = if d > 8.3 or (ray and d > 6.8)
					then hex("#A80F35")
					elseif d > 4.6 then hex("#FF2E55")
					else hex("#FF7A8E")
				table.insert(iris, block(parent, Vector3.one, color, true))
				table.insert(irisAt, CFrame.new(x, y + 0.5, -3))
			end
		end
	end
	local pupils: { BasePart } = {}
	for _ = -7, 7 do
		table.insert(pupils, block(parent, Vector3.one, BLACK))
	end
	local shineA = block(parent, Vector3.new(3, 3, 0.4), WHITE, true)
	local shineB = block(parent, Vector3.new(1.6, 1.6, 0.4), WHITE, true)

	type Strand = { x: number, side: number, from: number, height: number, depth: number }
	local lids: { BasePart } = {}
	local strands: { Strand } = {}
	local function strand(x: number, side: number, from: number, to: number, depth: number, color: Color3)
		table.insert(lids, block(parent, Vector3.new(1, to - from, 3), color))
		table.insert(strands, { x = x, side = side, from = from, height = to - from, depth = depth })
	end
	for x = -34, 34 do
		local t = (x + 20) / 40
		local lined = t > -0.04 and t < 1.22
		local tuft = 2 * math.abs(((x / 4.5) % 1) * 2 - 1)
		local up, down = if lined then 2.2 else 0, if lined then 1.2 else 0
		if lined then
			strand(x, 1, 0, up, 1.4, LINER)
			strand(x, -1, 0, down, 0.6, LINER)
		end
		strand(x, 1, up, 4.6 + tuft, 0.9, LILAC_D)
		strand(x, 1, 4.6 + tuft, 10 + tuft, 0.5, LILAC)
		strand(x, 1, 10 + tuft, 44, 0.2, LILAC_L)
		strand(x, -1, down, 2.6 + tuft, 0.3, LILAC_L)
		strand(x, -1, 2.6 + tuft, 44, 0, hex("#F4EAF6"))
	end
	local lidFrames: { CFrame } = table.create(#lids)
	local irisFrames: { CFrame } = table.create(#iris)
	return function(open: number, pupil: number, gaze: number)
		for i, s in strands do
			local t = (s.x + 20) / 40
			local slant = (t - 0.5) * 8.5
			local edge = slant
			if t >= 0 and t <= 1 then
				local arch = math.sin(math.pi * t)
				local middle = slant - 1.5 * arch
				local limit = if s.side > 0 then slant + 9.5 * arch ^ 0.7 else slant - 7.5 * arch ^ 0.8
				edge = middle + (limit - middle) * open
			end
			lidFrames[i] = center * CFrame.new(s.x, edge + s.side * (s.from + s.height / 2), s.depth)
		end
		Workspace:BulkMoveTo(lids, lidFrames, Enum.BulkMoveMode.FireCFrameChanged)
		for i, at in irisAt do
			irisFrames[i] = center * CFrame.new(gaze, 0, 0) * at
		end
		Workspace:BulkMoveTo(iris, irisFrames, Enum.BulkMoveMode.FireCFrameChanged)
		for i, part in pupils do
			local y = i - 8
			part.Size = Vector3.new(math.max(0.5, 2 * pupil * (1 - math.abs(y) / 8)), 1.02, 1)
			part.CFrame = center * CFrame.new(gaze, y + 0.5, -2.6)
		end
		shineA.CFrame = center * CFrame.new(gaze - 3.5, 4, -2)
		shineB.CFrame = center * CFrame.new(gaze + 3, -3, -2)
	end
end

---------------------------------------------------------------------
-- Cinemática
---------------------------------------------------------------------

type Bit = {
	part: BasePart,
	from: Vector3,
	velocity: Vector3,
	born: number, -- quadro
	life: number, -- s; math.huge = pétalas soltas no ar
	gravity: number,
	spin: number,
	phase: number,
}
type Ring = { parts: { BasePart }, at: CFrame, born: number, life: number, from: number, to: number }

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
	-- eixos da prévia → Roblox: a raposa olha para -Z, a câmera fica em -Z olhando para +Z
	local function at(x: number, y: number, z: number): Vector3
		return origin + Vector3.new(-x, z, y)
	end
	local function world(v: Vector3): Vector3
		return at(v.X, v.Y, v.Z)
	end
	local played: { [string]: boolean } = {}
	local function sound(name: string, volume: number?)
		played[name] = true
		params.Sound(name, volume)
	end

	local folder = Instance.new("Folder")
	folder.Name = "FoxCatch"
	folder.Parent = Workspace

	-- Luz: guarda e devolve no fim. O céu do jogo fica escondido, então o "sol" serve de refletor.
	local savedLight: { [string]: any } = {}
	for name, value in
		{
			ClockTime = 9.6,
			GeographicLatitude = 60,
			Brightness = 1.1,
			Ambient = hex("#6A5F96"),
			OutdoorAmbient = hex("#766BA6"),
			ExposureCompensation = -0.1,
			ColorShift_Top = BLACK,
		} :: { [string]: any }
	do
		savedLight[name] = (Lighting :: any)[name];
		(Lighting :: any)[name] = value
	end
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

	local gui = Instance.new("ScreenGui")
	gui.Name = "FoxCatchGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 19 -- embaixo das barras de cinema
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local function text(size: UDim2, position: UDim2, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Size = size
		label.Position = position
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.Visible = false
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 6
		stroke.Color = hex("#2A0F4A")
		stroke.Parent = label
		label.Parent = gui
		return label
	end
	local shout = text(UDim2.fromScale(0.8, 0.2), UDim2.fromScale(0.5, 0.78), WHITE)
	shout.Text = Localization.T("Divine_Howl")
	local rank = text(UDim2.fromScale(0.5, 0.06), UDim2.fromScale(0.5, 0.655), hex("#FF9AD2"))
	rank.Text = string.upper(Localization.T("Rarity_Divine"))
	local title = text(UDim2.fromScale(0.86, 0.12), UDim2.fromScale(0.5, 0.745), hex("#FFD83A"))
	title.Text = Localization.T("Divine_Fox")
	local details = text(UDim2.fromScale(0.5, 0.045), UDim2.fromScale(0.5, 0.84), WHITE)
	details.Text = params.Details or ""

	buildStage(folder, at)
	local setMoon = buildMoon(folder)
	local eyeFolder = Instance.new("Folder")
	eyeFolder.Name = "Eye"
	eyeFolder.Parent = folder
	-- a câmera olha para +Z: vira o olho para ela
	local eyeCenter = CFrame.new(origin + Vector3.new(0, EYE_HEIGHT, 0)) * CFrame.Angles(0, math.pi, 0)
	local setEye = buildEye(eyeFolder, eyeCenter)
	setEye(0.02, 5.5, -4.5)

	-- Raposa
	local fox = template:Clone()
	fox.Name = "Raposa"
	fox.Parent = folder
	local anim = BoneAnimator.new(fox, RaposaDivina)
	local jaw = fox:FindFirstChild("Jaw", true) :: Bone
	local mouthAt = fox:GetPivot():ToObjectSpace(jaw.WorldCFrame).Rotation:Inverse()
		* Vector3.new(0, 0.25, -1.35)

	-- pose do clipe no quadro pedido (sem mistura)
	local function pose(clip: string, frame: number)
		if anim.Current ~= clip then
			anim:Play(clip, 0)
		end
		anim.Time = frame / FPS
		anim:Step(0)
	end
	-- O tempo desacelera em volta da mordida
	local function leapClock(f: number): number
		return keys(f, {
			T_LEAP,
			6,
			T_LEAP + 14,
			19,
			BITE - 10,
			26,
			BITE,
			30,
			BITE + 14,
			34,
			T_LAND,
			41,
			TOUCH,
			52,
			TOUCH + 22,
			74,
		})
	end
	-- lugar no arco (nos eixos da prévia): sai do chão no quadro 10 do clipe e pousa no 52
	local function arc(clock: number): Vector3
		local u = math.clamp((clock - 10) / 42, 0, 1)
		local middle = APEX * 2 - (START + ROOF) / 2
		return START * (1 - u) ^ 2 + middle * (2 * u * (1 - u)) + ROOF * u * u
	end
	local PROFILE = CFrame.Angles(0, math.rad(90), 0)
	local foxSpot = START
	local function placeFox(f: number, dt: number)
		local facing = CFrame.new()
		if f < T_LAND + 38 then
			local clock = leapClock(f)
			pose("Salto", clock)
			foxSpot, facing = arc(clock), PROFILE
		else
			foxSpot = ROOF
			if f < T_HOWL then
				pose("Virar", math.clamp(f - T_TURN, 0, 42))
			elseif f < HOWL_END then
				pose("Uivo", f - T_HOWL)
			else
				if anim.Current ~= "Parado" then
					anim:Play("Parado", 0.5)
				end
				anim:Step(dt)
			end
		end
		fox:PivotTo(CFrame.new(world(foxSpot)) * facing)
	end
	placeFox(BITE, 0)
	local catchWorld = jaw.TransformedWorldCFrame * mouthAt
	local relative = catchWorld - origin
	local CATCH = Vector3.new(-relative.X, relative.Z, relative.Y)

	-- Isca e linha
	local fruit = Fruits.makePart(params.FruitId)
	fruit.Anchored = true
	fruit.CanCollide = false
	fruit.CanQuery = false
	fruit.Parent = folder
	local fruitColor = fruit.Color
	local line = block(folder, Vector3.new(0.07, 0.07, 1), WHITE)
	local rod = Vector3.new(-10, -62, 7)

	-- Luz rosa que acompanha a raposa por trás
	local lamp = block(folder, Vector3.one * 0.2, WHITE)
	lamp.Transparency = 1
	local glow = Instance.new("PointLight")
	glow.Range = 34
	glow.Brightness = 0.35
	glow.Color = hex("#FF9AD2")
	glow.Parent = lamp

	-- Partículas
	local now = 0
	local bits: { Bit } = {}
	local rings: { Ring } = {}
	local function bit(
		size: number,
		color: Color3,
		from: Vector3,
		velocity: Vector3,
		life: number,
		gravity: number,
		spin: number
	)
		table.insert(bits, {
			part = block(folder, Vector3.new(size, size, size * 0.4), color),
			from = from,
			velocity = velocity,
			born = now,
			life = life,
			gravity = gravity,
			spin = spin,
			phase = rng:NextNumber(0, 6),
		})
	end
	local function pink(): Color3
		return PINKS[rng:NextInteger(1, #PINKS)]
	end
	local function ring(cf: CFrame, from: number, to: number, life: number, thick: number)
		local parts: { BasePart } = {}
		for _ = 1, 40 do
			table.insert(parts, block(folder, Vector3.new(1, thick, thick), RING, true))
		end
		table.insert(rings, { parts = parts, at = cf, born = now, life = life, from = from, to = to })
	end
	for _ = 1, 90 do
		bit(
			rng:NextNumber(0.2, 0.45),
			pink(),
			Vector3.new(rng:NextNumber(-60, 60), rng:NextNumber(-14, 40), rng:NextNumber(4, 44)),
			Vector3.new(1.6, -0.3, -0.7),
			math.huge,
			0,
			2
		)
	end
	local bitParts: { BasePart } = {}
	local bitFrames: { CFrame } = {}
	local function stepBits()
		table.clear(bitParts)
		table.clear(bitFrames)
		for i = #bits, 1, -1 do
			local b = bits[i]
			local t = (now - b.born) / FPS
			if t > b.life then
				b.part:Destroy()
				table.remove(bits, i)
				continue
			end
			local loose = b.life == math.huge
			local travel = if loose then t else (1 - math.exp(-1.6 * t)) / 1.6
			local p = b.from + b.velocity * travel + Vector3.new(0, 0, b.gravity * t * t / 2)
			local sway = if loose then 1.2 else 0.3
			local x = p.X + sway * math.sin(t * 1.7 + b.phase)
			local z = p.Z + sway * 0.4 * math.cos(t * 2.3 + b.phase)
			if loose then
				x = -60 + (x + 60) % 120
				z = 3 + (z - 3) % 42
			end
			table.insert(bitParts, b.part)
			table.insert(
				bitFrames,
				CFrame.new(at(x, p.Y, z)) * CFrame.Angles(t * b.spin + b.phase, t * b.spin * 0.7, b.phase)
			)
			if not loose then
				b.part.Transparency = smooth((t / b.life - 0.65) / 0.35)
			end
		end
		Workspace:BulkMoveTo(bitParts, bitFrames, Enum.BulkMoveMode.FireCFrameChanged)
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
			for k, part in r.parts do
				local angle = k / #r.parts * math.pi * 2
				part.CFrame = r.at * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, radius)
				part.Size = Vector3.new(radius * 3.6 / #r.parts, part.Size.Y, part.Size.Z)
				part.Transparency = u * u
			end
		end
	end

	-- Quadros de impacto: por um instante a raposa vira silhueta num fundo estourado
	local marks: { Highlight } = {}
	for _, item in fox:GetChildren() do
		if item:IsA("MeshPart") then
			local mark = Instance.new("Highlight")
			mark.Adornee = item
			mark.FillTransparency = 0
			mark.OutlineTransparency = 1
			mark.DepthMode = Enum.HighlightDepthMode.Occluded
			mark.Enabled = false
			mark:SetAttribute("Neon", item.Name)
			mark.Parent = folder
			table.insert(marks, mark)
		end
	end
	local function silhouette(inverted: boolean?)
		for _, mark in marks do
			mark.Enabled = inverted ~= nil
			local name = mark:GetAttribute("Neon")
			mark.FillColor = if name == "Neon_Olhos"
				then hex("#FF2E55")
				elseif name == "Neon_Luz" then hex("#3DF0D8")
				elseif inverted then WHITE
				else BLACK
		end
	end

	local function look(from: Vector3, to: Vector3, lens: number, roll: number?)
		cam.CFrame = CFrame.lookAt(world(from), world(to)) * CFrame.Angles(0, 0, math.rad(roll or 0))
		cam.FieldOfView = fieldOfView(cam, lens)
	end
	-- a lua fica sempre atrás do ponto pedido, visto da câmera
	local function moonBehind(from: Vector3, through: Vector3, size: number)
		local eye = world(from)
		local spot = eye + (world(through) - eye).Unit * MOON_DISTANCE
		setMoon(CFrame.lookAt(spot, eye), size)
	end

	-- Acontecimentos, cada um no seu quadro
	local function above(z: number): Vector3
		return ROOF + Vector3.new(0, 0, z)
	end
	type Cue = { at: number, run: () -> () }
	local cues: { Cue } = {}
	local function cue(frame: number, run: () -> ())
		table.insert(cues, { at = frame, run = run })
	end
	cue(0, function()
		sound("Throw")
	end)
	cue(T_LEAP + 6, function()
		sound("Throw", 1)
	end)
	cue(BITE, function()
		fruit:Destroy()
		line:Destroy()
		sound("Hit", 1)
		sound("ImpactoAnime", 0.8)
		for _ = 1, 40 do
			local v = rng:NextUnitVector() * rng:NextNumber(4, 13)
			bit(
				rng:NextNumber(0.2, 0.5),
				if rng:NextNumber() < 0.7 then fruitColor else WHITE,
				CATCH,
				v,
				1.5,
				-9,
				5
			)
		end
	end)
	cue(TOUCH, function()
		sound("Hit", 1)
		ring(CFrame.new(world(above(0.5))), 2, 17, 0.7, 0.5)
		for _ = 1, 70 do
			local a = rng:NextNumber(0, math.pi * 2)
			local v = Vector3.new(math.cos(a), math.sin(a), 0) * rng:NextNumber(6, 17)
				+ Vector3.new(0, 0, rng:NextNumber(2, 11))
			local color = if rng:NextNumber() < 0.75 then pink() else hex("#4E3A9A")
			bit(rng:NextNumber(0.3, 0.8), color, ROOF + v * 0.12, v, 1.3, -16, 5)
		end
	end)
	cue(T_EYE, function()
		sound("EggSuspense")
	end)
	cue(T_EYE + 33, function()
		sound("ImpactoAnime", 0.8)
	end)
	cue(T_EYE + 64, function()
		eyeFolder:Destroy()
	end)
	cue(T_TURN + 13, function()
		sound("Throw", 0.4)
	end)
	cue(ROAR, function()
		sound("Legendary", 1)
		sound("ImpactoAnime", 0.8)
		shout.Visible = true
	end)
	for k = 0, 5 do
		cue(ROAR + k * 8, function()
			local mouth = above(7.2) - Vector3.new(0, 3.5, 0)
			ring(CFrame.new(world(mouth)) * CFrame.Angles(math.rad(80), 0, 0), 1.5, 21, 0.75, 0.5)
			for _ = 1, 24 do
				local a, b = rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.25, 1.2)
				local v = Vector3.new(
					math.cos(a) * math.cos(b) * 1.2,
					-math.abs(math.sin(a) * math.cos(b)) * 0.9 + 0.15,
					math.sin(b)
				) * rng:NextNumber(9, 26)
				bit(rng:NextNumber(0.25, 0.65), pink(), above(4) + Vector3.new(0, 0.5, 0), v, 2, -3, 6)
			end
		end)
	end
	cue(SKY + 8, function()
		shout.Visible = false
	end)
	cue(SKY + 24, function()
		sound("Hatch")
		rank.Visible, title.Visible, details.Visible = true, true, true
	end)

	local titleSize = title.Size
	local function draw(dt: number)
		local f = now
		placeFox(f, dt)
		stepBits()
		lamp.CFrame = CFrame.new(world(foxSpot + Vector3.new(0, 7, 9)))

		-- a isca vai em arco até a boca dela
		if f < BITE then
			local u = f / BITE
			local spot = Vector3.new(-8, -48, 9):Lerp(CATCH, u) + Vector3.new(0, 0, 6 * math.sin(math.pi * u))
			local a, b = world(rod), world(spot)
			fruit.CFrame = CFrame.new(b) * CFrame.Angles(f * 0.16, f * 0.1, 0)
			line.Size = Vector3.new(0.06, 0.06, (b - a).Magnitude)
			line.CFrame = CFrame.lookAt((a + b) / 2, b)
			if f < T_LEAP then -- 1) a isca voa em direção à lua
				local k = smooth(f / T_LEAP)
				local from = spot + Vector3.new(1.5 - 2 * k, -13 - 3 * k, 1.2 - 2.5 * k)
				look(from, spot + Vector3.new(0, 0, 0.8), 34)
				moonBehind(from, spot + Vector3.new(3.5, 0, 3), 1)
			end
		end
		local shake, flash = 0, 0
		if f >= T_LEAP and f < T_LAND then -- 2) salto de uma margem à outra
			local near = keys(f, { T_LEAP, 0, BITE - 6, 1, BITE + 10, 1, T_LAND, 0.2 }, true)
			local from = Vector3.new(-7, -66, 15):Lerp(Vector3.new(CATCH.X - 4, -30, CATCH.Z - 5), near)
			local body = foxSpot + Vector3.new(0, 0, 4)
			local to = Vector3.new(-7, 0, 18):Lerp(body:Lerp(CATCH, 0.35), 0.25 + 0.7 * near)
			look(from, to, 33, 3 * math.sin((f - T_LEAP) / (T_LAND - T_LEAP) * 3))
			moonBehind(from, Vector3.new(-5, 0, 28):Lerp(CATCH - Vector3.new(2.5, 0, 0.5), near), 1.25)
			flash = keys(f, { BITE - 1, 0, BITE, 1, BITE + 5, 0 })
			shake = 0.35 * keys(f, { BITE - 1, 0, BITE, 1, BITE + 12, 0 })
		elseif f >= T_LAND and f < T_EYE then -- 3) pouso no templo, contra a lua
			local k = (f - T_LAND) / (T_EYE - T_LAND)
			local from = Vector3.new(ROOF.X - 7 + 3 * k, -34 + 5 * k, 14.5)
			look(from, above(5.2), 32)
			moonBehind(from, above(7.5), 1.35)
			shake = 0.8 * keys(f, { TOUCH - 1, 0, TOUCH, 1, TOUCH + 14, 0 })
		elseif f >= T_EYE and f < T_TURN - 4 then -- 4) o olho abre
			local t = (f - T_EYE) / FPS
			local open = 0.1 * smooth((t - 0.45) / 0.25)
			if t >= 1.1 then
				local u = math.min((t - 1.1) / 0.2, 1) - 1
				open += 0.9 * (1 + 2.2 * u ^ 3 + 1.2 * u * u)
			end
			setEye(
				math.max(open, 0.02),
				5.5 - 3.75 * smooth((t - 1.35) / 0.16),
				-4.5 + 4.5 * smooth((t - 1.7) / 0.12)
			)
			local distance = 67 - 6 * smooth(t / 1.1) - (if t > 1.1 then 7 else 0)
			cam.CFrame = eyeCenter * CFrame.new(0, 0, distance)
			cam.FieldOfView = fieldOfView(cam, 40)
			flash = 0.7 * keys(t, { 1.09, 0, 1.12, 1, 1.3, 0 })
			shake = 0.6 * keys(t, { 1.09, 0, 1.12, 1, 1.5, 0 })
		elseif f >= T_TURN - 4 and f < T_HOWL then -- 5) vira para a câmera
			local k = smooth((f - T_TURN + 4) / 46)
			local from = Vector3.new(ROOF.X - 5 + 3 * k, -27 + k, ROOF.Z + 1.5)
			look(from, above(6) - Vector3.new(1.5 - 1.5 * k, 0, 0), 32)
			moonBehind(from, above(9), 1.35)
		elseif f >= T_HOWL then -- 6) grito com as caudas abrindo, uivo e nome
			local push = keys(f, { T_HOWL, 0, ROAR - 4, 1, ROAR + 4, -0.55, SKY, -0.75, END, -1.1 }, true)
			local side = keys(f, { ROAR + 20, 0, SKY + 6, 1 }, true)
			local from = Vector3.new(ROOF.X - 2 - 13 * side, -26 + 5 * push + 1.5 * side, ROOF.Z + 1.5 - side)
			look(from, above(6.2 + 0.5 * side - 1.6 * smooth((f - SKY - 20) / 20)), 32, 2.5 * side)
			moonBehind(from, above(9), 1.45)
			flash = 0.8 * keys(f, { ROAR - 1, 0, ROAR, 1, ROAR + 6, 0 })
			shake = 0.55 * keys(f, { ROAR - 1, 0, ROAR, 1, ROAR + 40, 0.45, ROAR + 66, 0 })
		end

		if params.Reduced then
			shake *= 0.25
			flash = 0
		else
			-- dois quadros de silhueta em cada golpe
			local hit = if f >= ROAR then f - ROAR else f - BITE
			if hit >= 0 and hit < 5 then
				silhouette(hit >= 2.5)
			elseif marks[1].Enabled then
				silhouette(nil)
			end
		end
		grade.Brightness = 0.55 * flash
		if shake > 0.01 then
			cam.CFrame *= CFrame.new(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), 0)
		end
		if shout.Visible then
			shout.Rotation = -5 + rng:NextNumber(-2, 2)
			shout.TextTransparency = smooth((f - SKY + 6) / 12)
		end
		if title.Visible then
			local pop = 1 + 0.6 * (1 - smooth((f - SKY - 24) / 7))
			title.Size = UDim2.fromScale(titleSize.X.Scale * pop, titleSize.Y.Scale * pop)
		end
	end

	local function sequence(): boolean
		table.sort(cues, function(a, b)
			return a.at < b.at
		end)
		while now < END do
			local dt = RunService.RenderStepped:Wait()
			if params.IsCancelled() then
				return false
			end
			now += math.min(dt, 0.1) * FPS
			while cues[1] and cues[1].at <= now do
				table.remove(cues, 1).run()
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
