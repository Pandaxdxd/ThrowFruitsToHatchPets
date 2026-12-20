--!strict
-- Margem temática da área Reino das Nuvens (degraus fofos de nuvens + ilhas flutuantes e ouro).
-- Mantém o mesmo perfil exato 0..178 sem frestas entre trechos! Pivô em (0, 0, 0). Limite <= 150 peças.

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

local SHORE = Color3.fromHex("#CFE8FF")
local CLOUD_SHADOW_A = Color3.fromHex("#B8DCFA")
local CLOUD_SHADOW_B = Color3.fromHex("#9ACAF7")
local CLOUD_SHADOW_C = Color3.fromHex("#7FB7F2")
local CLOUD_WHITE = Color3.fromHex("#FFFFFF")
local CLOUD_SOFT = Color3.fromHex("#F2F8FF")
local GOLD = Color3.fromHex("#FFD54F")
local SKY_FALL = Color3.fromHex("#E0F7FA")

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
	model.Name = "Bank_sky"

	local function cx(x0: number, x1: number): number
		return side * ((x0 + x1) * 0.5)
	end

	local root = addPart(model, nil, {
		Name = "TerraceBody",
		Size = Vector3.new(98, 15.8, length),
		CFrame = CFrame.new(cx(14, 112), (3.8 + bottomY) * 0.5, 0),
		Color = CLOUD_SHADOW_A,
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
	cap("TerraceTop", 13.4, 112.4, 5.0, 1.2, CLOUD_WHITE)
	slab("Hill1Body", 112, 132, 20.6, CLOUD_SHADOW_A, length, true)
	cap("Hill1Top", 111.4, 132.4, 22.0, 1.4, CLOUD_WHITE)
	slab("Hill2Body", 132, 153, 37.6, CLOUD_SHADOW_B, length, true)
	cap("Hill2Top", 131.4, 153.4, 39.0, 1.4, CLOUD_SOFT)
	slab("Hill3Body", 153, 178, 56.6, CLOUD_SHADOW_C, length, true)
	cap("Hill3Top", 152.4, 178.4, 58.0, 1.4, CLOUD_WHITE)
	slab("SeamCorePlat", 14.5, 111.5, 3.4, CLOUD_SHADOW_B, length + 0.8, false)
	slab("SeamCoreHill", 112.5, 177.5, 56.0, CLOUD_SHADOW_C, length + 0.8, false)

	-- Tufos de nuvem fofos + pilares celestiais dourados
	for _, puff in
		{
			{ x = 20, y = 6.2, z = -length * 0.32, w = 12, h = 4.0, d = 14 },
			{ x = 104, y = 6.5, z = length * 0.30, w = 14, h = 4.6, d = 16 },
			{ x = 122, y = 23.8, z = -length * 0.16, w = 16, h = 5.0, d = 20 },
			{ x = 143, y = 41.0, z = length * 0.22, w = 18, h = 5.4, d = 22 },
		}
	do
		box(
			"CloudPuff",
			CFrame.new(side * puff.x, puff.y, puff.z),
			Vector3.new(puff.w, puff.h, puff.d),
			CLOUD_WHITE
		)
	end

	-- 2 Ilhas celestiais flutuando acima da margem com cachoeira luminosa!
	local function addFloatIsle(px: number, py: number, pz: number)
		local wx = side * px
		box("FloatCloudBase", CFrame.new(wx, py, pz), Vector3.new(18, 4.5, 18), CLOUD_WHITE)
		box("FloatCloudUnder", CFrame.new(wx, py - 3.6, pz), Vector3.new(11, 3.6, 11), CLOUD_SHADOW_B)
		box("FloatPillar", CFrame.new(wx, py + 7.5, pz), Vector3.new(3.2, 11, 3.2), CLOUD_SOFT)
		box(
			"FloatSun",
			CFrame.new(wx, py + 14.5, pz) * CFrame.Angles(0, math.rad(45), 0),
			Vector3.new(3.4, 3.4, 3.4),
			GOLD,
			Enum.Material.Neon,
			true
		)
	end
	addFloatIsle(128, 46, length * 0.22)
	addFloatIsle(152, 74, -length * 0.20)
	box(
		"SkyCascade",
		CFrame.new(side * 120, 32, length * 0.22),
		Vector3.new(3.0, 26, 5.2),
		SKY_FALL,
		Enum.Material.Neon,
		true
	)

	-- Coluna dourada na borda do canal
	box("SkyColumnBase", CFrame.new(side * 20, 11, length * 0.32), Vector3.new(3.2, 12, 3.2), CLOUD_WHITE)
	box(
		"SkyColumnOrb",
		CFrame.new(side * 20, 18.5, length * 0.32),
		Vector3.new(2.8, 2.8, 2.8),
		GOLD,
		Enum.Material.Neon,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bank
