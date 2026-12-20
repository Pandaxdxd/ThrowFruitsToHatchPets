--!strict
-- Marco temático da área Bambu (remodelado do zero em estilo LEGO/voxel):
-- Pagode Jade de 3 andares com colunas vermelhas, beirais arrebitados dourados,
-- janelas iluminadas, escadaria de pedra, pináculo Neon e bosquinho de bambu.
-- Pivô na base (y = 0), frente para o canal = -X local, área <= 90x90, <= 150 peças.

local Landmark = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local BASE_MOSS = Color3.fromHex("#6D7A5E")
local STONE_A = Color3.fromHex("#B8B2A6")
local STONE_B = Color3.fromHex("#CFC8BC")
local WALL = Color3.fromHex("#F5EFE6")
local PILLAR_RED = Color3.fromHex("#C62828")
local ROOF_JADE = Color3.fromHex("#2E7D32")
local ROOF_DEEP = Color3.fromHex("#1B5E20")
local GOLD_GLOW = Color3.fromHex("#FFD54F")
local WIN_GLOW = Color3.fromHex("#FFE082")
local BAMBOO_A = Color3.fromHex("#66BB6A")
local BAMBOO_B = Color3.fromHex("#43A047")
local BAMBOO_NODE = Color3.fromHex("#C5E1A5")

local function addPart(model: Model, root: BasePart?, spec: BlockSpec): Part
	local part = Instance.new("Part")
	part.Name = spec.Name
	part.Size = spec.Size
	part.CFrame = spec.CFrame
	part.Color = spec.Color
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true

	local mat = spec.Material or Enum.Material.Plastic
	part.Material = mat
	if mat == Enum.Material.Plastic and not spec.Smooth then
		part.TopSurface = Enum.SurfaceType.Studs
		part.BottomSurface = Enum.SurfaceType.Inlet
	else
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	end
	part.FrontSurface = Enum.SurfaceType.Smooth
	part.BackSurface = Enum.SurfaceType.Smooth
	part.LeftSurface = Enum.SurfaceType.Smooth
	part.RightSurface = Enum.SurfaceType.Smooth
	if spec.Collide then
		part:SetAttribute("Collide", true)
	end
	part.Parent = model
	if root then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	return part
end

function Landmark.build(_params: { [string]: any }?): Model
	local model = Instance.new("Model")
	model.Name = "Landmark_bamboo"

	local base = addPart(model, nil, {
		Name = "PagodaTerrace",
		Size = Vector3.new(58, 2.4, 58),
		CFrame = CFrame.new(0, 1.2, 0),
		Color = BASE_MOSS,
		Collide = true,
	})
	model.PrimaryPart = base

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		col: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, base, {
			Name = name,
			CFrame = cf,
			Size = size,
			Color = col,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- Escadaria de pedra virada para o canal (-X)
	box("Step1", CFrame.new(-19, 1.8, 0), Vector3.new(14, 1.4, 14), STONE_A, nil, false, true)
	box("Step2", CFrame.new(-13, 2.8, 0), Vector3.new(10, 1.8, 12), STONE_B, nil, false, true)

	-- 3 Andares do Pagode Jade
	local tiers = {
		{ y = 3.6, w = 28, h = 11.0, rw = 36 },
		{ y = 17.2, w = 21, h = 9.5, rw = 28 },
		{ y = 29.2, w = 15, h = 8.0, rw = 21 },
	}
	for i, t in tiers do
		box(
			"TierBody_" .. i,
			CFrame.new(4, t.y + t.h * 0.5, 0),
			Vector3.new(t.w, t.h, t.w),
			WALL,
			nil,
			false,
			true
		)
		local cOff = t.w * 0.5 + 0.3
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				box(
					"CornerCol",
					CFrame.new(4 + sx * cOff, t.y + t.h * 0.5, sz * cOff),
					Vector3.new(1.8, t.h, 1.8),
					PILLAR_RED
				)
				box(
					"EaveGold",
					CFrame.new(4 + sx * (t.rw * 0.5 + 0.4), t.y + t.h + 2.2, sz * (t.rw * 0.5 + 0.4)),
					Vector3.new(2.0, 1.6, 2.0),
					GOLD_GLOW,
					Enum.Material.Neon,
					true
				)
			end
		end
		-- Janela principal (-X) + janelas laterais
		box(
			"WinFront_" .. i,
			CFrame.new(4 - t.w * 0.5 - 0.3, t.y + t.h * 0.52, 0),
			Vector3.new(0.5, t.h * 0.48, t.w * 0.36),
			WIN_GLOW,
			Enum.Material.Neon,
			true
		)
		box("EaveLow_" .. i, CFrame.new(4, t.y + t.h + 1.1, 0), Vector3.new(t.rw, 2.0, t.rw), ROOF_JADE)
		box(
			"EaveHigh_" .. i,
			CFrame.new(4, t.y + t.h + 2.7, 0),
			Vector3.new(t.rw - 5, 1.6, t.rw - 5),
			ROOF_DEEP
		)
	end

	-- Pináculo dourado Neon no ápice
	box("Spire", CFrame.new(4, 42.2, 0), Vector3.new(3.2, 6.8, 3.2), GOLD_GLOW, Enum.Material.Neon, true)
	box(
		"SpireGem",
		CFrame.new(4, 46.8, 0) * CFrame.Angles(0, math.rad(45), 0),
		Vector3.new(4.6, 2.2, 4.6),
		WIN_GLOW,
		Enum.Material.Neon,
		true
	)

	-- 4 Touceiras de bambu gigante cercando o pagode
	local clumps = {
		Vector3.new(-16, 2.4, -20),
		Vector3.new(-16, 2.4, 20),
		Vector3.new(22, 2.4, -18),
		Vector3.new(22, 2.4, 18),
	}
	for idx, pos in clumps do
		local h1 = if idx % 2 == 0 then 22 else 18
		local h2 = if idx % 2 == 0 then 16 else 24
		box(
			"BambooA",
			CFrame.new(pos + Vector3.new(-1.5, h1 * 0.5, -1.2)),
			Vector3.new(1.4, h1, 1.4),
			BAMBOO_A
		)
		box(
			"NodeA",
			CFrame.new(pos + Vector3.new(-1.5, h1 * 0.5, -1.2)),
			Vector3.new(1.8, 0.55, 1.8),
			BAMBOO_NODE
		)
		box(
			"LeafA",
			CFrame.new(pos + Vector3.new(-1.5, h1 + 0.9, -1.2)),
			Vector3.new(5.0, 2.0, 5.0),
			ROOF_JADE
		)
		box("BambooB", CFrame.new(pos + Vector3.new(1.8, h2 * 0.5, 1.4)), Vector3.new(1.4, h2, 1.4), BAMBOO_B)
		box("LeafB", CFrame.new(pos + Vector3.new(1.8, h2 + 0.9, 1.4)), Vector3.new(4.8, 1.9, 4.8), ROOF_DEEP)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
