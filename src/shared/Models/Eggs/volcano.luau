--!strict
-- Modelo LEGO/voxel do Ovo de Magma & Obsidiana (Ilha 3 — Volcano).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 65 peças.

local VolcanoEgg = {}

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

function VolcanoEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_volcano"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#332226")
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
		local col = if i <= 3 then "#21181C" elseif i >= 9 then "#4A2524" else "#332226"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Veios de lava neon em zigue-zague nos 4 lados
	for side = 0, 3 do
		local baseA = side * (math.pi * 0.5)
		studOnShell(
			model,
			shell,
			"Lava1_" .. side,
			3,
			baseA - 0.18,
			Vector3.new(0.55, 1.35, 0.42),
			"#FF4D00",
			true,
			0.12
		)
		studOnShell(
			model,
			shell,
			"Lava2_" .. side,
			4,
			baseA + 0.05,
			Vector3.new(0.55, 1.45, 0.45),
			"#FF7A00",
			true,
			0.14
		)
		studOnShell(
			model,
			shell,
			"Lava3_" .. side,
			5,
			baseA - 0.08,
			Vector3.new(0.60, 1.45, 0.48),
			"#FFB300",
			true,
			0.14
		)
		studOnShell(
			model,
			shell,
			"Lava4_" .. side,
			6,
			baseA + 0.14,
			Vector3.new(0.52, 1.35, 0.44),
			"#FF6D00",
			true,
			0.12
		)
		studOnShell(
			model,
			shell,
			"Lava5_" .. side,
			7,
			baseA - 0.04,
			Vector3.new(0.48, 1.20, 0.40),
			"#FFD638",
			true,
			0.12
		)
	end

	-- Cristas de obsidiana nas laterais
	for _, ly in { 4, 6, 8 } do
		studOnShell(
			model,
			shell,
			"ScaleR_" .. ly,
			ly,
			math.pi * 0.25,
			Vector3.new(0.95, 0.85, 0.75),
			"#1A1216",
			false,
			0.22
		)
		studOnShell(
			model,
			shell,
			"ScaleL_" .. ly,
			ly,
			-math.pi * 0.25,
			Vector3.new(0.95, 0.85, 0.75),
			"#1A1216",
			false,
			0.22
		)
	end

	-- Cratera vulcânica + labaredas 3D em degradê no topo
	addBlock(model, shell, "CraterRim", CFrame.new(0, 5.35, 0), Vector3.new(2.9, 0.75, 2.9), "#24171B")
	addBlock(model, shell, "CraterPool", CFrame.new(0, 5.65, 0), Vector3.new(2.1, 0.55, 2.1), "#FF5722", true)
	addBlock(model, shell, "FlameMid", CFrame.new(0, 6.45, 0), Vector3.new(1.15, 1.9, 1.15), "#FF9100", true)
	addBlock(model, shell, "FlameTip", CFrame.new(0, 7.55, 0), Vector3.new(0.65, 1.1, 0.65), "#FFF066", true)
	for f = 0, 3 do
		local a = (f / 4) * math.pi * 2 + 0.4
		local col = if f % 2 == 0 then "#FF3D00" else "#FFB300"
		addBlock(
			model,
			shell,
			"FlameSide_" .. f,
			CFrame.new(math.cos(a) * 1.05, 6.25, math.sin(a) * 1.05) * CFrame.fromEulerAnglesYXZ(0.2, a, 0.2),
			Vector3.new(0.68, 1.35, 0.68),
			col,
			true
		)
	end

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return VolcanoEgg
