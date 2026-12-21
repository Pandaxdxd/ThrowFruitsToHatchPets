--!strict
-- Modelo LEGO/voxel do Ovo da Nebulosa Galáctica (Ilha 14 — Cosmic).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 73 peças.

local CosmicEgg = {}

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

function CosmicEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_cosmic"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#140836")
	shell.Transparency = 1
	shell.Anchored = false
	shell.CanCollide = false
	shell.CanQuery = false
	shell.CanTouch = false
	shell.Massless = true
	shell.CastShadow = false
	shell.CFrame = CFrame.new()
	shell.Parent = model

	for i = 1, LAYERS do
		local y = layerY(i)
		local w = RADII[i] * 2
		local narrow = math.max(0.9, w * 0.58)
		local mid = math.max(0.9, w * 0.82)
		local isBelt = i == 5
		local col = if isBelt then "#5E2CE8" elseif i == 8 then "#3B188F" else "#140836"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col, isBelt)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col, isBelt)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col, isBelt)
		end
	end

	-- 12 constelações de estrelas neon na casca
	local stCols = { "#FFD54F", "#FFFFFF", "#38F5FF", "#FF4FD8" }
	for k = 0, 11 do
		studOnShell(
			model,
			shell,
			"Star_" .. k,
			3 + (k % 7),
			k * 1.15,
			Vector3.new(0.58, 0.58, 0.36),
			stCols[(k % 4) + 1],
			true,
			0.16
		)
	end

	-- Anel planetário duplo de Saturno inclinado (ouro + ciano)
	local ringCF = CFrame.new(0, 0.1, 0) * CFrame.Angles(0.42, 0, -0.32)
	local outSeg = (math.pi * 2 * 5.4 / 14) * 0.96
	for i = 0, 13 do
		local a = (i / 14) * math.pi * 2
		local cf = ringCF * CFrame.new(math.cos(a) * 5.4, 0, math.sin(a) * 5.4) * CFrame.Angles(0, -a, 0)
		addBlock(model, shell, "SaturnOut_" .. i, cf, Vector3.new(0.36, 0.36, outSeg), "#FFD54F", true)
	end
	local inSeg = (math.pi * 2 * 4.7 / 12) * 0.96
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		local cf = ringCF * CFrame.new(math.cos(a) * 4.7, 0, math.sin(a) * 4.7) * CFrame.Angles(0, -a, 0)
		addBlock(model, shell, "SaturnIn_" .. i, cf, Vector3.new(0.18, 0.18, inSeg), "#38F5FF", true)
	end

	-- Estrela-Cometa dourada 3D no topo
	addBlock(
		model,
		shell,
		"StarCore",
		CFrame.new(0, 6.45, 0) * CFrame.fromEulerAnglesYXZ(0.5, 0.7, 0.5),
		Vector3.new(1.45, 1.45, 1.45),
		"#FFD54F",
		true
	)
	addBlock(model, shell, "StarAxisX", CFrame.new(0, 6.45, 0), Vector3.new(2.6, 0.42, 0.42), "#FFF8D0", true)
	addBlock(model, shell, "StarAxisY", CFrame.new(0, 6.45, 0), Vector3.new(0.42, 2.6, 0.42), "#FFF8D0", true)
	addBlock(model, shell, "StarAxisZ", CFrame.new(0, 6.45, 0), Vector3.new(0.42, 0.42, 2.6), "#FFF8D0", true)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return CosmicEgg
