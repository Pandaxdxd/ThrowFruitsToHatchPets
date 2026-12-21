--!strict
-- Modelo LEGO/voxel do Ovo do Recife de Coral (Ilha 5 — Coral).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 51 peças.

local CoralEgg = {}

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

function CoralEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_coral"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#FF6F61")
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
		local col = if i <= 3 then "#FFE3C8" elseif i >= 8 then "#FF8A7A" else "#FF6F61"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Estrela-do-mar 3D na frente
	studOnShell(model, shell, "StarCore", 5, 0, Vector3.new(1.0, 1.0, 0.55), "#FFD54F", false, 0.22)
	local sy = layerY(5)
	for k = 0, 4 do
		local a = (k / 5) * math.pi * 2 + math.pi * 0.5
		local cf = CFrame.new(math.cos(a) * 0.95, sy + math.sin(a) * 0.95, -4.15)
			* CFrame.fromEulerAnglesYXZ(0, 0, a)
		addBlock(model, shell, "StarArm_" .. k, cf, Vector3.new(0.55, 0.55, 0.45), "#FFB74D")
	end

	-- Pérolas turquesa brilhantes
	local pearls = { { 4, 1.1 }, { 4, -1.1 }, { 7, 0.75 }, { 7, -0.75 }, { 6, 2.3 }, { 6, -2.3 }, { 3, 3.1 } }
	for i, pr in pearls do
		studOnShell(
			model,
			shell,
			"Pearl_" .. i,
			pr[1],
			pr[2],
			Vector3.new(0.78, 0.78, 0.52),
			"#4DF5FF",
			true,
			0.16
		)
	end

	-- Coroa ramificada de corais coloridos no topo
	addBlock(model, shell, "CoralBase", CFrame.new(0, 5.5, 0), Vector3.new(2.4, 0.65, 2.4), "#FFE3C8")
	addBlock(model, shell, "CoralMain", CFrame.new(0, 6.5, 0), Vector3.new(0.8, 1.8, 0.8), "#FF5252")
	addBlock(
		model,
		shell,
		"CoralBranchL",
		CFrame.new(-0.9, 7.1, 0) * CFrame.fromEulerAnglesYXZ(0, 0, 0.45),
		Vector3.new(1.1, 0.55, 0.6),
		"#FF5252"
	)
	addBlock(
		model,
		shell,
		"CoralBranchR",
		CFrame.new(0.95, 6.9, 0.2) * CFrame.fromEulerAnglesYXZ(0, 0, -0.45),
		Vector3.new(1.1, 0.55, 0.6),
		"#FF7043"
	)
	addBlock(
		model,
		shell,
		"CoralPink",
		CFrame.new(-1.3, 6.2, -0.6) * CFrame.fromEulerAnglesYXZ(0.2, 0, 0.3),
		Vector3.new(0.65, 1.6, 0.65),
		"#FF80AB"
	)
	addBlock(
		model,
		shell,
		"CoralAqua",
		CFrame.new(1.3, 6.2, -0.5) * CFrame.fromEulerAnglesYXZ(0.2, 0, -0.3),
		Vector3.new(0.65, 1.5, 0.65),
		"#4DF5FF",
		true
	)
	addBlock(
		model,
		shell,
		"CoralGold",
		CFrame.new(0, 6.2, 1.2) * CFrame.fromEulerAnglesYXZ(-0.25, 0, 0),
		Vector3.new(0.65, 1.6, 0.65),
		"#FFD54F"
	)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return CoralEgg
