--!strict
-- Modelo LEGO/voxel do Ovo Cogumelo Encantado (Ilha 9 — Mushroom).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 68 peças.

local MushroomEgg = {}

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

local function ringBand(
	model: Model,
	shell: BasePart,
	prefix: string,
	idx: number,
	hex: string,
	thick: number,
	hScale: number
)
	local r = RADII[idx] + thick * 0.52 + 0.12
	local y = layerY(idx)
	local seg = r * 0.86
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		addBlock(
			model,
			shell,
			prefix .. "_" .. i,
			CFrame.new(math.sin(a) * r, y, math.cos(a) * r) * CFrame.Angles(0, a, 0),
			Vector3.new(seg, LAYER_H * hScale, thick),
			hex
		)
	end
end

function MushroomEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_mushroom"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#E02E2E")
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
		local col = if i >= 7 then "#E02E2E" elseif i == 6 then "#EBD8C3" else "#FFF3E0"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Grande aba de chapéu vermelho com bolinhas brancas
	ringBand(model, shell, "CapRimLo", 7, "#E02E2E", 1.35, 1.15)
	ringBand(model, shell, "CapRimHi", 8, "#E02E2E", 0.95, 1.05)
	local spots = {
		{ 7, 0 },
		{ 7, 1.3 },
		{ 7, 2.6 },
		{ 7, -1.3 },
		{ 7, -2.5 },
		{ 8, 0.65 },
		{ 8, -0.65 },
		{ 8, 2.0 },
		{ 8, -2.0 },
		{ 9, 0.2 },
		{ 9, 3.1 },
	}
	for i, sp in spots do
		local ly = sp[1]
		local extra = if ly == 7 then 1.05 elseif ly == 8 then 0.65 else 0.22
		studOnShell(
			model,
			shell,
			"Spot_" .. i,
			ly,
			sp[2],
			Vector3.new(1.05, 0.95, 0.42),
			"#FFFFFF",
			false,
			extra
		)
	end

	-- Mini-cogumelos bioluminescentes na base creme
	local minis: { { any } } = {
		{ 0.4, "#FFF066" },
		{ -0.6, "#EA80FC" },
		{ 2.4, "#FFF066" },
		{ -2.2, "#EA80FC" },
	}
	for i, mn in minis do
		local ang = mn[1] :: number
		studOnShell(
			model,
			shell,
			"MiniStem_" .. i,
			3,
			ang,
			Vector3.new(0.42, 0.95, 0.42),
			"#FFF3E0",
			false,
			0.28
		)
		studOnShell(
			model,
			shell,
			"MiniCap_" .. i,
			4,
			ang,
			Vector3.new(1.15, 0.55, 0.95),
			mn[2] :: string,
			true,
			0.35
		)
	end

	-- Topo do chapéu + esporo dourado
	addBlock(model, shell, "TopSpot", CFrame.new(0, 5.45, 0), Vector3.new(1.6, 0.45, 1.6), "#FFFFFF")
	addBlock(
		model,
		shell,
		"SporeGem",
		CFrame.new(0, 6.25, 0) * CFrame.fromEulerAnglesYXZ(0.5, 0.6, 0.5),
		Vector3.new(0.72, 0.72, 0.72),
		"#FFF066",
		true
	)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return MushroomEgg
