--!strict
-- Banco de praça voxel com pés de pedra, ripas de madeira e encosto.
-- Pivô no centro da base no chão (y = 0), frente para -Z. Limite <= 150 peças.

local Bench = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Collide: boolean?,
}

local STONE = Color3.fromHex("#9E988E")
local WOOD_SEAT = Color3.fromHex("#C79663")
local WOOD_BACK = Color3.fromHex("#B07D4F")
local WOOD_DARK = Color3.fromHex("#5D4037")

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
	part.Material = Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Inlet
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

function Bench.build(_params: { [string]: any }?): Model
	local model = Instance.new("Model")
	model.Name = "Bench"

	local seat = addPart(model, nil, {
		Name = "Seat",
		Size = Vector3.new(7.4, 0.55, 2.2),
		CFrame = CFrame.new(0, 1.65, 0),
		Color = WOOD_SEAT,
		Collide = true,
	})
	model.PrimaryPart = seat

	local function box(name: string, cf: CFrame, size: Vector3, col: Color3, collide: boolean?)
		addPart(model, seat, { Name = name, CFrame = cf, Size = size, Color = col, Collide = collide })
	end

	for _, sx in { -2.8, 2.8 } do
		box("Leg", CFrame.new(sx, 0.7, 0), Vector3.new(0.8, 1.4, 2.0), STONE, true)
		box("ArmRest", CFrame.new(sx, 2.35, 0), Vector3.new(0.6, 0.4, 2.1), WOOD_DARK, true)
		box("BackPost", CFrame.new(sx, 2.55, 0.9), Vector3.new(0.6, 2.2, 0.55), WOOD_DARK, true)
	end
	box(
		"BackSlatLow",
		CFrame.new(0, 2.45, 0.85) * CFrame.Angles(math.rad(-8), 0, 0),
		Vector3.new(7.4, 0.65, 0.4),
		WOOD_BACK,
		true
	)
	box(
		"BackSlatHigh",
		CFrame.new(0, 3.25, 0.98) * CFrame.Angles(math.rad(-8), 0, 0),
		Vector3.new(7.4, 0.65, 0.4),
		WOOD_SEAT,
		true
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Bench
