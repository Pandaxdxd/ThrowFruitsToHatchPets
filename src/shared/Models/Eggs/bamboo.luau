--!strict
-- Modelo LEGO/voxel do Ovo de Bambu & Jade (Ilha 2 — Bamboo).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 71 peças.

local BambooEgg = {}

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

function BambooEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_bamboo"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#42A850")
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
		local col = if (i - 1) % 3 == 0 then "#2B7A3B" elseif i <= 3 then "#1E5E2D" else "#42A850"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- 8 colmos verticais de bambu com nós claros abraçando a casca
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2
		local r = 3.85
		local sx, sz = math.sin(a), math.cos(a)
		local col = if k % 2 == 0 then "#68C452" else "#4BA844"
		addBlock(
			model,
			shell,
			"Stalk_" .. k,
			CFrame.new(sx * r, -0.3, sz * r) * CFrame.Angles(0, a, 0),
			Vector3.new(0.72, 6.4, 0.72),
			col
		)
		addBlock(
			model,
			shell,
			"NodeHi_" .. k,
			CFrame.new(sx * (r + 0.12), 1.4, sz * (r + 0.12)) * CFrame.Angles(0, a, 0),
			Vector3.new(0.88, 0.32, 0.88),
			"#D6EDB2"
		)
		addBlock(
			model,
			shell,
			"NodeLo_" .. k,
			CFrame.new(sx * (r + 0.12), -1.8, sz * (r + 0.12)) * CFrame.Angles(0, a, 0),
			Vector3.new(0.88, 0.32, 0.88),
			"#D6EDB2"
		)
	end

	-- Cinta dourada + selo de jade brilhante na frente
	local bandR = RADII[5] + 0.36
	local bandY = layerY(5)
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		addBlock(
			model,
			shell,
			"Belt_" .. i,
			CFrame.new(math.sin(a) * bandR, bandY, math.cos(a) * bandR) * CFrame.Angles(0, a, 0),
			Vector3.new(bandR * 0.86, LAYER_H * 0.68, 0.45),
			"#E8B84B"
		)
	end
	addBlock(
		model,
		shell,
		"SealFrame",
		CFrame.new(0, bandY, -(RADII[5] + 0.32)),
		Vector3.new(1.6, 1.6, 0.6),
		"#E8B84B"
	)
	addBlock(
		model,
		shell,
		"SealJade",
		CFrame.new(0, bandY, -(RADII[5] + 0.42)),
		Vector3.new(0.95, 0.95, 0.75),
		"#4DFF9E",
		true
	)

	-- 2 brotos de bambu com folhas frescas no topo
	addBlock(model, shell, "SproutA", CFrame.new(-0.45, 6.4, 0), Vector3.new(0.75, 2.8, 0.75), "#68C452")
	addBlock(model, shell, "SproutNode", CFrame.new(-0.45, 6.2, 0), Vector3.new(0.9, 0.25, 0.9), "#D6EDB2")
	addBlock(
		model,
		shell,
		"SproutB",
		CFrame.new(0.75, 5.9, 0.25) * CFrame.fromEulerAnglesYXZ(0, 0, -0.18),
		Vector3.new(0.62, 1.8, 0.62),
		"#4BA844"
	)
	addBlock(
		model,
		shell,
		"LeafA",
		CFrame.new(-1.55, 7.1, 0) * CFrame.fromEulerAnglesYXZ(0, 0.2, 0.35),
		Vector3.new(1.5, 0.32, 0.65),
		"#85EB68"
	)
	addBlock(
		model,
		shell,
		"LeafGlow",
		CFrame.new(0.55, 7.35, -0.2) * CFrame.fromEulerAnglesYXZ(0, -0.3, -0.35),
		Vector3.new(1.4, 0.32, 0.65),
		"#59FFB2",
		true
	)
	addBlock(
		model,
		shell,
		"LeafB",
		CFrame.new(1.65, 6.5, 0.3) * CFrame.fromEulerAnglesYXZ(0, 0, -0.3),
		Vector3.new(1.2, 0.3, 0.55),
		"#85EB68"
	)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return BambooEgg
