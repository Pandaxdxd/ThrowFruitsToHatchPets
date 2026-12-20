--!strict
-- Coqueiro praiano voxel com tronco curvo em 4 gomos, cocos e 4 folhas arqueadas.
-- Pivô no centro da base no chão (y = 0), frente para -Z. Limite <= 150 peças.

local PalmTree = {}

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

local TRUNK_A = Color3.fromHex("#7D5236")
local TRUNK_B = Color3.fromHex("#946342")
local TRUNK_C = Color3.fromHex("#A6734F")
local TRUNK_D = Color3.fromHex("#8D5B3E")
local COCONUT_A = Color3.fromHex("#5D4037")
local COCONUT_B = Color3.fromHex("#4E342E")
local LEAF_A = Color3.fromHex("#43A047")
local LEAF_B = Color3.fromHex("#55B859")
local LEAF_TIP = Color3.fromHex("#76D275")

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

function PalmTree.build(params: Params?): Model
	local s = if params and type(params.Scale) == "number" then math.clamp(params.Scale, 0.6, 2.0) else 1.0
	local model = Instance.new("Model")
	model.Name = "PalmTree"

	local root = addPart(model, nil, {
		Name = "TrunkBase",
		Size = Vector3.new(2.2, 3.2, 2.2) * s,
		CFrame = CFrame.new(0, 1.6 * s, 0),
		Color = TRUNK_A,
		Collide = true,
	})
	model.PrimaryPart = root

	local function box(name: string, cf: CFrame, size: Vector3, col: Color3, collide: boolean?)
		addPart(model, root, { Name = name, CFrame = cf, Size = size, Color = col, Collide = collide })
	end

	box(
		"Trunk2",
		CFrame.new(0.7 * s, 4.6 * s, -0.3 * s) * CFrame.Angles(0, 0, math.rad(-10)),
		Vector3.new(1.8, 3.4, 1.8) * s,
		TRUNK_B,
		true
	)
	box(
		"Trunk3",
		CFrame.new(1.6 * s, 7.6 * s, -0.7 * s) * CFrame.Angles(0, 0, math.rad(-16)),
		Vector3.new(1.5, 3.4, 1.5) * s,
		TRUNK_C,
		true
	)
	box(
		"Trunk4",
		CFrame.new(2.5 * s, 10.2 * s, -1.0 * s) * CFrame.Angles(0, 0, math.rad(-10)),
		Vector3.new(1.3, 2.6, 1.3) * s,
		TRUNK_D,
		true
	)

	local crown = Vector3.new(2.7 * s, 11.6 * s, -1.1 * s)
	box("CrownHub", CFrame.new(crown), Vector3.new(2.0, 1.4, 2.0) * s, LEAF_A)
	box("Coconut1", CFrame.new(crown + Vector3.new(-0.9, -0.8, 0) * s), Vector3.one * (1.1 * s), COCONUT_A)
	box("Coconut2", CFrame.new(crown + Vector3.new(0.8, -0.8, 0.6) * s), Vector3.one * (1.1 * s), COCONUT_B)
	box("Coconut3", CFrame.new(crown + Vector3.new(0, -0.8, -0.9) * s), Vector3.one * (1.1 * s), COCONUT_A)

	for i = 0, 3 do
		local aDeg = i * 90 + 25
		local rad = math.rad(aDeg)
		local dx, dz = math.cos(rad), math.sin(rad)
		local leafCol = if i % 2 == 0 then LEAF_A else LEAF_B
		box(
			"FrondMid_" .. i,
			CFrame.new(crown + Vector3.new(dx * 2.8, 0.6, dz * 2.8) * s)
				* CFrame.Angles(0, -rad, math.rad(14)),
			Vector3.new(5.2, 0.9, 2.2) * s,
			leafCol
		)
		box(
			"FrondTip_" .. i,
			CFrame.new(crown + Vector3.new(dx * 5.6, -0.6, dz * 5.6) * s)
				* CFrame.Angles(0, -rad, math.rad(-24)),
			Vector3.new(3.0, 0.8, 1.7) * s,
			LEAF_TIP
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return PalmTree
