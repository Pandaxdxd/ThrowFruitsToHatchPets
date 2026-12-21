--!strict
-- Modelo LEGO/voxel do Ovo do Faraó Dourado (Ilha 7 — Desert).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 63 peças.

local DesertEgg = {}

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

local function ringBand(
	model: Model,
	shell: BasePart,
	prefix: string,
	idx: number,
	hex: string,
	neon: boolean,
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
			hex,
			neon
		)
	end
end

function DesertEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_desert"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#F2C15A")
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
		local col = if i <= 3 then "#C48A3E" elseif i >= 9 then "#FFE082" else "#F2C15A"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Colarinho egípcio (Usekh) em listras azul lápis-lazúli e ouro
	ringBand(model, shell, "CollarBlue", 6, "#1B68D6", false, 0.44, 0.72)
	ringBand(model, shell, "CollarGold", 7, "#FFD54F", true, 0.40, 0.56)
	ringBand(model, shell, "CollarSand", 4, "#B87424", false, 0.38, 0.58)

	-- Escaravelho / Joia Solar Lápis na frente
	local fy = layerY(5)
	addBlock(
		model,
		shell,
		"ScarabGold",
		CFrame.new(0, fy, -(RADII[5] + 0.25)),
		Vector3.new(2.1, 1.6, 0.55),
		"#FFD54F",
		true
	)
	addBlock(
		model,
		shell,
		"ScarabLapis",
		CFrame.new(0, fy, -(RADII[5] + 0.34)),
		Vector3.new(1.1, 1.1, 0.75),
		"#2979FF",
		true
	)
	addBlock(
		model,
		shell,
		"ScarabEye",
		CFrame.new(0, fy, -(RADII[5] + 0.40)),
		Vector3.new(0.45, 0.45, 0.85),
		"#38F5FF",
		true
	)

	-- Disco Solar de Hórus + chifres dourados no topo
	addBlock(model, shell, "CrownBase", CFrame.new(0, 5.5, 0), Vector3.new(2.4, 0.65, 2.4), "#1B68D6")
	addBlock(model, shell, "SunDisc", CFrame.new(0, 6.8, 0), Vector3.new(1.65, 1.65, 0.72), "#FFD54F", true)
	addBlock(
		model,
		shell,
		"SunCore",
		CFrame.new(0, 6.8, -0.15),
		Vector3.new(0.75, 0.75, 0.75),
		"#FFF8D0",
		true
	)
	addBlock(
		model,
		shell,
		"HornL",
		CFrame.new(-1.55, 6.4, 0) * CFrame.fromEulerAnglesYXZ(0, 0, 0.35),
		Vector3.new(0.52, 2.1, 0.52),
		"#E8A824"
	)
	addBlock(
		model,
		shell,
		"HornR",
		CFrame.new(1.55, 6.4, 0) * CFrame.fromEulerAnglesYXZ(0, 0, -0.35),
		Vector3.new(0.52, 2.1, 0.52),
		"#E8A824"
	)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return DesertEgg
