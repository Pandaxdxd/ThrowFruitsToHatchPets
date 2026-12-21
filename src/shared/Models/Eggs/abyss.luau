--!strict
-- Modelo LEGO/voxel do Ovo do Kraken Abissal (Ilha 12 — Abyss).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 52 peças.

local AbyssEgg = {}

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

function AbyssEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_abyss"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#141B54")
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
		local col = if i <= 3 then "#0A0D2E" elseif i >= 8 then "#24308A" else "#141B54"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- 4 tentáculos roxos subindo e abraçando o ovo com ventosas ciano neon
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + math.pi * 0.25
		local sx, sz = math.sin(a), math.cos(a)
		addBlock(
			model,
			shell,
			"Tentacle_" .. k,
			CFrame.new(sx * 3.9, -1.6, sz * 3.9) * CFrame.fromEulerAnglesYXZ(sz * 0.18, a, -sx * 0.18),
			Vector3.new(1.05, 5.2, 1.05),
			"#3E1F99"
		)
		addBlock(
			model,
			shell,
			"SuckerHi_" .. k,
			CFrame.new(sx * 4.25, -0.4, sz * 4.25),
			Vector3.new(0.48, 0.48, 0.48),
			"#00F0FF",
			true
		)
		addBlock(
			model,
			shell,
			"SuckerLo_" .. k,
			CFrame.new(sx * 4.15, -2.1, sz * 4.15),
			Vector3.new(0.48, 0.48, 0.48),
			"#00F0FF",
			true
		)
		addBlock(
			model,
			shell,
			"TentTip_" .. k,
			CFrame.new(sx * 3.55, 1.4, sz * 3.55) * CFrame.fromEulerAnglesYXZ(sz * 0.4, a, -sx * 0.4),
			Vector3.new(0.82, 1.4, 0.82),
			"#5629C9"
		)
	end

	-- Olho abissal vertical brilhante na frente (-Z)
	local ey = layerY(5)
	addBlock(
		model,
		shell,
		"EyeIris",
		CFrame.new(0, ey, -(RADII[5] + 0.24)),
		Vector3.new(2.2, 1.35, 0.55),
		"#00F0FF",
		true
	)
	addBlock(
		model,
		shell,
		"EyeSlit",
		CFrame.new(0, ey, -(RADII[5] + 0.32)),
		Vector3.new(0.48, 1.25, 0.68),
		"#0A081A"
	)

	-- Antena curva de peixe-lanterna no topo
	addBlock(
		model,
		shell,
		"EscaStem",
		CFrame.new(0, 6.2, -0.3) * CFrame.fromEulerAnglesYXZ(0.3, 0, 0),
		Vector3.new(0.42, 2.1, 0.42),
		"#24308A"
	)
	addBlock(
		model,
		shell,
		"EscaArm",
		CFrame.new(0, 7.1, -1.5) * CFrame.fromEulerAnglesYXZ(0.2, 0, 0),
		Vector3.new(0.38, 0.38, 2.2),
		"#24308A"
	)
	addBlock(
		model,
		shell,
		"EscaLantern",
		CFrame.new(0, 6.45, -2.6),
		Vector3.new(1.05, 1.05, 1.05),
		"#FFEE40",
		true
	)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return AbyssEgg
