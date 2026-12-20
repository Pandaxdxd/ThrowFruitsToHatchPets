--!strict
-- Cerejeira (Sakura) voxel esculpida com raízes, galhos, copa rosa em 3 tons e pétalas caídas.
-- Pivô no centro da base no chão (y = 0), frente para -Z. Limite <= 150 peças.

local SakuraTree = {}

export type Params = {
	Scale: number?,
}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Smooth: boolean?,
	Collide: boolean?,
}

local BARK_DARK = Color3.fromHex("#5D4037")
local BARK_MAIN = Color3.fromHex("#6D4C41")
local PINK_DEEP = Color3.fromHex("#FF6FB5")
local PINK_MID = Color3.fromHex("#FF8FC0")
local PINK_LIGHT = Color3.fromHex("#FFB7D5")
local PINK_PALE = Color3.fromHex("#FFD1E4")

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
	part.TopSurface = if spec.Smooth then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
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

function SakuraTree.build(params: Params?): Model
	local s = if params and type(params.Scale) == "number" then math.clamp(params.Scale, 0.6, 2.2) else 1.0
	local model = Instance.new("Model")
	model.Name = "SakuraTree"

	local root = addPart(model, nil, {
		Name = "RootBase",
		Size = Vector3.new(3.6, 1.8, 3.6) * s,
		CFrame = CFrame.new(0, 0.9 * s, 0),
		Color = BARK_DARK,
		Collide = true,
	})
	model.PrimaryPart = root

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		col: Color3,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(
			model,
			root,
			{ Name = name, CFrame = cf, Size = size, Color = col, Smooth = smooth, Collide = collide }
		)
	end

	box("Trunk", CFrame.new(0, 4.8 * s, 0), Vector3.new(2.3, 7.2, 2.3) * s, BARK_MAIN, false, true)
	box(
		"UpperTrunk",
		CFrame.new(1.2 * s, 8.6 * s, 0.3 * s) * CFrame.Angles(0, 0, math.rad(-16)),
		Vector3.new(1.8, 3.6, 1.8) * s,
		BARK_MAIN
	)
	box(
		"BranchL",
		CFrame.new(-2.2 * s, 8.2 * s, -0.6 * s) * CFrame.Angles(0, 0, math.rad(22)),
		Vector3.new(4.0, 1.5, 1.5) * s,
		BARK_DARK
	)
	box(
		"BranchR",
		CFrame.new(2.6 * s, 9.2 * s, 0.8 * s) * CFrame.Angles(0, 0, math.rad(-22)),
		Vector3.new(3.8, 1.4, 1.4) * s,
		BARK_DARK
	)

	box("CanopyMain", CFrame.new(0.6 * s, 11.8 * s, 0), Vector3.new(9.2, 4.0, 8.6) * s, PINK_MID)
	box("CanopyLeft", CFrame.new(-3.6 * s, 10.6 * s, -1.6 * s), Vector3.new(5.8, 3.2, 5.4) * s, PINK_LIGHT)
	box("CanopyRight", CFrame.new(4.0 * s, 11.2 * s, 1.8 * s), Vector3.new(5.6, 3.4, 5.2) * s, PINK_DEEP)
	box("CanopyTop", CFrame.new(0.2 * s, 14.5 * s, 0.4 * s), Vector3.new(6.2, 2.8, 6.0) * s, PINK_PALE)
	box("CanopyHang", CFrame.new(-2.4 * s, 8.6 * s, 2.8 * s), Vector3.new(3.2, 2.2, 3.0) * s, PINK_LIGHT)
	box("CanopyCrown", CFrame.new(0.4 * s, 16.4 * s, 0.2 * s), Vector3.new(3.4, 1.6, 3.4) * s, PINK_LIGHT)

	box("Petal1", CFrame.new(-3.2 * s, 0.16 * s, -2.5 * s), Vector3.new(1.4, 0.25, 1.4) * s, PINK_LIGHT, true)
	box("Petal2", CFrame.new(2.8 * s, 0.16 * s, 2.2 * s), Vector3.new(1.2, 0.25, 1.2) * s, PINK_MID, true)
	box("Petal3", CFrame.new(1.5 * s, 0.16 * s, -3.4 * s), Vector3.new(1.0, 0.25, 1.0) * s, PINK_PALE, true)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return SakuraTree
