--!strict
-- Cinemática de captura do Leviatã Divino (só visual, no cliente). Não roda sozinha: o controller chama
-- Play(), que espera até o fim. Sequência: sombra circulando a isca → olho abrindo no escuro → ele explode
-- para fora do mar → morde a fruta → o jogador puxa a linha → salto → rugido. Se o jogador não clicar (AFK),
-- o Leviatã solta a briga e avança até ele: a captura acontece do mesmo jeito.
-- Os quadros de impacto são estilo anime: a tela vira uma cor só e o dragão vira silhueta.
-- Reduced = true (animações desligadas ou menos movimento) tira as trocas de cor da tela inteira.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeviataDivino = require(Shared.Animations.LeviataDivino) :: any
local Fruits = require(Shared.Fruits)
local Localization = require(Shared.Localization)
local Zones = require(Shared.Zones)
local BoneAnimator = require(script.Parent.BoneAnimator)
local LeviathanShadowData = require(script.Parent.LeviathanShadowData) :: any

local LeviathanCatch = {}

export type Params = {
	Target: Vector3, -- onde a isca caiu
	Toward: Vector3, -- direção (plana) do mar para a doca
	Camera: Camera,
	Character: Model?,
	RodPose: ((clone: Model) -> ())?, -- põe a cópia do jogador na pose de pesca
	Details: string?, -- linha extra no título (renda)
	FruitId: string,
	Reduced: boolean,
	Landed: boolean?, -- a isca acabou de cair na água de verdade: a cena não repete a queda
	Sound: (name: string, volume: number?) -> (),
	LoopSound: (name: string, volume: number?) -> (),
	FadeSound: (name: string, seconds: number) -> (), -- para um som (ou loop) antes do fim
	IsCancelled: () -> boolean,
}

local TEMPLATE_ID = "divine_leviathan"
local SCALE = 3.2
local WATERLINE = 2.6 * SCALE -- altura do modelo que fica embaixo d'água quando ele emerge
local PULLS = 3 -- cliques para puxar
local AFK_TIME = 4 -- s sem nenhum clique: ele avança até o jogador
local CHARGE = 30 -- studs que ele avança no caso AFK
local STAGE_DISTANCE = 58 -- do jogador até a isca
local BITE_TIME = 1.0 -- s: a boca fecha neste ponto da animação Morder
local TUG_FROM, TUG_TO = 46 / 30, 68 / 30 -- trecho que se repete enquanto ele briga com a linha
local EYE_HEIGHT = 900 -- a cena do olho é montada bem acima do mapa

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local CYAN = Color3.fromHex("#35E4FF")
local GOLD = Color3.fromHex("#FFD83A")
local RED = Color3.fromHex("#FF1F3D")
local FOAM = Color3.fromHex("#E9FBFF")
local SHADOW = Color3.fromHex("#04102B")
-- tons da sombra (LeviathanShadowData): o dragão visto pela água
local SHADOW_TONES: { [string]: { color: Color3, neon: boolean, lift: number } } = {
	N = { color = Color3.fromHex("#030A1F"), neon = false, lift = 0 },
	B = { color = Color3.fromHex("#0D2C70"), neon = false, lift = 0 },
	W = { color = Color3.fromHex("#2E5FB0"), neon = false, lift = 0.02 },
	G = { color = Color3.fromHex("#A07E28"), neon = false, lift = 0.03 },
	L = { color = Color3.fromHex("#1FB4D9"), neon = true, lift = 0.05 },
	E = { color = Color3.fromHex("#FFD83A"), neon = true, lift = 0.07 },
}

-- Quadro de impacto. flat: tela de uma cor, dragão em silhueta, estrela e linhas de velocidade afiadas.
-- manga: a cena real em preto e branco, com contorno grosso, num plano fechado (shot).
type ImpactFrame = {
	mode: string,
	hold: number,
	ground: Color3?,
	body: Color3?,
	glow: Color3?,
	eyes: Color3?,
	spikes: Color3?,
	star: Color3?,
	shot: number?,
	roll: number?,
	zoom: number?,
}
local function flat(
	hold: number,
	ground: Color3,
	body: Color3,
	glow: Color3,
	eyes: Color3,
	star: Color3,
	roll: number,
	zoom: number
): ImpactFrame
	return {
		mode = "flat",
		hold = hold,
		ground = ground,
		body = body,
		glow = glow,
		eyes = eyes,
		spikes = body,
		star = star,
		roll = roll,
		zoom = zoom,
	}
end
local function manga(hold: number, shot: number, roll: number, zoom: number): ImpactFrame
	return { mode = "manga", hold = hold, shot = shot, roll = roll, zoom = zoom }
end
local IMPACT_BITE: { ImpactFrame } = {
	flat(0.06, WHITE, BLACK, BLACK, RED, RED, 0, 1),
	flat(0.06, BLACK, WHITE, CYAN, RED, CYAN, 7, 0.85),
	manga(0.11, 1, -8, 1),
	flat(0.06, RED, BLACK, WHITE, WHITE, WHITE, -9, 0.9),
	manga(0.11, 2, 10, 1),
	flat(0.06, BLACK, RED, WHITE, WHITE, WHITE, 4, 0.75),
	flat(0.15, WHITE, BLACK, RED, RED, RED, -3, 0.6),
}
local IMPACT_ROAR: { ImpactFrame } = {
	flat(0.06, BLACK, WHITE, CYAN, RED, RED, 0, 1),
	manga(0.11, 1, 9, 1),
	flat(0.06, CYAN, SHADOW, WHITE, GOLD, WHITE, -8, 0.85),
	manga(0.11, 2, -10, 1),
	flat(0.06, RED, BLACK, WHITE, WHITE, BLACK, 6, 0.8),
	flat(0.16, WHITE, BLACK, CYAN, RED, CYAN, -4, 0.62),
}
local IMPACT_RISE: { ImpactFrame } = {
	flat(0.06, WHITE, SHADOW, CYAN, GOLD, CYAN, 0, 1),
	flat(0.06, SHADOW, CYAN, WHITE, GOLD, WHITE, 8, 0.8),
	flat(0.12, WHITE, BLACK, CYAN, RED, GOLD, -5, 0.68),
}

type Drop = { part: BasePart, velocity: Vector3, spin: Vector3, life: number, age: number }

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function outBack(t: number): number
	local u = t - 1
	return 1 + 2.4 * u * u * u + 1.4 * u * u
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

---------------------------------------------------------------------
-- Olho gigante em voxel
---------------------------------------------------------------------

type Eye = { Set: (open: number, pupil: number, look: number) -> (), Center: CFrame }

local function buildEye(parent: Instance, origin: Vector3): Eye
	local center = CFrame.new(origin)
	local rng = Random.new(3)
	-- caixa escura em volta
	for _, side in { { 0, 0, -9, 160, 100, 1 }, { 0, 0, 60, 160, 100, 1 } } do
		block(parent, Vector3.new(side[4], side[5], side[6]), Color3.fromHex("#020613")).CFrame = center
			* CFrame.new(side[1], side[2], side[3])
	end
	for _, s in { -1, 1 } do
		block(parent, Vector3.new(1, 100, 80), BLACK).CFrame = center * CFrame.new(s * 80, 0, 25)
		block(parent, Vector3.new(160, 1, 80), BLACK).CFrame = center * CFrame.new(0, s * 50, 25)
	end

	-- contorno: amêndoa inclinada, brava
	local function upper(x: number): number
		return 7.2 * math.max(0, 1 - (x / 17) ^ 2) ^ 0.7 + x * 0.24
	end
	local function lower(x: number): number
		return -5.4 * math.max(0, 1 - (x / 17) ^ 2) ^ 0.9 + x * 0.24
	end
	local function line(x: number): number
		return x * 0.24 - 0.6 * math.max(0, 1 - (x / 17) ^ 2)
	end

	-- íris: anéis de blocos acesos
	local iris: { BasePart } = {}
	local irisBase: { CFrame } = {}
	for x = -17, 17 do
		for y = math.floor(lower(x)) - 1, math.ceil(upper(x)) + 1 do
			local r = math.sqrt(x * x + y * y)
			local color, neon
			if r < 3.4 then
				color, neon = Color3.fromHex("#FFF6B0"), true
			elseif r < 5.6 then
				color, neon = GOLD, true
			elseif r < 7.6 then
				color, neon = Color3.fromHex("#FF9A1F"), true
			elseif r < 8.8 then
				color, neon = Color3.fromHex("#8A2E08"), false
			else
				color, neon = Color3.fromHex("#33120A"), false
			end
			local cell = block(parent, Vector3.new(1, 1, 1), color, neon)
			cell.CFrame = center * CFrame.new(x, y, -1 - rng:NextNumber(0, 0.4))
			if r < 8.8 then
				table.insert(iris, cell)
				table.insert(irisBase, CFrame.new(x, y, -1))
			end
		end
	end
	local pupil: { BasePart } = {}
	for _ = -6, 6 do
		table.insert(pupil, block(parent, Vector3.new(1, 1.02, 1), BLACK))
	end
	local shine = block(parent, Vector3.new(1.4, 1.4, 0.4), WHITE, true)

	-- pálpebras: colunas de escamas que deslizam para cima e para baixo
	local lids: { BasePart } = {}
	local lidInfo: { { x: number, side: number, k: number, z: number } } = {}
	local blues = {
		Color3.fromHex("#0B1C4D"),
		Color3.fromHex("#12348C"),
		Color3.fromHex("#1F5FD6"),
		Color3.fromHex("#12348C"),
	}
	for x = -28, 28 do
		for _, side in { 1, -1 } do
			for k = 0, 5 do
				local color = if k == 0
					then (if side > 0 then Color3.fromHex("#FFB727") else Color3.fromHex("#0B1C4D"))
					else blues[(k + math.abs(x) // 2) % 4 + 1]
				local height = if k == 0 then 1 else 4
				local part = block(parent, Vector3.new(1, height, 1.6), color)
				table.insert(lids, part)
				local depth = if k == 0 then 0.9 else 0.4 + ((k + x) % 3) * 0.35
				table.insert(lidInfo, { x = x, side = side, k = k, z = depth })
			end
		end
	end
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 40
	light.Brightness = 0
	local lamp = block(parent, Vector3.one, BLACK)
	lamp.Transparency = 1
	lamp.CFrame = center * CFrame.new(0, 0, 12)
	light.Parent = lamp
	local fill = Instance.new("PointLight")
	fill.Color = Color3.fromHex("#4C8DFF")
	fill.Range = 60
	fill.Brightness = 1.6
	local fillLamp = lamp:Clone()
	fillLamp:ClearAllChildren()
	fillLamp.CFrame = center * CFrame.new(-14, 16, 24)
	fillLamp.Parent = parent
	fill.Parent = fillLamp

	local cframes: { CFrame } = table.create(#lids)
	local irisFrames: { CFrame } = table.create(#iris)
	local function set(open: number, pupilWidth: number, look: number)
		for i, info in lidInfo do
			local x = info.x
			local edge
			if math.abs(x) >= 17 then
				edge = x * 0.24
			else
				edge = line(x) + ((if info.side > 0 then upper(x) else lower(x)) - line(x)) * open
			end
			local y = if info.k == 0 then 0.5 else 1 + (info.k - 1) * 4 + 2
			cframes[i] = center * CFrame.new(x, edge + info.side * y, info.z)
		end
		Workspace:BulkMoveTo(lids, cframes, Enum.BulkMoveMode.FireCFrameChanged)
		for i, base in irisBase do
			irisFrames[i] = center * CFrame.new(look, 0, 0) * base
		end
		Workspace:BulkMoveTo(iris, irisFrames, Enum.BulkMoveMode.FireCFrameChanged)
		for i, part in pupil do
			local y = i - 7
			local w = math.max(0.4, pupilWidth * (1 - (math.abs(y) / 7) ^ 2))
			part.Size = Vector3.new(w, 1.02, 1)
			part.CFrame = center * CFrame.new(look, y, -0.35)
		end
		shine.CFrame = center * CFrame.new(look - 3, 3.2, -0.1)
		shine.Transparency = if open > 0.7 then 0 else 1
		light.Brightness = 3 * open
	end
	set(0, 4, 0)
	return { Set = set, Center = center }
end

---------------------------------------------------------------------
-- Sombra embaixo da água
---------------------------------------------------------------------

type Shadow = {
	Update: (center: Vector3, angle: number, radius: number, alpha: number, t: number) -> (),
	Head: () -> Vector3,
	Destroy: () -> (),
}

-- O Leviatã visto de cima, montado com os voxels do próprio modelo. Cada grupo (cabeça, anel do corpo, asa,
-- pata, cauda) segue o rastro da cabeça, então o corpo inteiro serpenteia.
local function buildShadow(parent: Instance): Shadow
	local unit = SCALE * 0.1 -- studs por voxel
	local holder = Instance.new("Folder")
	holder.Name = "Shadow"
	holder.Parent = parent
	local parts: { BasePart } = {}
	local clear: { number } = {}
	local groups: { { name: string, back: number, first: number, offsets: { CFrame } } } = {}
	for index, raw in LeviathanShadowData do
		local group = { name = raw[1], back = raw[2] * unit, first = #parts, offsets = {} }
		for _, text in string.split(raw[3], ";") do
			local v = string.split(text, ",")
			local tone = SHADOW_TONES[v[5]]
			local part = block(
				holder,
				Vector3.new((tonumber(v[3]) or 1) * unit, 0.1, (tonumber(v[4]) or 1) * unit),
				tone.color,
				tone.neon
			)
			table.insert(parts, part)
			table.insert(clear, if v[5] == "L" then 0.25 elseif v[5] == "E" then 0 else 0.1)
			table.insert(
				group.offsets,
				CFrame.new(
					(tonumber(v[1]) or 0) * unit,
					tone.lift + (index % 4) * 0.012,
					(tonumber(v[2]) or 0) * unit
				)
			)
		end
		table.insert(groups, group)
	end
	local cframes: { CFrame } = table.create(#parts)
	local headAt = Vector3.zero
	return {
		Update = function(center: Vector3, angle: number, radius: number, alpha: number, t: number)
			for _, group in groups do
				local a = angle - group.back / radius
				local sway = math.sin(group.back * 0.11 - t * 4.2) * (0.5 + group.back * 0.02)
				local turn = math.cos(group.back * 0.11 - t * 4.2) * 0.12
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
				local spot = center + out * (radius + sway) + Vector3.new(0, 1.3, 0)
				if group.name == "Head" then
					headAt = spot
				elseif group.name == "WingR" or group.name == "WingL" then
					turn += (if group.name == "WingR" then 1 else -1) * 0.2 * math.sin(t * 3.4)
				elseif
					#group.name <= 6
					and group.name ~= "Fluke"
					and string.sub(group.name, 1, 3) ~= "Seg"
				then
					turn += 0.35 * math.sin(t * 5 + group.back) -- patas remando
				end
				local base = CFrame.lookAlong(spot, tangent) * CFrame.Angles(0, turn, 0)
				for i, offset in group.offsets do
					cframes[group.first + i] = base * offset
				end
			end
			Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
			for i, part in parts do
				local value = 1 - (1 - clear[i]) * alpha
				if math.abs(part.Transparency - value) > 0.01 then
					part.Transparency = value
				end
			end
		end,
		Head = function()
			return headAt
		end,
		Destroy = function()
			holder:Destroy()
		end,
	}
end

---------------------------------------------------------------------
-- Cinemática
---------------------------------------------------------------------

-- Toca tudo e espera terminar. Devolve false se foi cancelada (ou se o modelo não está no jogo).
function LeviathanCatch.Play(params: Params): boolean
	local models = ReplicatedStorage:FindFirstChild("CharacterModels")
	local template = models and models:FindFirstChild(TEMPLATE_ID)
	if not template or not template:IsA("Model") then
		warn("[LeviathanCatch] modelo", TEMPLATE_ID, "não está em ReplicatedStorage.CharacterModels")
		return false
	end

	local cam = params.Camera
	local toward = params.Toward
	local target = Vector3.new(params.Target.X, Zones.WaterLevel, params.Target.Z)
	local right = toward:Cross(Vector3.yAxis).Unit
	local up = Vector3.yAxis
	local rng = Random.new()
	local played: { [string]: boolean } = {} -- para calar tudo se a cena for cancelada
	local function sound(name: string, volume: number?)
		played[name] = true
		params.Sound(name, volume)
	end

	local folder = Instance.new("Folder")
	folder.Name = "LeviathanCatch"
	folder.Parent = Workspace

	-- Luz: guarda e devolve no fim
	local lightProps = {
		"ClockTime",
		"Brightness",
		"Ambient",
		"OutdoorAmbient",
		"ExposureCompensation",
		"GeographicLatitude",
	}
	local savedLight: { [string]: any } = {}
	for _, name in lightProps do
		savedLight[name] = (Lighting :: any)[name]
	end
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "LeviathanGrade"
	grade.Parent = Lighting
	local savedFov = cam.FieldOfView

	-- Interface própria
	local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "LeviathanCatchGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 19 -- embaixo das barras de cinema
	gui.Parent = playerGui
	local lines = Instance.new("Frame")
	lines.AnchorPoint = Vector2.new(0.5, 0.5)
	lines.Position = UDim2.fromScale(0.5, 0.5)
	lines.Size = UDim2.fromScale(1.7, 1.7)
	lines.SizeConstraint = Enum.SizeConstraint.RelativeXX
	lines.BackgroundTransparency = 1
	lines.Visible = false
	lines.Parent = gui
	local lineFrames: { Frame } = {}
	for i = 1, 34 do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.BorderSizePixel = 0
		f.Rotation = i * (180 / 34)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.24, 0.1),
			NumberSequenceKeypoint.new(0.33, 1),
			NumberSequenceKeypoint.new(0.67, 1),
			NumberSequenceKeypoint.new(0.76, 0.1),
			NumberSequenceKeypoint.new(1, 0),
		})
		g.Parent = f
		f.Parent = lines
		table.insert(lineFrames, f)
	end
	local function shuffleLines(color: Color3)
		lines.Visible = true
		for i, f in lineFrames do
			f.Rotation = i * (180 / #lineFrames) + rng:NextNumber(-3, 3)
			f.Size = UDim2.new(1, 0, 0, rng:NextInteger(2, 16))
			f.BackgroundColor3 = color
		end
	end
	local function text(size: UDim2, position: UDim2, color: Color3, stroke: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Size = size
		label.Position = position
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.Visible = false
		local s = Instance.new("UIStroke")
		s.Thickness = 6
		s.Color = stroke
		s.Parent = label
		label.Parent = gui
		return label
	end
	local white = Instance.new("Frame")
	white.Size = UDim2.fromScale(1, 1)
	white.BackgroundColor3 = WHITE
	white.BackgroundTransparency = 1
	white.BorderSizePixel = 0
	white.ZIndex = 5
	white.Parent = gui
	local function flash(strength: number, seconds: number, color: Color3?)
		white.BackgroundColor3 = color or WHITE
		white.BackgroundTransparency = 1 - (if params.Reduced then strength * 0.35 else strength)
		TweenService:Create(white, TweenInfo.new(seconds), { BackgroundTransparency = 1 }):Play()
	end

	-- Dragão
	local dragon = template:Clone()
	dragon.Name = "Leviata"
	dragon:ScaleTo(SCALE)
	dragon.Parent = folder
	local anim = BoneAnimator.new(dragon, LeviataDivino)
	local jaw = dragon:FindFirstChild("Jaw", true) :: Bone
	local head = dragon:FindFirstChild("Head", true) :: Bone
	local jawRest = dragon:GetPivot():ToObjectSpace(jaw.WorldCFrame)
	local mouthLocal = jawRest.Rotation:Inverse() * (Vector3.new(0, 0.25, -1.9) * SCALE)
	local function mouth(): Vector3
		return jaw.TransformedWorldCFrame * mouthLocal
	end
	local facing = CFrame.lookAlong(Vector3.zero, toward)
	-- posição em que a boca fecha exatamente em cima da isca
	dragon:PivotTo(facing)
	anim:Play("Morder", 0)
	anim:Step(BITE_TIME)
	local biteOffset = mouth()
	local home = Vector3.new(target.X - biteOffset.X, Zones.WaterLevel - WATERLINE, target.Z - biteOffset.Z)
	local hidden = home - up * 40
	local position = hidden
	dragon:PivotTo(facing + position)

	local fruit = Fruits.makePart(params.FruitId)
	fruit.Anchored = true
	fruit.CanCollide = false
	fruit.CanQuery = false
	fruit.Parent = folder
	local line = block(folder, Vector3.new(0.07, 0.07, 1), WHITE)
	-- luz que acompanha a câmera: mostra as cores do dragão mesmo de noite
	local lamp = block(folder, Vector3.one * 0.2, WHITE)
	lamp.Transparency = 1
	local lampLight = Instance.new("PointLight")
	lampLight.Range = 60
	lampLight.Brightness = 0.3
	lampLight.Color = Color3.fromHex("#E6EEFF")
	lampLight.Parent = lamp
	line.Transparency = 1

	-- Palco: cópia do jogador numa ponta de doca perto da isca (mares distantes ficam longe da doca de verdade)
	local stage = Instance.new("Folder")
	stage.Name = "Stage"
	stage.Parent = folder
	local stageAt = target + toward * STAGE_DISTANCE + up * 1.6
	local wood = { Color3.fromHex("#8A5A34"), Color3.fromHex("#9C6B42") }
	for i = 0, 11 do
		block(stage, Vector3.new(11, 0.8, 1.45), wood[i % 2 + 1]).CFrame = facing
			+ stageAt
			+ toward * (i * 1.5 - 3)
	end
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			block(stage, Vector3.new(1.2, 5, 1.2), Color3.fromHex("#5F3B20")).CFrame =
				CFrame.new(stageAt + right * s * 5.2 + toward * (k * 12 - 2.5))
		end
	end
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
		local cloneRoot = clone:FindFirstChild("HumanoidRootPart")
		if cloneRoot and cloneRoot:IsA("BasePart") then
			cloneRoot.Anchored = true
			clone.Parent = stage
			clone:PivotTo(CFrame.lookAlong(stageAt + up * 3.4, -toward))
			if params.RodPose then
				params.RodPose(clone)
			end
			local rod = clone:FindFirstChild("FishingRod")
			local pole = rod and rod:FindFirstChild("Pole")
			local tip = pole and pole:FindFirstChild("RodTip")
			rodTip = if tip and tip:IsA("Attachment") then tip else nil
		end
	end

	-- Estado atualizado a cada quadro
	local drops: { Drop } = {}
	local rings: { { parts: { BasePart }, at: CFrame, age: number, life: number, from: number, to: number } } =
		{}
	local shakePower, shakeLeft, shakeTotal = 0, 0, 1
	local timeScale = 1
	local view = cam.CFrame
	local lens, kick = cam.FieldOfView, 0 -- kick: a lente abre no golpe e volta
	local lineTo: (() -> Vector3)? = nil
	local tugging = false

	local function shake(power: number, seconds: number)
		if params.Reduced then
			power *= 0.3
		end
		shakePower, shakeLeft, shakeTotal = power, seconds, seconds
	end
	local function burst(at: Vector3, count: number, side: number, lift: number, size: number, color: Color3?)
		for _ = 1, count do
			local s = rng:NextNumber(0.5, 1) * size
			local a = rng:NextNumber(0, math.pi * 2)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local tint = color or (if rng:NextNumber() < 0.7 then FOAM else Color3.fromHex("#5CC8F5"))
			local part = block(folder, Vector3.one * s, tint)
			part.CFrame = CFrame.new(at + out * rng:NextNumber(0, 1) * side * 0.3)
			table.insert(drops, {
				part = part,
				velocity = out * side * rng:NextNumber(0.3, 1) + up * lift * rng:NextNumber(0.45, 1),
				spin = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), 0),
				life = rng:NextNumber(1.3, 2.1),
				age = 0,
			})
		end
	end
	-- anel de blocos que cresce; at define o plano (XZ do CFrame)
	local function ring(at: CFrame, from: number, to: number, life: number, color: Color3, thick: number)
		local parts = {}
		for _ = 1, 32 do
			table.insert(parts, block(folder, Vector3.new(thick * 2.2, thick, thick), color, true))
		end
		table.insert(rings, { parts = parts, at = at, age = 0, life = life, from = from, to = to })
	end

	local function step(dt: number)
		local sdt = dt * timeScale
		anim:Step(sdt)
		if tugging and anim.Time > TUG_TO then
			anim.Time -= TUG_TO - TUG_FROM
		end
		dragon:PivotTo(facing + position)
		for i = #drops, 1, -1 do
			local d = drops[i]
			d.age += sdt
			d.velocity -= up * 62 * sdt
			local spot = d.part.Position + d.velocity * sdt
			if d.age > d.life or (spot.Y < Zones.WaterLevel - 1 and d.velocity.Y < 0) then
				d.part:Destroy()
				table.remove(drops, i)
			else
				d.part.CFrame = CFrame.new(spot) * CFrame.Angles(d.spin.X * d.age, d.spin.Y * d.age, 0)
				-- gota colada na lente tampa a cena
				d.part.Transparency = if (spot - view.Position).Magnitude < 9 then 1 else 0
			end
		end
		for i = #rings, 1, -1 do
			local r = rings[i]
			r.age += sdt
			local u = r.age / r.life
			if u >= 1 then
				for _, p in r.parts do
					p:Destroy()
				end
				table.remove(rings, i)
			else
				local radius = r.from + (r.to - r.from) * (1 - (1 - u) ^ 2)
				for k, p in r.parts do
					local a = k / #r.parts * math.pi * 2
					p.CFrame = r.at * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, radius)
					p.Size = Vector3.new(radius * 2 * math.pi / #r.parts, p.Size.Y, p.Size.Z)
					p.Transparency = u * u
				end
			end
		end
		if lineTo and rodTip then
			local a, b = rodTip.WorldPosition, lineTo()
			local jitter = if tugging then right * math.sin(os.clock() * 90) * 0.12 else Vector3.zero
			line.Transparency = 0
			line.Size = Vector3.new(0.07, 0.07, (b - a).Magnitude)
			line.CFrame = CFrame.lookAt((a + b) / 2 + jitter, b)
		else
			line.Transparency = 1
		end
		local offset = CFrame.new()
		if shakeLeft > 0 then
			shakeLeft -= dt
			local p = shakePower * math.max(0, shakeLeft / shakeTotal)
			offset = CFrame.new(rng:NextNumber(-p, p), rng:NextNumber(-p, p), 0)
				* CFrame.Angles(0, 0, rng:NextNumber(-p, p) * 0.025)
		end
		cam.CFrame = view * offset
		kick *= math.exp(-dt * 9)
		cam.FieldOfView = math.clamp(lens + kick, 5, 110)
		lamp.CFrame = view * CFrame.new(6, 8, -10)
	end

	-- Roda seconds segundos chamando fn(0..1, tempo, dt). Devolve false se cancelou.
	local function run(seconds: number, fn: ((alpha: number, t: number, dt: number) -> ())?): boolean
		local t = 0
		while t < seconds do
			local dt = RunService.RenderStepped:Wait()
			if params.IsCancelled() then
				return false
			end
			t += dt
			if fn then
				fn(math.min(t / seconds, 1), t, dt)
			end
			step(dt)
		end
		return true
	end

	-- Quadros de impacto: congela a cena e alterna telas chapadas com planos fechados em preto e branco
	local meshes: { MeshPart } = {}
	for _, item in dragon:GetChildren() do
		if item:IsA("MeshPart") then
			table.insert(meshes, item)
		end
	end
	local ink: { Frame } = {}
	for _ = 1, 40 do
		local drop = Instance.new("Frame")
		drop.AnchorPoint = Vector2.new(0.5, 0.5)
		drop.BorderSizePixel = 0
		drop.Visible = false
		drop.ZIndex = 3
		drop.Parent = gui
		table.insert(ink, drop)
	end
	local PLANE = 5 -- distância da tela chapada até a câmera
	local function impact(frames: { ImpactFrame }, focus: Vector3, shots: { CFrame }): boolean
		local beforeScale, beforeView = timeScale, view
		timeScale = 0
		shakeLeft = 0
		kick = 0
		sound("ImpactoAnime", 0.8)
		if params.Reduced then
			flash(1, 0.4)
			local fine = run(0.35)
			timeScale = beforeScale
			return fine
		end
		local set = Instance.new("Folder")
		set.Parent = folder
		local cover = block(set, Vector3.new(80, 80, 0.05), WHITE, true)
		-- cunhas: ponta para dentro = linhas de velocidade; ponta para fora = estrela do golpe
		local wedges: { { part: WedgePart, star: boolean } } = {}
		for i = 1, 74 do
			local w = Instance.new("WedgePart")
			w.Anchored = true
			w.CanCollide = false
			w.CanQuery = false
			w.CanTouch = false
			w.CastShadow = false
			w.Material = Enum.Material.Neon
			w.Parent = set
			table.insert(wedges, { part = w, star = i > 46 })
		end
		local marks: { Highlight } = {}
		for _, mesh in meshes do
			local h = Instance.new("Highlight")
			h.Adornee = mesh
			h.Parent = set
			table.insert(marks, h)
		end
		local tint, contrast, saturation, bright =
			grade.TintColor, grade.Contrast, grade.Saturation, grade.Brightness
		local fine = true
		for index, frame in frames do
			local isFlat = frame.mode == "flat"
			local base = if frame.shot and shots[frame.shot] then shots[frame.shot] else beforeView
			view = base * CFrame.Angles(0, 0, math.rad(frame.roll or 0))
			local shotLens = if frame.shot then 50 else lens * (frame.zoom or 1)
			grade.TintColor = WHITE
			grade.Saturation = if isFlat then 0 else -1
			grade.Contrast = if isFlat then 0 else 0.75
			grade.Brightness = if isFlat then 0 else 0.06
			cover.Transparency = if isFlat then 0 else 1
			cover.Color = frame.ground or WHITE
			cover.CFrame = view * CFrame.new(0, 0, -PLANE)
			for i, h in marks do
				local name = meshes[i].Name
				h.DepthMode = if isFlat
					then Enum.HighlightDepthMode.AlwaysOnTop
					else Enum.HighlightDepthMode.Occluded
				h.FillTransparency = if isFlat then 0 else 1
				h.FillColor = if name == "Neon_Olhos"
					then frame.eyes or RED
					elseif name == "Neon_Luz" then frame.glow or CYAN
					else frame.body or BLACK
				h.OutlineColor = if isFlat then frame.star or RED else BLACK
				h.OutlineTransparency = if name == "Neon_Olhos" then 1 else 0
			end
			-- centro do golpe projetado na tela chapada
			local rel = view:PointToObjectSpace(focus)
			local depth = math.max(1, -rel.Z)
			local center = Vector3.new(rel.X, rel.Y, 0) * (PLANE / depth)
			center = Vector3.new(math.clamp(center.X, -3, 3), math.clamp(center.Y, -2, 2), 0)
			local spread = math.tan(math.rad(shotLens) / 2) * PLANE -- metade da altura visível
			for i, w in wedges do
				w.part.Transparency = if isFlat then 0 else 1
				if isFlat then
					local count = if w.star then 28 else 46
					local angle = (i / count) * math.pi * 2 + rng:NextNumber(-0.07, 0.07)
					local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
					local length, width, from
					if w.star then
						length = spread * rng:NextNumber(0.45, 1.15)
						width = spread * rng:NextNumber(0.1, 0.2)
						from = 0
						w.part.Color = frame.star or RED
					else
						length = spread * 3
						width = spread * rng:NextNumber(0.05, 0.3)
						from = spread * rng:NextNumber(0.75, 1.25)
						w.part.Color = frame.spikes or BLACK
					end
					-- a ponta da cunha fica em -Z local
					local back = if w.star then -out else out
					local side = Vector3.zAxis
					local depthAt = -PLANE + (if w.star then 0.06 else 0.1) + i * 0.0004
					w.part.Size = Vector3.new(0.02, width, length)
					w.part.CFrame = view
						* CFrame.fromMatrix(
							center + out * (from + length / 2) + Vector3.new(0, 0, depthAt),
							side,
							back:Cross(side),
							back
						)
				end
			end
			-- respingo de tinta em voxel
			local inkColor = if isFlat then frame.spikes or BLACK else BLACK
			local burstAt = Vector2.new(rng:NextNumber(0.25, 0.75), rng:NextNumber(0.25, 0.75))
			for _, drop in ink do
				local a = rng:NextNumber(0, math.pi * 2)
				local d = rng:NextNumber(0.05, 0.6) ^ 1.3
				local size = rng:NextNumber(0.004, 0.03) * (1.2 - d)
				drop.Position = UDim2.fromScale(burstAt.X + math.cos(a) * d, burstAt.Y + math.sin(a) * d)
				drop.Size = UDim2.fromScale(size, size)
				drop.SizeConstraint = Enum.SizeConstraint.RelativeYY
				drop.BackgroundColor3 = inkColor
				drop.Visible = true
			end
			if isFlat then
				lines.Visible = false
			else
				shuffleLines(BLACK)
			end
			local normal = lens
			lens = shotLens
			if index == #frames and index > 3 then
				sound("ImpactoAnime", 0.5) -- sequência longa: um segundo golpe fecha o último quadro
			end
			fine = run(frame.hold)
			lens = normal
			if not fine then
				break
			end
		end
		set:Destroy()
		for _, drop in ink do
			drop.Visible = false
		end
		grade.TintColor, grade.Contrast, grade.Saturation, grade.Brightness =
			tint, contrast, saturation, bright
		lines.Visible = false
		timeScale, view = beforeScale, beforeView
		kick = 26
		return fine
	end

	-- Ponto preso a um osso: at = posição relativa à junta, nos eixos do modelo em repouso
	local headRest = dragon:GetPivot():ToObjectSpace(head.WorldCFrame)
	local function onHead(at: Vector3): Vector3
		return head.TransformedWorldCFrame * (headRest.Rotation:Inverse() * (at * SCALE))
	end
	-- planos fechados: 1 = dentes, 2 = olho
	local function closeShots(side: number): { CFrame }
		local m = mouth()
		local eye = onHead(Vector3.new(0.75 * side, 0.6, -0.65))
		return {
			CFrame.lookAt(m + right * side * 15 + toward * 17 + up * 2, m - toward * 3 + up * 3),
			CFrame.lookAt(eye + right * side * 15 + toward * 5 + up * 2, eye + toward * 2),
		}
	end

	local function look(from: Vector3, at: Vector3)
		view = CFrame.lookAt(from, at)
	end
	local function lightTo(seconds: number, goal: { [string]: any })
		TweenService:Create(Lighting, TweenInfo.new(seconds, Enum.EasingStyle.Sine), goal):Play()
	end

	local function sequence(): boolean
		-- 1) Sombra circulando a isca enquanto o céu escurece
		local shadow = buildShadow(folder)
		lightTo(2.4, {
			Brightness = 1.8,
			ExposureCompensation = 0.25,
			OutdoorAmbient = Color3.fromHex("#9FB0EA"),
			Ambient = Color3.fromHex("#8595CC"),
		})
		TweenService:Create(Lighting, TweenInfo.new(2.4, Enum.EasingStyle.Sine), {
			ClockTime = if savedLight.ClockTime < 12 then 0 else 23.9,
		}):Play()
		TweenService:Create(grade, TweenInfo.new(2.4), {
			TintColor = Color3.fromHex("#DCE4FF"),
			Contrast = 0.1,
		}):Play()
		sound("LeviataSombra", 0.8)
		lens = 60
		local start = math.atan2(toward.Z, toward.X) + 1.2
		local bob = function(t: number)
			fruit.CFrame = CFrame.new(target + up * (1.3 + math.sin(t * 3) * 0.25)) * CFrame.Angles(0, t, 0.2)
		end
		lineTo = function()
			return fruit.Position
		end
		local pulse = 0
		local ok = run(4.6, function(a, t)
			bob(t)
			if t > pulse then
				pulse += 0.9
				ring(CFrame.new(target + up * 1.3), 1, 7, 1.1, FOAM, 0.25)
			end
			shadow.Update(target, start + t * 1.15, 27 - 8 * smooth(a), smooth(t / 1.8), t)
			-- começa alto, vendo o corpo inteiro, e no fim desce para cima da cabeça
			local close = smooth((t - 2.9) / 1.1)
			local from = target + toward * (30 - 8 * a) + right * (8 - 16 * a) + up * (46 - 8 * smooth(a))
			local at = target - toward * 2
			local headSpot = shadow.Head()
			look(from:Lerp(headSpot + toward * 8 + up * 27, close), at:Lerp(headSpot, close))
		end)
		if not ok then
			return false
		end
		shadow.Destroy()

		-- 2) O olho abre no escuro
		params.FadeSound("LeviataSombra", 0.25)
		sound("LeviataOlho", 0.9) -- a pálpebra abre em 1,15 s, junto com a cena
		flash(1, 0.3, BLACK)
		local eyeFolder = Instance.new("Folder")
		eyeFolder.Name = "Eye"
		eyeFolder.Parent = folder
		local eye = buildEye(eyeFolder, Vector3.new(target.X, EYE_HEIGHT, target.Z))
		lineTo = nil
		lens = 42
		local bubbles = {}
		for _ = 1, 14 do
			local b = block(eyeFolder, Vector3.one * rng:NextNumber(0.3, 0.9), Color3.fromHex("#6FB8FF"))
			b.Transparency = 0.45
			table.insert(bubbles, {
				part = b,
				at = Vector3.new(rng:NextNumber(-20, 20), rng:NextNumber(-22, 8), rng:NextNumber(4, 14)),
				speed = rng:NextNumber(4, 10),
			})
		end
		local opened = false
		ok = run(2.5, function(_, t)
			local open = 0.13 * smooth((t - 0.5) / 0.2)
			if t > 1.15 then
				open = 0.13 + 0.87 * outBack(math.clamp((t - 1.15) / 0.18, 0, 1))
			end
			local width = 6.5 - 4.9 * smooth((t - 1.4) / 0.14)
			local gaze = if t > 1.9 then -1.6 * smooth((t - 1.9) / 0.1) else 0
			eye.Set(open, width, gaze)
			if t > 1.15 and not opened then
				opened = true
				flash(0.8, 0.3, GOLD)
				shuffleLines(BLACK)
				shake(0.7, 0.5)
			elseif opened and t > 1.42 then
				lines.Visible = false
			end
			for _, b in bubbles do
				b.part.CFrame = eye.Center * CFrame.new(b.at + up * b.speed * t)
			end
			view = eye.Center * CFrame.new(0, 0, 36 - 4 * smooth(t / 1.1) - (if t > 1.15 then 3 else 0))
		end)
		eyeFolder:Destroy()
		if not ok then
			return false
		end

		-- 3) Explode para fora do mar
		sound("LeviataEmerge", 1) -- 0,7 s de água fervendo e depois a explosão
		flash(1, 0.25, BLACK)
		lens = 64
		local surface = Vector3.new(home.X, Zones.WaterLevel + 0.5, home.Z)
		local eruption = surface + toward * 6
		lineTo = function()
			return fruit.Position
		end
		anim:Play("Emergir", 0)
		anim:Step(0)
		local churn = 0
		local spot = target + toward * 12 + right * 13 + up * 3
		ok = run(0.75, function(a, t)
			timeScale = 1
			anim.Time = 0
			bob(t)
			if t > churn then
				churn += 0.09
				burst(eruption, 5, 14, 8 + 22 * a, 1.1)
			end
			shake(0.15 + 0.5 * a, 0.2)
			look(spot, eruption + up * 3)
		end)
		if not ok then
			return false
		end
		burst(eruption, 120, 34, 62, 2.4)
		ring(CFrame.new(surface + up), 5, 22, 1, FOAM, 0.6)
		local rise = function(t: number)
			bob(t)
			local a = math.clamp(t / 0.62, 0, 1)
			position = hidden:Lerp(home, outBack(a))
			local focus =
				Vector3.new(eruption.X, math.max(4, head.TransformedWorldCFrame.Y * 0.6), eruption.Z)
			look(spot - up * 1.5, focus)
			if t > 0.2 and t < 1 and rng:NextNumber() < 0.5 then
				burst(eruption, 4, 26, 30, 1.8)
			end
		end
		shake(1.3, 1)
		ok = run(0.55, function(_, t)
			rise(t)
		end)
		if not ok then
			return false
		end
		if not impact(IMPACT_RISE, head.TransformedWorldCFrame.Position, {}) then
			return false
		end
		shake(1, 0.8)
		ok = run(1.35, function(_, t)
			rise(t + 0.55)
		end)
		if not ok then
			return false
		end
		position = home

		-- 4) Mordida
		anim:Play("Morder", 0.2)
		sound("LeviataInspira", 0.8)
		lens = 62
		local sideSpot = target + right * 25 + toward * 5 + up * 8
		local sideLook = target - toward * 9 + up * 12
		ok = run(BITE_TIME, function(_, t)
			bob(t)
			local push = smooth((t - 0.7) / 0.3)
			look(
				sideSpot:Lerp(target + right * 17 + toward * 9 + up * 5, push),
				sideLook:Lerp(target + up * 4, push)
			)
		end)
		if not ok then
			return false
		end
		anim.Time = BITE_TIME
		step(0)
		fruit.Parent = nil
		sound("LeviataMordida", 1)
		if not impact(IMPACT_BITE, mouth(), closeShots(1)) then
			return false
		end
		flash(0.7, 0.3)
		shake(1.6, 0.7)
		sound("WaterSplash")
		local fruitColor = fruit.Color
		burst(target + up * 4, 26, 26, 30, 1.2, fruitColor)
		burst(target, 60, 32, 36, 1.9)
		ring(CFrame.new(target + up), 2, 14, 0.7, FOAM, 0.5)
		lineTo = mouth
		ok = run(0.65, function(_, t)
			timeScale = if t < 0.3 then 0.35 else 1
			look(target + right * (17 + 5 * t) + toward * 9 + up * 5, target + up * 4)
		end)
		timeScale = 1
		if not ok then
			return false
		end

		-- 5) Puxão: câmera atrás do jogador
		tugging = true
		params.LoopSound("LeviataLinha", 0.4)
		anim.Time = TUG_FROM
		lens = 34 -- teleobjetiva: o dragão fica enorme atrás do jogador
		local backSpot = stageAt + up * 3.4 + toward * 15 + right * -5 + up * 3.5
		local prompt =
			text(UDim2.fromScale(0.5, 0.16), UDim2.fromScale(0.5, 0.72), GOLD, Color3.fromHex("#1A1230"))
		prompt.Text = Localization.T("Divine_Pull")
		prompt.Visible = true
		local pulls = 0
		local clicked = false
		local input = UserInputService.InputBegan:Connect(function(object)
			if
				object.UserInputType == Enum.UserInputType.MouseButton1
				or object.UserInputType == Enum.UserInputType.Touch
				or object.KeyCode == Enum.KeyCode.ButtonA
				or object.KeyCode == Enum.KeyCode.Space
			then
				clicked = true
			end
		end)
		local waited = 0
		local punch = 0
		local afk = false
		ok = true
		while pulls < PULLS and ok and not afk do
			ok = run(0.05, function()
				local now = os.clock()
				punch = math.max(0, punch - 0.03)
				prompt.Rotation = math.sin(now * 26) * 3
				prompt.Size =
					UDim2.fromScale(0.5 + punch * 0.2, 0.15 + math.sin(now * 14) * 0.012 + punch * 0.06)
				look(backSpot + right * math.sin(now * 2) * 0.5, position + toward * 10 + up * 13)
				if shakeLeft <= 0 then
					shake(0.12, 0.2)
				end
				if rng:NextNumber() < 0.12 then
					burst(surface + toward * 14, 5, 20, 16, 1.5)
				end
			end)
			waited += 0.05
			if not clicked and waited > AFK_TIME then
				afk = true
			elseif clicked then
				clicked = false
				waited = 0
				pulls += 1
				punch = 0.5
				kick = 6
				sound("LeviataPuxao", 1)
				flash(0.35, 0.2)
				shake(0.6, 0.35)
				position += toward * 2.5
				burst(surface + toward * 14, 26, 26, 28, 1.8)
			end
		end
		input:Disconnect()
		prompt:Destroy()
		tugging = false
		params.FadeSound("LeviataLinha", 0.2)
		if not ok then
			return false
		end
		if afk then
			-- Ninguém puxou: ele mergulha e vem em disparada até a doca, levantando uma parede de água
			sound("LeviataInvestida", 1)
			anim:Play("Emergir", 0.3)
			local wakeAt = 0
			local begin = position
			local ahead = toward * CHARGE
			ok = run(1.9, function(a, t)
				anim.Time = 0 -- pescoço esticado, só a cabeça e os chifres cortando a água
				local go = smooth((t - 0.45) / 1.45) ^ 1.4
				position = begin + ahead * go - up * (15 * smooth(t / 0.5))
				lens = 34 + 24 * go
				shake(0.15 + 0.7 * a, 0.2)
				if t > wakeAt then
					wakeAt += 0.05
					local nose = Vector3.new(position.X, Zones.WaterLevel, position.Z) + toward * 8
					burst(nose + right * rng:NextNumber(-7, 7), 6, 16, 16 + 16 * a, 1.8)
				end
				look(backSpot, Vector3.new(position.X, 6, position.Z) + toward * 8)
			end)
			if not ok then
				return false
			end
			-- daqui em diante a cena acontece mais perto do jogador
			target += ahead
			home += ahead
			surface += ahead
			eruption += ahead
		end

		-- 6) Salto para fora do mar, contra a lua
		lineTo = nil
		flash(1, 0.3)
		sound("LeviataSalto", 1)
		lens = 66
		local from = position
		local land = home + toward * 8
		local leapSpot = if afk
			then target + toward * (STAGE_DISTANCE - CHARGE + 13) - right * 7 + up * 5.5
			else target + toward * 34 - right * 14 + up * 3
		local moon = Instance.new("Part")
		moon.Shape = Enum.PartType.Cylinder
		moon.Size = Vector3.new(1, 120, 120)
		moon.Material = Enum.Material.Neon
		moon.Color = Color3.fromHex("#A9CDF5")
		moon.Anchored = true
		moon.CanCollide = false
		moon.CanQuery = false
		moon.CastShadow = false
		local apex = home + toward * 4 + up * 52
		local away = (apex - leapSpot).Unit
		moon.CFrame = CFrame.lookAlong(leapSpot + away * 190, away) * CFrame.Angles(0, math.pi / 2, 0)
		moon.Parent = folder
		anim:Play("Emergir", 0.08)
		anim.Time = 0.5
		burst(eruption, 110, 34, 58, 2.4)
		ring(CFrame.new(surface + up), 6, 30, 1, FOAM, 0.7)
		shake(1.2, 0.8)
		local progress = 0
		-- salto em arco; devolve quando progress chega em limit
		local function leap(limit: number, rate: number): boolean
			timeScale = rate
			local fine = run((limit - progress) * 1.15 / rate, function(_, _, dt)
				progress = math.min(limit, progress + dt * rate / 1.15)
				position = from:Lerp(land, progress) + up * 34 * math.sin(progress * math.pi)
				look(leapSpot, position + toward * 4 + up * 17)
			end)
			timeScale = 1
			return fine
		end
		if
			not leap(0.46, 1)
			or not impact(IMPACT_RISE, head.TransformedWorldCFrame.Position, {})
			or not leap(0.56, 0.16)
			or not leap(1, 1.1)
		then
			return false
		end
		moon:Destroy()
		sound("WaterSplash", 1)
		position = land
		local wake = Vector3.new(land.X, Zones.WaterLevel + 0.5, land.Z) + toward * 6
		burst(wake, 120, 44, 46, 2.4)
		ring(CFrame.new(wake + up * 0.5), 6, 30, 1, FOAM, 0.7)
		shake(1.4, 0.7)

		-- 7) Rugido de frente para a câmera
		stage:Destroy()
		anim:Play("Grito", 0.25)
		sound("LeviataInspira", 0.8)
		lens = 60
		local roarAt = LeviataDivino.Clips.Grito.Markers.Rugido
		local headHome = land + toward * 8 + up * 23
		local front = land + toward * 46 - right * 13 + up * 11
		ok = run(roarAt + 0.08, function(a)
			look(front - toward * 5 * smooth(a), headHome - up * 3)
		end)
		if not ok then
			return false
		end
		sound("LeviataRugido", 1)
		if not impact(IMPACT_ROAR, mouth(), closeShots(-1)) then
			return false
		end
		flash(0.8, 0.35)
		shake(1.5, 1.7)
		local shout =
			text(UDim2.fromScale(0.8, 0.26), UDim2.fromScale(0.5, 0.76), WHITE, Color3.fromHex("#0A2A8C"))
		shout.Text = Localization.T("Divine_Roar")
		shout.Visible = true
		local nextWave, nextLines = 0, 0
		ok = run(1.55, function(_, t)
			look(front - toward * 5 + toward * 2 * t, headHome)
			if t > nextWave then
				nextWave += 0.2
				local at = mouth()
				local out = (cam.CFrame.Position - at).Unit
				-- o anel fica em pé, virado para a câmera
				ring(CFrame.lookAlong(at, out) * CFrame.Angles(math.pi / 2, 0, 0), 2, 34, 0.7, CYAN, 0.55)
				burst(wake, 14, 40, 26, 1.8)
			end
			if t > nextLines then
				nextLines += 0.06
				if not params.Reduced then
					shuffleLines(WHITE)
				end
				shout.Rotation = -6 + rng:NextNumber(-2.5, 2.5)
				shout.Position =
					UDim2.fromScale(0.5 + rng:NextNumber(-0.008, 0.008), 0.76 + rng:NextNumber(-0.01, 0.01))
			end
		end)
		lines.Visible = false
		shout:Destroy()
		if not ok then
			return false
		end

		-- 8) Nome
		local rank =
			text(UDim2.fromScale(0.5, 0.06), UDim2.fromScale(0.5, 0.655), CYAN, Color3.fromHex("#06133A"))
		rank.Text = string.upper(Localization.T("Rarity_Divine"))
		local name =
			text(UDim2.fromScale(0.8, 0.13), UDim2.fromScale(0.5, 0.745), GOLD, Color3.fromHex("#06133A"))
		name.Text = Localization.T("Divine_Leviathan")
		if params.Details then
			local details = text(
				UDim2.fromScale(0.5, 0.045),
				UDim2.fromScale(0.5, 0.84),
				WHITE,
				Color3.fromHex("#06133A")
			)
			details.Text = params.Details
			details.Visible = true
		end
		rank.Visible, name.Visible = true, true
		flash(0.5, 0.4, CYAN)
		sound("LeviataTitulo", 0.8)
		local size = name.Size
		return run(3, function(_, t)
			if
				t > 0.7
				and anim.Current == "Grito"
				and anim.Time >= LeviataDivino.Clips.Grito.Length - 0.05
			then
				anim:Play("Parado", 0.5)
			end
			local pop = 1 + 0.7 * (1 - smooth(t / 0.22))
			name.Size = UDim2.fromScale(size.X.Scale * pop, size.Y.Scale * pop)
			look(front + right * 5 * smooth(t / 3) - toward * 1, headHome - up * 3)
		end)
	end

	local ok, result = pcall(sequence)
	if not ok then
		warn("[LeviathanCatch]", result)
	end
	if not (ok and result) then
		params.FadeSound("LeviataLinha", 0.2)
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
	cam.FieldOfView = savedFov
	return ok and result == true
end

return LeviathanCatch
