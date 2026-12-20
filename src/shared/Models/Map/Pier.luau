--!strict
-- Píer curto de vila + barquinho a remo voxel atracado ao lado.
-- Usado nas vilas das margens para descer do patamar até a água.
-- Pivô no centro da base no nível da água (y = 0), frente virada para -Z. Limite <= 150 peças.

local Pier = {}

export type Params = {
	Theme: string?,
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

local WOOD_DECK = Color3.fromHex("#C79663")
local WOOD_ALT = Color3.fromHex("#B07D4F")
local WOOD_DARK = Color3.fromHex("#5D4037")
local WOOD_PILING = Color3.fromHex("#4E342E")
local ROPE_TAN = Color3.fromHex("#E0C394")
local BOAT_HULL = Color3.fromHex("#D9534F")
local BOAT_TRIM = Color3.fromHex("#FFF8EE")
local BOAT_SEAT = Color3.fromHex("#A67346")
local LANTERN_GLOW = Color3.fromHex("#FFE082")
local DARK_IRON = Color3.fromHex("#3E2723")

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

function Pier.build(_params: Params?): Model
	local model = Instance.new("Model")
	model.Name = "Pier"

	local deck = addPart(model, nil, {
		Name = "PierDeck",
		Size = Vector3.new(8.0, 0.8, 24.0),
		CFrame = CFrame.new(0, 1.4, -2.0),
		Color = WOOD_DECK,
		Collide = true,
	})
	model.PrimaryPart = deck

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, deck, {
			Name = name,
			Size = size,
			CFrame = cf,
			Color = color,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- Tábuas alternadas + escada de subida para a margem (+Z)
	for i = 0, 5 do
		box("Plank", CFrame.new(0, 1.84, 8.0 - i * 4.0), Vector3.new(7.8, 0.1, 1.8), WOOD_ALT, nil, false)
	end
	for s = 1, 3 do
		box(
			"PierStep",
			CFrame.new(0, 1.4 + s * 1.1, 10.5 + s * 1.8),
			Vector3.new(7.4, 1.1, 2.0),
			WOOD_ALT,
			nil,
			false,
			true
		)
	end

	-- Pilares, cabeços de amarração, caixote e lanterna na ponta
	for _, sx in { -3.5, 3.5 } do
		for _, pz in { 8.0, -2.0, -12.5 } do
			box("Piling", CFrame.new(sx, -1.8, pz), Vector3.new(1.3, 7.6, 1.3), WOOD_PILING, nil, false, true)
			box("BollardCap", CFrame.new(sx, 2.3, pz), Vector3.new(1.5, 0.6, 1.5), WOOD_DARK, nil, false)
		end
	end
	box("PierCrate", CFrame.new(-2.2, 2.8, -8.5), Vector3.new(2.4, 2.0, 2.4), WOOD_ALT, nil, false, true)
	box(
		"PierLanternPole",
		CFrame.new(-3.2, 4.4, -12.2),
		Vector3.new(0.6, 5.2, 0.6),
		WOOD_DARK,
		nil,
		false,
		true
	)
	box(
		"PierLantern",
		CFrame.new(-3.2, 7.5, -12.2),
		Vector3.new(1.3, 1.4, 1.3),
		LANTERN_GLOW,
		Enum.Material.Neon,
		true
	)
	box("PierLanternCap", CFrame.new(-3.2, 8.4, -12.2), Vector3.new(1.8, 0.4, 1.8), DARK_IRON, nil, false)

	-- Corda ligando o píer ao barquinho voxel atracado em X = +7.8
	box(
		"MoorRope",
		CFrame.new(4.9, 1.7, -8.5) * CFrame.Angles(0, 0, math.rad(-20)),
		Vector3.new(3.2, 0.3, 0.3),
		ROPE_TAN,
		nil,
		true
	)

	-- Barquinho a remo LEGO flutuando ao lado
	local bx, bz = 8.2, -7.0
	local boatYaw = CFrame.Angles(0, math.rad(10), 0)
	local function bPart(name: string, off: Vector3, size: Vector3, col: Color3)
		box(name, CFrame.new(bx, 0.5, bz) * boatYaw * CFrame.new(off), size, col, nil, false, false)
	end
	bPart("BoatKeel", Vector3.new(0, 0.0, 0), Vector3.new(4.6, 0.7, 10.0), BOAT_HULL)
	bPart("BoatSideL", Vector3.new(-2.1, 0.9, 0), Vector3.new(0.6, 1.4, 9.6), BOAT_HULL)
	bPart("BoatSideR", Vector3.new(2.1, 0.9, 0), Vector3.new(0.6, 1.4, 9.6), BOAT_HULL)
	bPart("BoatStern", Vector3.new(0, 0.9, 4.7), Vector3.new(4.6, 1.4, 0.7), BOAT_HULL)
	bPart("BoatBow", Vector3.new(0, 1.0, -5.2), Vector3.new(3.2, 1.5, 1.6), BOAT_HULL)
	bPart("BoatTrimL", Vector3.new(-2.1, 1.7, 0), Vector3.new(0.8, 0.35, 10.0), BOAT_TRIM)
	bPart("BoatTrimR", Vector3.new(2.1, 1.7, 0), Vector3.new(0.8, 0.35, 10.0), BOAT_TRIM)
	bPart("BoatBenchA", Vector3.new(0, 0.95, 1.6), Vector3.new(3.8, 0.4, 1.4), BOAT_SEAT)
	bPart("BoatBenchB", Vector3.new(0, 0.95, -1.8), Vector3.new(3.8, 0.4, 1.4), BOAT_SEAT)
	bPart("Oar", Vector3.new(-0.8, 1.3, 0.4), Vector3.new(0.4, 0.35, 7.2), WOOD_DECK)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Pier
