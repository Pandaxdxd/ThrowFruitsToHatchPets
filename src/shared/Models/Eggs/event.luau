--!strict
-- Modelo LEGO/voxel do Ovo Celestial Supremo (Evento — Ovo Celestial).
-- Pivô no centro do ovo (0, 0, 0), 8×10.4×8 studs. PrimaryPart = "Shell". Total: 68 peças.

local EventEgg = {}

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

function EventEgg.build(params: { [string]: any }?): Model
	local opts = params or {}
	local model = Instance.new("Model")
	model.Name = "Egg_event"

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Size = Vector3.new(BASE_SIZE, HEIGHT, BASE_SIZE)
	shell.Color = Color3.fromHex("#FFFFFF")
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
		local isGold = i == 5
		local col = if isGold then "#FFD54F" elseif i <= 2 then "#E6E9F5" else "#FFFFFF"
		local cf = CFrame.new(0, y, 0)
		addBlock(model, shell, "LayerA_" .. i, cf, Vector3.new(w, LAYER_H + 0.02, narrow), col, isGold)
		addBlock(model, shell, "LayerB_" .. i, cf, Vector3.new(narrow, LAYER_H + 0.02, w), col, isGold)
		if mid > narrow + 0.25 and mid < w - 0.15 then
			addBlock(model, shell, "LayerC_" .. i, cf, Vector3.new(mid, LAYER_H + 0.02, mid), col, isGold)
		end
	end

	-- Filigrana dourada vertical frente/trás + medalhão Sol & Lua ciano
	for _, ly in { 3, 4, 6, 7, 8 } do
		studOnShell(
			model,
			shell,
			"FiligreeF_" .. ly,
			ly,
			0,
			Vector3.new(0.72, 1.05, 0.42),
			"#FFD54F",
			true,
			0.16
		)
		studOnShell(
			model,
			shell,
			"FiligreeB_" .. ly,
			ly,
			math.pi,
			Vector3.new(0.72, 1.05, 0.42),
			"#FFD54F",
			true,
			0.16
		)
	end
	studOnShell(model, shell, "CrestGold", 5, 0, Vector3.new(2.2, 2.2, 0.55), "#FFD54F", true, 0.28)
	studOnShell(model, shell, "CrestCyan", 5, 0, Vector3.new(1.25, 1.25, 0.72), "#38F5FF", true, 0.38)
	studOnShell(model, shell, "CrestCore", 5, 0, Vector3.new(0.55, 0.55, 0.82), "#FFFFFF", true, 0.44)

	-- Par duplo de asas celestiais douradas nas laterais
	for _, s in { -1, 1 } do
		local tag = if s > 0 then "R" else "L"
		addBlock(
			model,
			shell,
			"WingMid_" .. tag,
			CFrame.new(s * 4.7, 1.8, 0.2) * CFrame.fromEulerAnglesYXZ(0, -s * 0.2, s * 0.42),
			Vector3.new(2.2, 0.72, 0.48),
			"#FFD54F",
			true
		)
		addBlock(
			model,
			shell,
			"WingTop_" .. tag,
			CFrame.new(s * 5.4, 2.8, 0.3) * CFrame.fromEulerAnglesYXZ(0, -s * 0.25, s * 0.58),
			Vector3.new(2.4, 0.65, 0.45),
			"#FFF8D0",
			true
		)
		addBlock(
			model,
			shell,
			"WingLow_" .. tag,
			CFrame.new(s * 4.5, 0.6, 0.2) * CFrame.fromEulerAnglesYXZ(0, -s * 0.2, s * 0.18),
			Vector3.new(1.7, 0.60, 0.45),
			"#38F5FF",
			true
		)
	end

	-- Coroa imperial de 4 pontas + cristal central + anel orbital celeste
	addBlock(model, shell, "CrownBase", CFrame.new(0, 5.45, 0), Vector3.new(2.6, 0.55, 2.6), "#FFD54F", true)
	for k = 0, 3 do
		local a = (k / 4) * math.pi * 2 + math.pi * 0.25
		addBlock(
			model,
			shell,
			"CrownProng_" .. k,
			CFrame.new(math.cos(a) * 1.15, 6.45, math.sin(a) * 1.15),
			Vector3.new(0.58, 1.65, 0.58),
			"#FFD54F",
			true
		)
	end
	addBlock(
		model,
		shell,
		"CrownGem",
		CFrame.new(0, 6.95, 0) * CFrame.fromEulerAnglesYXZ(0.4, 0.7, 0.4),
		Vector3.new(0.95, 0.95, 0.95),
		"#38F5FF",
		true
	)

	local ringCF = CFrame.new(0, 0.5, 0) * CFrame.Angles(0.32, 0, 0.24)
	local segLen = (math.pi * 2 * 5.3 / 12) * 0.96
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		local cf = ringCF * CFrame.new(math.cos(a) * 5.3, 0, math.sin(a) * 5.3) * CFrame.Angles(0, -a, 0)
		addBlock(model, shell, "CelestialRing_" .. i, cf, Vector3.new(0.26, 0.26, segLen), "#FFD54F", true)
	end

	model.PrimaryPart = shell
	model.WorldPivot = CFrame.new()
	if type(opts.Scale) == "number" and opts.Scale > 0 and opts.Scale ~= 1 then
		model:ScaleTo(opts.Scale)
	end
	return model
end

return EventEgg
