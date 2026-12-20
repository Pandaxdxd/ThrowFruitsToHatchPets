--!strict
-- Poste com lanterna praiana voxel para as avenidas, praça e cercados.
-- Pivô no centro da base no chão (y = 0), frente para -Z. Limite <= 150 peças.

local LampPost = {}

export type Params = {
	GlowColor: Color3?,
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

local WOOD_BASE = Color3.fromHex("#6D4C41")
local WOOD_POST = Color3.fromHex("#4E342E")
local DARK_IRON = Color3.fromHex("#3E2723")
local BRASS = Color3.fromHex("#D4A24C")
local DEFAULT_GLOW = Color3.fromHex("#FFE082")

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

function LampPost.build(params: Params?): Model
	local glow = if params and typeof(params.GlowColor) == "Color3" then params.GlowColor else DEFAULT_GLOW
	local model = Instance.new("Model")
	model.Name = "LampPost"

	local base = addPart(model, nil, {
		Name = "Base",
		Size = Vector3.new(1.8, 1.0, 1.8),
		CFrame = CFrame.new(0, 0.5, 0),
		Color = WOOD_BASE,
		Collide = true,
	})
	model.PrimaryPart = base

	local function box(
		name: string,
		pos: Vector3,
		size: Vector3,
		col: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, base, {
			Name = name,
			CFrame = CFrame.new(pos),
			Size = size,
			Color = col,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	box("BrassRing", Vector3.new(0, 1.2, 0), Vector3.new(1.3, 0.45, 1.3), BRASS, nil, false)
	box("Pole", Vector3.new(0, 5.1, 0), Vector3.new(0.75, 7.6, 0.75), WOOD_POST, nil, false, true)
	box("LampBase", Vector3.new(0, 9.1, 0), Vector3.new(2.1, 0.45, 2.1), DARK_IRON, nil, false)
	box("LampGlass", Vector3.new(0, 10.15, 0), Vector3.new(1.55, 1.7, 1.55), glow, Enum.Material.Neon, true)
	box("LampRoof", Vector3.new(0, 11.25, 0), Vector3.new(2.4, 0.55, 2.4), DARK_IRON, nil, false)
	box("LampFinial", Vector3.new(0, 11.75, 0), Vector3.new(1.1, 0.5, 1.1), BRASS, nil, false)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return LampPost
