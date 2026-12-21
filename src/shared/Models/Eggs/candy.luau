--!strict
-- Modelo LEGO/voxel do Ovo Confeitado de Chiclete (Ilha 10 — Candy).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 57 peças.

local CandyEgg = {}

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

function CandyEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_candy"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#FF5292")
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
		local col = if i >= 8 then "#FFFFFF" elseif i % 2 == 1 then "#FF5292" else "#FF80B3"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Glacê branco escorrendo em gotas na camada 7
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2
		local drip = if k % 2 == 0 then 1.55 else 0.95
		studOnShell(
			model,
			shell,
			"IcingDrip_" .. k,
			7,
			a,
			Vector3.new(1.35, drip, 0.48),
			"#FFFFFF",
			false,
			0.16
		)
	end

	-- 12 confeitos/granulados 3D coloridos
	local spCols = { "#40E0FF", "#FFEE58", "#69F0AE", "#FF4081", "#CE93D8" }
	for k = 0, 11 do
		local ly = 3 + (k % 6)
		studOnShell(
			model,
			shell,
			"Sprinkle_" .. k,
			ly,
			k * 0.92,
			Vector3.new(0.85, 0.36, 0.38),
			spCols[(k % 5) + 1],
			k % 3 == 0,
			0.18
		)
	end

	-- Chantilly + cereja neon + pirulito espiral inclinado no topo
	addBlock(model, shell, "CreamA", CFrame.new(0, 5.55, 0), Vector3.new(2.4, 0.75, 2.4), "#FFFFFF")
	addBlock(model, shell, "CreamB", CFrame.new(0, 6.15, 0), Vector3.new(1.5, 0.65, 1.5), "#FFE8F2")
	addBlock(model, shell, "Cherry", CFrame.new(0, 6.85, 0), Vector3.new(0.95, 0.95, 0.95), "#FF1744", true)
	addBlock(
		model,
		shell,
		"LolliStick",
		CFrame.new(1.5, 6.1, -0.3) * CFrame.fromEulerAnglesYXZ(0, 0, -0.35),
		Vector3.new(0.30, 2.2, 0.30),
		"#FFFFFF"
	)
	addBlock(
		model,
		shell,
		"LolliPink",
		CFrame.new(2.0, 7.35, -0.3) * CFrame.fromEulerAnglesYXZ(0, 0, -0.35),
		Vector3.new(1.85, 1.85, 0.45),
		"#FF4081",
		true
	)
	addBlock(
		model,
		shell,
		"LolliSky",
		CFrame.new(2.0, 7.35, -0.35) * CFrame.fromEulerAnglesYXZ(0, 0, -0.35),
		Vector3.new(1.05, 1.05, 0.52),
		"#80E2FF",
		true
	)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return CandyEgg
