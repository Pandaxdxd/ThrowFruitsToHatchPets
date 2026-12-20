--!strict
-- Canteiro de flores voxel elevado com moldura de madeira, grama e flores coloridas.
-- Pivô no centro da base no chão (y = 0), frente para -Z. Limite <= 150 peças.

local FlowerBed = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Collide: boolean?,
}

local WOOD_BOX = Color3.fromHex("#8D5B3E")
local WOOD_TRIM = Color3.fromHex("#5D4037")
local SOIL = Color3.fromHex("#4E342E")
local GRASS_BED = Color3.fromHex("#43A047")
local LEAF = Color3.fromHex("#66BB6A")
local FLOWERS = {
	Color3.fromHex("#FF6FB5"),
	Color3.fromHex("#FFD54F"),
	Color3.fromHex("#4FC3F7"),
	Color3.fromHex("#FF5252"),
	Color3.fromHex("#B388FF"),
}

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

function FlowerBed.build(_params: { [string]: any }?): Model
	local model = Instance.new("Model")
	model.Name = "FlowerBed"

	local boxBase = addPart(model, nil, {
		Name = "PlanterBox",
		Size = Vector3.new(18.0, 1.8, 9.0),
		CFrame = CFrame.new(0, 0.9, 0),
		Color = WOOD_BOX,
		Collide = true,
	})
	model.PrimaryPart = boxBase

	local function box(name: string, pos: Vector3, size: Vector3, col: Color3, collide: boolean?)
		addPart(
			model,
			boxBase,
			{ Name = name, CFrame = CFrame.new(pos), Size = size, Color = col, Collide = collide }
		)
	end

	box("TrimTop", Vector3.new(0, 1.85, 0), Vector3.new(18.6, 0.35, 9.6), WOOD_TRIM, true)
	box("Soil", Vector3.new(0, 1.9, 0), Vector3.new(16.4, 0.45, 7.4), SOIL)
	box("MossBed", Vector3.new(0, 2.25, 0), Vector3.new(15.6, 0.4, 6.8), GRASS_BED)

	local spots = {
		Vector3.new(-5.8, 0, -1.6),
		Vector3.new(-3.0, 0, 1.4),
		Vector3.new(-0.2, 0, -1.2),
		Vector3.new(2.8, 0, 1.5),
		Vector3.new(5.6, 0, -1.4),
		Vector3.new(-4.4, 0, 0.6),
		Vector3.new(1.4, 0, -0.4),
		Vector3.new(4.2, 0, 0.8),
	}
	for i, sp in spots do
		box("Stem_" .. i, Vector3.new(sp.X, 2.75, sp.Z), Vector3.new(0.5, 0.8, 0.5), LEAF)
		box(
			"Bloom_" .. i,
			Vector3.new(sp.X, 3.35, sp.Z),
			Vector3.new(1.3, 0.9, 1.3),
			FLOWERS[((i - 1) % #FLOWERS) + 1]
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return FlowerBed
