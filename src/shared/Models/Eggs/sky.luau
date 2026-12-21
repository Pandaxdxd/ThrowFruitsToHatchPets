--!strict
-- Modelo LEGO/voxel do Ovo Celestial das Nuvens (Ilha 11 — Sky).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 63 peças.

local SkyEgg = {}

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

function SkyEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_sky"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#64B8FA")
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
		local col = if i <= 2 then "#FFFFFF" elseif i >= 8 then "#B8E4FF" else "#64B8FA"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col)
		end
	end

	-- Ninho fofo de nuvens brancas na base
	for k = 0, 7 do
		local a = (k / 8) * math.pi * 2
		local yOff = -3.5 + (k % 2) * 0.45
		addBlock(
			model,
			shell,
			"Cloud_" .. k,
			CFrame.new(math.sin(a) * 3.75, yOff, math.cos(a) * 3.75) * CFrame.Angles(0, a, 0),
			Vector3.new(2.2, 1.65, 2.0),
			"#FFFFFF"
		)
	end

	-- Faixa dourada celestial na camada 6
	local bandR = RADII[6] + 0.31
	local bandY = layerY(6)
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		addBlock(
			model,
			shell,
			"GoldBand_" .. i,
			CFrame.new(math.sin(a) * bandR, bandY, math.cos(a) * bandR) * CFrame.Angles(0, a, 0),
			Vector3.new(bandR * 0.86, LAYER_H * 0.52, 0.36),
			"#FFD54F",
			true
		)
	end

	-- Par de asinhas angelicais brancas nas laterais
	for _, s in { -1, 1 } do
		local tag = if s > 0 then "R" else "L"
		addBlock(
			model,
			shell,
			"WingMid_" .. tag,
			CFrame.new(s * 4.5, 1.2, 0.2) * CFrame.fromEulerAnglesYXZ(0, -s * 0.2, s * 0.35),
			Vector3.new(1.9, 0.72, 0.55),
			"#FFFFFF"
		)
		addBlock(
			model,
			shell,
			"WingTop_" .. tag,
			CFrame.new(s * 5.2, 2.0, 0.3) * CFrame.fromEulerAnglesYXZ(0, -s * 0.25, s * 0.52),
			Vector3.new(2.1, 0.65, 0.50),
			"#E3F2FD"
		)
		addBlock(
			model,
			shell,
			"WingLow_" .. tag,
			CFrame.new(s * 4.3, 0.3, 0.2) * CFrame.fromEulerAnglesYXZ(0, -s * 0.2, s * 0.15),
			Vector3.new(1.5, 0.60, 0.48),
			"#FFFFFF"
		)
	end

	-- Auréola dourada flutuando no topo
	local haloCF = CFrame.new(0, 6.55, 0) * CFrame.Angles(0.14, 0, 0)
	local segLen = (math.pi * 2 * 2.1 / 10) * 0.96
	for i = 0, 9 do
		local a = (i / 10) * math.pi * 2
		local cf = haloCF * CFrame.new(math.cos(a) * 2.1, 0, math.sin(a) * 2.1) * CFrame.Angles(0, -a, 0)
		addBlock(model, shell, "Halo_" .. i, cf, Vector3.new(0.32, 0.32, segLen), "#FFD54F", true)
	end

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return SkyEgg
