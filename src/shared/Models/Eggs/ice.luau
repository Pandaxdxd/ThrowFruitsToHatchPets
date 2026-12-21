--!strict
-- Modelo LEGO/voxel do Ovo Glacial Boreal (Ilha 6 — Ice).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 52 peças.

local IceEgg = {}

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

function IceEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_ice"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#80DEFA")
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
		local col = if i >= 8 then "#FFFFFF" elseif i <= 3 then "#4FB6E8" else "#80DEFA"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Neve escorrendo em pingentes na camada 7
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2
		local drip = if k % 2 == 0 then 1.6 else 0.95
		studOnShell(
			model,
			shell,
			"SnowDrip_" .. k,
			7,
			a,
			Vector3.new(1.25, drip, 0.48),
			"#FFFFFF",
			false,
			0.16
		)
	end

	-- Brilho verde-aurora e ciano
	local auroras: { { any } } = {
		{ 5, 0, "#52FFB8" },
		{ 5, math.pi * 0.5, "#4DE8FF" },
		{ 5, math.pi, "#52FFB8" },
		{ 5, -math.pi * 0.5, "#4DE8FF" },
		{ 3, 0.5, "#52FFB8" },
		{ 3, -0.5, "#4DE8FF" },
	}
	for i, au in auroras do
		studOnShell(
			model,
			shell,
			"Aurora_" .. i,
			au[1] :: number,
			au[2] :: number,
			Vector3.new(0.95, 1.2, 0.42),
			au[3] :: string,
			true,
			0.14
		)
	end

	-- Coroa de 5 estalagmites de gelo + floco 3D no topo
	addBlock(
		model,
		shell,
		"IceSpireCore",
		CFrame.new(0, 6.65, 0),
		Vector3.new(0.85, 2.8, 0.85),
		"#B2F5FF",
		true
	)
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + 0.4
		local col = if k % 2 == 0 then "#59E0FF" else "#52FFB8"
		local cf = CFrame.new(math.cos(a) * 1.25, 6.1, math.sin(a) * 1.25)
			* CFrame.fromEulerAnglesYXZ(math.sin(a) * 0.25, 0, -math.cos(a) * 0.25)
		addBlock(model, shell, "IceSpire_" .. k, cf, Vector3.new(0.65, 1.75, 0.65), col, true)
	end
	addBlock(model, shell, "FlakeX", CFrame.new(0, 7.2, 0), Vector3.new(2.1, 0.35, 0.35), "#FFFFFF", true)
	addBlock(model, shell, "FlakeZ", CFrame.new(0, 7.2, 0), Vector3.new(0.35, 0.35, 2.1), "#FFFFFF", true)

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return IceEgg
