--!strict
-- Margem temática da área Abismo (rocha abissal azul-marinho, runas e flora ciano Neon).
-- Sem frestas entre trechos. Pivô em (0, 0, 0) na beira da água. Limite <= 150 peças.

local Bank = {}

export type Params = {
	Length: number?,
	Side: number?,
}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local SHORE = Color3.fromHex("#13204D")
local ROCK_A = Color3.fromHex("#0D1538")
local ROCK_B = Color3.fromHex("#090F2B")
local ROCK_C = Color3.fromHex("#060A1F")
local TOP_A = Color3.fromHex("#1A237E")
local TOP_B = Color3.fromHex("#151C66")
local TOP_C = Color3.fromHex("#101652")
local PILLAR = Color3.fromHex("#283593")
local CYAN_GLOW = Color3.fromHex("#00E5FF")
local BLUE_GLOW = Color3.fromHex("#448AFF")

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

function Bank.build(params: Params?): Model
	local length = if params and type(params.Length) == "number" then math.max(params.Length, 20) else 100
	local side = if params and params.Side == -1 then -1 else 1
	local bottomY = -12.0

	local model = Instance.new("Model")
	model.Name = "Bank_abyss"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = ROCK_A,
		Collide = true,
	})
	model.PrimaryPart = root

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		col: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, root, {
			Name = name,
			CFrame = cf,
			Size = size,
			Color = col,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	local function slab(
		name: string,
		x0: number,
		x1: number,
		topY: number,
		col: Color3,
		zLen: number,
		collide: boolean
	)
		local h = topY - bottomY
		box(
			name,
			CFrame.new(cx(x0, x1), (topY + bottomY) * 0.5, 0),
			Vector3.new(x1 - x0, h, zLen),
			col,
			nil,
			false,
			collide
		)
	end

	local function cap(name: string, x0: number, x1: number, topY: number, thick: number, col: Color3)
		box(
			name,
			CFrame.new(cx(x0, x1), topY - thick * 0.5, 0),
			Vector3.new(x1 - x0, thick, length),
			col,
			nil,
			false,
			true
		)
	end

	slab("Shore", 0, 14, 0.6, SHORE, length, true)
	cap("TerraceTop", 13.4, 112.4, 5.0, 1.2, TOP_A)
	slab("Hill1Body", 112, 132, 20.6, ROCK_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, TOP_A)
	slab("Hill2Body", 132, 153, 37.6, ROCK_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, TOP_B)
	slab("Hill3Body", 153, 178, 56.6, ROCK_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, TOP_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, ROCK_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, ROCK_C, length + 0.8, false)

	-- Fissura bioluminescente descendo o abismo
	local fallZ = -length * 0.2 * side
	box(
		"AbyssGlow2",
		CFrame.new(cx(130.5, 133.0), 30.8, fallZ),
		Vector3.new(2.5, 17.6, 6.8),
		CYAN_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"AbyssGlow1",
		CFrame.new(cx(110.5, 113.0), 13.6, fallZ),
		Vector3.new(2.5, 17.4, 6.8),
		CYAN_GLOW,
		Enum.Material.Neon,
		true
	)

	-- Pilares atlantes com anéis Neon + algas luminosas abissais
	for i, sp in
		{
			{ x = 20, y = 5.0, z = -length * 0.34, h = 14 },
			{ x = 103, y = 5.0, z = length * 0.32, h = 16 },
			{ x = 122, y = 22.0, z = length * 0.22, h = 20 },
			{ x = 143, y = 39.0, z = -length * 0.24, h = 24 },
			{ x = 164, y = 58.0, z = length * 0.18, h = 26 },
		}
	do
		box(
			"RunePillar_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h * 0.5, sp.z),
			Vector3.new(4.6, sp.h, 4.6),
			PILLAR
		)
		box(
			"RuneRing_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h * 0.65, sp.z),
			Vector3.new(5.2, 1.6, 5.2),
			CYAN_GLOW,
			Enum.Material.Neon,
			true
		)
		box(
			"RuneOrb_" .. i,
			CFrame.new(side * sp.x, sp.y + sp.h + 2.0, sp.z),
			Vector3.new(2.6, 2.6, 2.6),
			BLUE_GLOW,
			Enum.Material.Neon,
			true
		)
	end

	-- Algas bioluminescentes na borda
	box(
		"KelpA",
		CFrame.new(side * 19, 9.0, length * 0.28),
		Vector3.new(1.2, 8.0, 1.2),
		CYAN_GLOW,
		Enum.Material.Neon,
		true
	)
	box(
		"KelpB",
		CFrame.new(side * 22, 8.2, length * 0.24),
		Vector3.new(1.2, 6.4, 1.2),
		BLUE_GLOW,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
