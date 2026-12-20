--!strict
-- Margem temática da área Cidade Neon (degraus roxo-escuro, circuitos luminosos e torres cyber).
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

local SHORE = Color3.fromHex("#2A154A")
local BODY_A = Color3.fromHex("#1A0E33")
local BODY_B = Color3.fromHex("#130926")
local BODY_C = Color3.fromHex("#0D061C")
local TOP_A = Color3.fromHex("#2E1759")
local TOP_B = Color3.fromHex("#3A1F6E")
local TOP_C = Color3.fromHex("#472682")
local TOWER_COL = Color3.fromHex("#1E113A")
local NEON_CYAN = Color3.fromHex("#00E5FF")
local NEON_PINK = Color3.fromHex("#E040FB")
local NEON_YELLOW = Color3.fromHex("#FFF176")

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
	model.Name = "Bank_neon"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = BODY_A,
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
	slab("Hill1Body", 112, 132, 20.6, BODY_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, TOP_A)
	slab("Hill2Body", 132, 153, 37.6, BODY_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, TOP_B)
	slab("Hill3Body", 153, 178, 56.6, BODY_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, TOP_C)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, BODY_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, BODY_C, length + 0.8, false)

	-- Faixas de circuito Neon ao longo da borda dos degraus (encostam de ponta a ponta!)
	box(
		"EdgeNeonPlat",
		CFrame.new(side * 13.6, 4.9, 0),
		Vector3.new(0.8, 0.8, length),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)
	box(
		"EdgeNeonH1",
		CFrame.new(side * 111.6, 21.9, 0),
		Vector3.new(0.8, 0.9, length),
		NEON_PINK,
		Enum.Material.Neon,
		true
	)
	box(
		"EdgeNeonH2",
		CFrame.new(side * 131.6, 38.9, 0),
		Vector3.new(0.8, 0.9, length),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)

	-- Cascata de luz cyber descendo o paredão
	local fallZ = length * 0.16 * side
	box(
		"CyberFall2",
		CFrame.new(cx(130.6, 132.8), 30.8, fallZ),
		Vector3.new(2.2, 17.4, 6.4),
		NEON_PINK,
		Enum.Material.Neon,
		true
	)
	box(
		"CyberFall1",
		CFrame.new(cx(110.6, 112.8), 13.6, fallZ),
		Vector3.new(2.2, 17.2, 6.4),
		NEON_CYAN,
		Enum.Material.Neon,
		true
	)

	-- Postes holográficos na borda do patamar + prédios cyber nos degraus altos
	for _, zf in { -0.34, 0.34 } do
		local pz = length * zf
		box("NeonPylon", CFrame.new(side * 20, 12.5, pz), Vector3.new(2.2, 15, 2.2), TOWER_COL)
		box(
			"NeonBeacon",
			CFrame.new(side * 20, 18.8, pz),
			Vector3.new(4.2, 3.6, 4.2),
			if zf < 0 then NEON_CYAN else NEON_PINK,
			Enum.Material.Neon,
			true
		)
	end

	local towers = {
		{ x = 123, y = 22.0, z = -length * 0.24, w = 14, h = 24, col = NEON_CYAN },
		{ x = 143, y = 39.0, z = length * 0.20, w = 16, h = 28, col = NEON_PINK },
		{ x = 164, y = 58.0, z = -length * 0.18, w = 18, h = 26, col = NEON_YELLOW },
	}
	for i, tw in towers do
		box(
			"CyberBldg_" .. i,
			CFrame.new(side * tw.x, tw.y + tw.h * 0.5, tw.z),
			Vector3.new(tw.w, tw.h, tw.w),
			TOWER_COL
		)
		box(
			"CyberFace_" .. i,
			CFrame.new(side * (tw.x - tw.w * 0.5 - 0.3), tw.y + tw.h * 0.55, tw.z),
			Vector3.new(0.6, tw.h * 0.65, tw.w * 0.65),
			tw.col,
			Enum.Material.Neon,
			true
		)
		box(
			"CyberCap_" .. i,
			CFrame.new(side * tw.x, tw.y + tw.h + 1.0, tw.z),
			Vector3.new(tw.w + 1, 1.4, tw.w + 1),
			tw.col,
			Enum.Material.Neon,
			true
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
