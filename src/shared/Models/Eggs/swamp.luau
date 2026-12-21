--!strict
-- Modelo LEGO/voxel do Ovo do Brejo Espectral (Ilha 8 — Swamp).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 52 peças.

local SwampEgg = {}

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

function SwampEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_swamp"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#455E30")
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
		local col = if i <= 3 then "#304024" elseif i >= 8 then "#5E7A3C" else "#455E30"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- 6 raízes retorcidas agarradas na base
	for k = 0, 5 do
		local a = (k / 6) * math.pi * 2
		local cf = CFrame.new(math.sin(a) * 3.75, -2.5, math.cos(a) * 3.75)
			* CFrame.fromEulerAnglesYXZ(math.cos(a) * 0.22, a, -math.sin(a) * 0.22)
		addBlock(model, shell, "Root_" .. k, cf, Vector3.new(0.72, 4.4, 0.72), "#3D2B1F")
	end

	-- Fendas espectrais verde-limão neon
	local cracks = { { 5, 0 }, { 6, 0.22 }, { 4, -0.25 }, { 5, 1.6 }, { 6, -1.5 }, { 5, 3.0 }, { 7, 2.2 } }
	for i, cr in cracks do
		studOnShell(
			model,
			shell,
			"GlowCrack_" .. i,
			cr[1],
			cr[2],
			Vector3.new(0.65, 1.35, 0.42),
			"#B2FF59",
			true,
			0.14
		)
	end

	-- Vitória-régia + 3 foguinhos-fátuos verdes no topo
	addBlock(model, shell, "LilyA", CFrame.new(0, 5.4, 0), Vector3.new(3.6, 0.45, 3.6), "#558B2F")
	addBlock(model, shell, "LilyB", CFrame.new(0, 5.7, 0), Vector3.new(2.2, 0.35, 2.2), "#7CB342")
	local wisps = { { 0, 7.1, 0 }, { -1.6, 6.5, -0.8 }, { 1.6, 6.7, 0.7 } }
	for i, w in wisps do
		addBlock(
			model,
			shell,
			"WispBody_" .. i,
			CFrame.new(w[1], w[2], w[3]),
			Vector3.new(0.72, 0.95, 0.72),
			"#B2FF59",
			true
		)
		addBlock(
			model,
			shell,
			"WispTip_" .. i,
			CFrame.new(w[1], w[2] + 0.55, w[3]),
			Vector3.new(0.42, 0.55, 0.42),
			"#38EB8E",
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

return SwampEgg
