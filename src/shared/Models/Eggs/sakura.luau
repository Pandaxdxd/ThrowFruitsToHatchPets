--!strict
-- Modelo LEGO/voxel do Ovo da Cerejeira (Ilha 1 — Sakura).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs (base em y = -5.2, topo em y = +5.2).
-- PrimaryPart = "Shell". Total: 64 peças.

local SakuraEgg = {}

local BASE_SIZE = 8
local HEIGHT = 10.4
local LAYERS = 10
local LAYER_H = HEIGHT / LAYERS
local RADII = { 1.85, 2.95, 3.65, 3.98, 3.92, 3.68, 3.28, 2.75, 2.08, 1.25 }

local function addBlock(
	model: Model,
	shell: BasePart,
	name: string,
	cf: CFrame,
	size: Vector3,
	hex: string,
	neon: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = Color3.fromHex(hex)
	if neon then
		part.Material = Enum.Material.Neon
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	else
		part.Material = Enum.Material.Plastic
		part.TopSurface = Enum.SurfaceType.Studs
		part.BottomSurface = Enum.SurfaceType.Inlet
	end
	part.FrontSurface = Enum.SurfaceType.Smooth
	part.BackSurface = Enum.SurfaceType.Smooth
	part.LeftSurface = Enum.SurfaceType.Smooth
	part.RightSurface = Enum.SurfaceType.Smooth
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = shell
	weld.Part1 = part
	weld.Parent = part
	return part
end

local function layerY(idx: number): number
	return -HEIGHT / 2 + (idx - 0.5) * LAYER_H
end

local function studOnShell(
	model: Model,
	shell: BasePart,
	name: string,
	idx: number,
	angle: number,
	size: Vector3,
	hex: string,
	neon: boolean?,
	rExtra: number?
)
	local r = RADII[idx] + (rExtra or 0.14)
	local cf = CFrame.new(math.sin(angle) * r, layerY(idx), -math.cos(angle) * r)
		* CFrame.Angles(0, -angle, 0)
	addBlock(model, shell, name, cf, size, hex, neon)
end

function SakuraEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_sakura"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#FFB7D8")
	shell.Transparency = 1
	shell.Anchored = false
	shell.CanCollide = false
	shell.CanQuery = false
	shell.CanTouch = false
	shell.Massless = true
	shell.CastShadow = false
	shell.CFrame = CFrame.new()
	shell.Parent = model

	-- Casca em 10 camadas octogonais escalonadas
	for i = 1, LAYERS do
		local y = layerY(i)
		local w = RADII[i] * 2
		local narrow = math.max(0.9, w * 0.58)
		local mid = math.max(0.9, w * 0.82)
		local col = if i <= 2 then "#FFF2F7" elseif i >= 9 then "#FF9CC9" else "#FFB7D8"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Faixa sagrada carmesim envolvendo a camada 5 + medalhão dourado/ciano na frente
	local bandR = RADII[5] + 0.36
	local bandY = layerY(5)
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		local cf = CFrame.new(math.sin(a) * bandR, bandY, math.cos(a) * bandR) * CFrame.Angles(0, a, 0)
		addBlock(model, shell, "Sash_" .. i, cf, Vector3.new(bandR * 0.86, LAYER_H * 0.78, 0.48), "#D92648")
	end
	studOnShell(model, shell, "MedallionGold", 5, 0, Vector3.new(1.5, 1.5, 0.65), "#F7C23E", true, 0.25)
	studOnShell(model, shell, "MedallionGem", 5, 0, Vector3.new(0.65, 0.65, 0.85), "#38F5FF", true, 0.32)
	studOnShell(model, shell, "RibbonL", 4, 0.16, Vector3.new(0.55, 1.3, 0.35), "#D92648", false, 0.22)
	studOnShell(model, shell, "RibbonR", 4, -0.16, Vector3.new(0.55, 1.3, 0.35), "#D92648", false, 0.22)

	-- Pétalas 3D aplicadas na casca
	local petals = { { 7, 0.7 }, { 8, -0.9 }, { 3, 1.6 }, { 7, 2.5 }, { 3, -2.1 }, { 8, 3.1 } }
	for i, pt in petals do
		studOnShell(
			model,
			shell,
			"PetalW_" .. i,
			pt[1],
			pt[2],
			Vector3.new(1.15, 0.95, 0.36),
			"#FFFFFF",
			false,
			0.12
		)
		studOnShell(
			model,
			shell,
			"PetalP_" .. i,
			pt[1],
			pt[2],
			Vector3.new(0.55, 0.55, 0.44),
			"#FF6FB5",
			false,
			0.15
		)
	end

	-- Galho + folhinhas + flor de cerejeira 3D de 5 pétalas no topo
	addBlock(
		model,
		shell,
		"Branch",
		CFrame.new(0.5, 5.5, 0.2) * CFrame.fromEulerAnglesYXZ(0, 0, -0.35),
		Vector3.new(0.55, 1.2, 0.55),
		"#6B4226"
	)
	addBlock(
		model,
		shell,
		"LeafL",
		CFrame.new(-0.9, 5.45, 0.3) * CFrame.fromEulerAnglesYXZ(0, 0.4, 0.2),
		Vector3.new(1.2, 0.38, 0.8),
		"#52BD54"
	)
	addBlock(
		model,
		shell,
		"LeafR",
		CFrame.new(1.3, 5.45, -0.2) * CFrame.fromEulerAnglesYXZ(0, -0.3, -0.2),
		Vector3.new(1.1, 0.38, 0.75),
		"#6FE06B"
	)
	for p = 0, 4 do
		local a = (p / 5) * math.pi * 2
		local cf = CFrame.new(math.cos(a) * 1.15, 6.2, math.sin(a) * 1.15)
			* CFrame.fromEulerAnglesYXZ(0.15, -a, 0)
		addBlock(model, shell, "TopPetal_" .. p, cf, Vector3.new(1.25, 0.55, 1.05), "#FF8CC4")
	end
	addBlock(
		model,
		shell,
		"TopCenter",
		CFrame.new(0, 6.35, 0),
		Vector3.new(0.95, 0.65, 0.95),
		"#FFD54F",
		true
	)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return SakuraEgg
