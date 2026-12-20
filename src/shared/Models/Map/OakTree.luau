--!strict
-- Árvore frondosa voxel para a ilha e os degraus das montanhas, com copa em múltiplas camadas.
-- Pivô no centro da base no chão (y = 0), frente para -Z. Limite <= 150 peças.

local OakTree = {}

export type Params = {
	Scale: number?,
}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Collide: boolean?,
}

local BARK_DARK = Color3.fromHex("#6D4C41")
local BARK_MAIN = Color3.fromHex("#7D5236")
local GREEN_DEEP = Color3.fromHex("#3FA34D")
local GREEN_MID = Color3.fromHex("#4CAF50")
local GREEN_LIGHT = Color3.fromHex("#66BB6A")
local GREEN_BRIGHT = Color3.fromHex("#7CE05E")
local GREEN_TOP = Color3.fromHex("#98ED77")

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

function OakTree.build(params: Params?): Model
	local s = if params and type(params.Scale) == "number" then math.clamp(params.Scale, 0.6, 2.2) else 1.0
	local model = Instance.new("Model")
	model.Name = "OakTree"

	local root = addPart(model, nil, {
		Name = "RootBase",
		Size = Vector3.new(3.6, 1.8, 3.6) * s,
		CFrame = CFrame.new(0, 0.9 * s, 0),
		Color = BARK_DARK,
		Collide = true,
	})
	model.PrimaryPart = root

	local function box(name: string, pos: Vector3, size: Vector3, col: Color3, collide: boolean?)
		addPart(
			model,
			root,
			{ Name = name, CFrame = CFrame.new(pos), Size = size, Color = col, Collide = collide }
		)
	end

	box("Trunk", Vector3.new(0, 4.8 * s, 0), Vector3.new(2.3, 7.6, 2.3) * s, BARK_MAIN, true)
	box("CanopyCore", Vector3.new(0, 10.4 * s, 0), Vector3.new(8.6, 4.2, 8.6) * s, GREEN_MID)
	box("CanopyL", Vector3.new(-3.2 * s, 9.6 * s, 1.8 * s), Vector3.new(4.8, 3.0, 4.8) * s, GREEN_DEEP)
	box("CanopyR", Vector3.new(3.2 * s, 10.2 * s, -1.6 * s), Vector3.new(4.8, 3.2, 4.6) * s, GREEN_LIGHT)
	box("CanopyFront", Vector3.new(-0.8 * s, 10.0 * s, -3.2 * s), Vector3.new(4.4, 2.8, 4.0) * s, GREEN_LIGHT)
	box("CanopyUpper", Vector3.new(0.2 * s, 13.6 * s, -0.2 * s), Vector3.new(6.0, 3.0, 6.0) * s, GREEN_BRIGHT)
	box("CanopyPeak", Vector3.new(-0.5 * s, 15.6 * s, 0.3 * s), Vector3.new(3.4, 1.8, 3.4) * s, GREEN_TOP)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return OakTree
