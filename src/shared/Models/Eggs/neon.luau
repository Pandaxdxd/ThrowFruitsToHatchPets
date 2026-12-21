--!strict
-- Modelo LEGO/voxel do Ovo Cyber-Holográfico (Ilha 4 — Neon).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 59 peças.

local NeonEgg = {}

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

function NeonEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_neon"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#1E1D3B")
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
		local isCyan = i == 5
		local isMag = i == 8
		local col = if isCyan
			then "#18FFFF"
			elseif isMag then "#FF4FD8"
			elseif i <= 2 then "#121226"
			else "#1E1D3B"
		local neon = isCyan or isMag
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col, neon)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col, neon)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col, neon)
		end
	end

	-- Placas laterais cinza-titânio
	for _, ang in { math.pi * 0.5, -math.pi * 0.5 } do
		local side = if ang > 0 then "R" else "L"
		studOnShell(
			model,
			shell,
			"ArmorLo_" .. side,
			4,
			ang,
			Vector3.new(2.6, 2.4, 0.55),
			"#4A5B6E",
			false,
			0.20
		)
		studOnShell(
			model,
			shell,
			"ArmorHi_" .. side,
			6,
			ang,
			Vector3.new(2.2, 2.0, 0.55),
			"#607D8B",
			false,
			0.20
		)
	end

	-- Visor cyber frontal brilhante
	studOnShell(model, shell, "VisorFrame", 6, 0, Vector3.new(3.2, 1.25, 0.6), "#141928", false, 0.24)
	studOnShell(model, shell, "VisorGlow", 6, 0, Vector3.new(2.6, 0.65, 0.72), "#18FFFF", true, 0.30)

	-- Barras digitais frente/trás
	local bars: { { any } } = {
		{ 3, 0, "#FF4FD8" },
		{ 4, 0.4, "#18FFFF" },
		{ 4, -0.4, "#18FFFF" },
		{ 7, math.pi, "#18FFFF" },
		{ 3, math.pi, "#FF4FD8" },
	}
	for i, b in bars do
		studOnShell(
			model,
			shell,
			"Circuit_" .. i,
			b[1] :: number,
			b[2] :: number,
			Vector3.new(1.1, 0.35, 0.35),
			b[3] :: string,
			true,
			0.16
		)
	end

	-- Anel orbital cyber inclinado
	local ringCF = CFrame.new(0, 0.2, 0) * CFrame.Angles(0.34, 0, -0.24)
	local segLen = (math.pi * 2 * 5.1 / 12) * 0.96
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		local cf = ringCF * CFrame.new(math.cos(a) * 5.1, 0, math.sin(a) * 5.1) * CFrame.Angles(0, -a, 0)
		addBlock(model, shell, "CyberRing_" .. i, cf, Vector3.new(0.24, 0.24, segLen), "#18FFFF", true)
	end

	-- Antena dupla + cubo holográfico no topo
	addBlock(model, shell, "AntL", CFrame.new(-0.9, 6.2, 0), Vector3.new(0.36, 2.0, 0.36), "#90A4AE")
	addBlock(model, shell, "AntR", CFrame.new(0.9, 6.2, 0), Vector3.new(0.36, 2.0, 0.36), "#90A4AE")
	addBlock(model, shell, "OrbL", CFrame.new(-0.9, 7.35, 0), Vector3.new(0.72, 0.72, 0.72), "#FF4FD8", true)
	addBlock(model, shell, "OrbR", CFrame.new(0.9, 7.35, 0), Vector3.new(0.72, 0.72, 0.72), "#18FFFF", true)
	addBlock(
		model,
		shell,
		"HoloCube",
		CFrame.new(0, 6.55, 0) * CFrame.fromEulerAnglesYXZ(0.5, 0.7, 0.5),
		Vector3.new(0.95, 0.95, 0.95),
		"#7C4DFF",
		true
	)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return NeonEgg
