--!strict
-- Modelo LEGO/voxel do Ovo Geodo de Diamante (Ilha 13 — Crystal).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 45 peças.

local CrystalEgg = {}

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

function CrystalEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_crystal"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#5E3D96")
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
		local col = if i <= 3 then "#3C285E" elseif i >= 8 then "#8E62D4" else "#5E3D96"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Geodo rachado na frente revelando coração de diamante prismático
	studOnShell(model, shell, "GeodeCavity", 5, 0, Vector3.new(2.5, 3.4, 0.55), "#261442", false, 0.16)
	studOnShell(model, shell, "GeodeAqua", 5, 0, Vector3.new(1.6, 2.4, 0.68), "#80F5FF", true, 0.24)
	studOnShell(model, shell, "GeodeCore", 5, 0, Vector3.new(0.8, 1.3, 0.78), "#FFFFFF", true, 0.30)

	-- Cristais laterais saindo da casca
	local sides: { { any } } = {
		{ 4, 1.2, "#EA80FC" },
		{ 6, -1.2, "#80F5FF" },
		{ 4, 2.5, "#80F5FF" },
		{ 6, -2.5, "#EA80FC" },
	}
	for i, sd in sides do
		studOnShell(
			model,
			shell,
			"SideCrystal_" .. i,
			sd[1] :: number,
			sd[2] :: number,
			Vector3.new(0.78, 1.65, 0.78),
			sd[3] :: string,
			true,
			0.32
		)
	end

	-- Coroa explosiva de 7 pontas de cristal no topo
	addBlock(model, shell, "SpireMain", CFrame.new(0, 6.75, 0), Vector3.new(1.05, 3.2, 1.05), "#E0FDFF", true)
	local cCols = { "#80F5FF", "#EA80FC", "#B388FF" }
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		local cf = CFrame.new(math.cos(a) * 1.35, 6.05 + (k % 2) * 0.25, math.sin(a) * 1.35)
			* CFrame.fromEulerAnglesYXZ(math.sin(a) * 0.32, 0, -math.cos(a) * 0.32)
		addBlock(
			model,
			shell,
			"Spire_" .. k,
			cf,
			Vector3.new(0.72, 2.0 + (k % 2) * 0.4, 0.72),
			cCols[(k % 3) + 1],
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

return CrystalEgg
