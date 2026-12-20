--!strict
-- Marco temático da área Gelo (remodelado do zero em estilo LEGO/voxel):
-- Cidadela Glacial esculpida sobre iceberg com torres gêmeas de cristal de gelo,
-- portal congelado virado para o canal (-X), cachoeira congelada e farol aurora.
-- Pivô na base (y = 0), frente para o canal = -X local, área <= 90x90, <= 150 peças.

local Landmark = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Smooth: boolean?,
	Collide: boolean?,
}

local SNOW = Color3.fromHex("#FFFFFF")
local ICE_PALE = Color3.fromHex("#D7F3FF")
local ICE_MID = Color3.fromHex("#81D4FA")
local ICE_DEEP = Color3.fromHex("#29B6F6")
local ICE_DARK = Color3.fromHex("#0288D1")
local AURORA_CYAN = Color3.fromHex("#80F7FF")
local AURORA_MINT = Color3.fromHex("#64FFDA")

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

function Landmark.build(_params: { [string]: any }?): Model
	local model = Instance.new("Model")
	model.Name = "Landmark_ice"

	local base = addPart(model, nil, {
		Name = "GlacierBase",
		Size = Vector3.new(64, 4.0, 64),
		CFrame = CFrame.new(0, 2.0, 0),
		Color = ICE_PALE,
		Collide = true,
	})
	model.PrimaryPart = base

	local function box(
		name: string,
		cf: CFrame,
		size: Vector3,
		col: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, base, {
			Name = name,
			CFrame = cf,
			Size = size,
			Color = col,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	-- Base do iceberg + muralha central da cidadela de gelo
	box("IceStep", CFrame.new(4, 6.0, 0), Vector3.new(46, 4.0, 48), ICE_MID, nil, false, true)
	box("KeepBody", CFrame.new(8, 20.0, 0), Vector3.new(26, 26.0, 28), ICE_PALE, nil, false, true)
	box("KeepRoof", CFrame.new(8, 35.0, 0), Vector3.new(22, 4.0, 24), SNOW)
	box("KeepSpire", CFrame.new(8, 46.0, 0), Vector3.new(8, 18.0, 8), ICE_DEEP)
	box(
		"AuroraCrown",
		CFrame.new(8, 58.0, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		Vector3.new(6.5, 6.5, 6.5),
		AURORA_MINT,
		Enum.Material.Neon,
		true
	)

	-- Portal glacial voltado para o canal (-X)
	box(
		"GateArch",
		CFrame.new(-6, 17.5, 0),
		Vector3.new(4.2, 17.0, 12.0),
		AURORA_CYAN,
		Enum.Material.Neon,
		true
	)
	box("GateBridge", CFrame.new(-16, 4.5, 0), Vector3.new(18, 2.2, 12), SNOW, nil, false, true)

	-- 4 Torres pontiagudas glaciais cercando o castelo
	for _, sx in { -14, 22 } do
		for _, sz in { -18, 18 } do
			local h = if sx < 0 then 28 else 36
			box(
				"IceTower",
				CFrame.new(sx, 4 + h * 0.5, sz),
				Vector3.new(10, h, 10),
				ICE_MID,
				nil,
				false,
				true
			)
			box("TowerBand", CFrame.new(sx, 4 + h * 0.65, sz), Vector3.new(10.6, 2.4, 10.6), ICE_DARK)
			box("TowerCap", CFrame.new(sx, 4 + h + 2.0, sz), Vector3.new(12, 2.4, 12), SNOW)
			box(
				"TowerSpire",
				CFrame.new(sx, 4 + h + 8.0, sz),
				Vector3.new(5.5, 10, 5.5),
				AURORA_CYAN,
				Enum.Material.Neon,
				true
			)
		end
	end

	-- Estalagmites de gelo anguladas na frente
	box(
		"ShardL",
		CFrame.new(-22, 10, -24) * CFrame.Angles(math.rad(-14), 0, math.rad(16)),
		Vector3.new(6, 18, 6),
		ICE_DEEP
	)
	box(
		"ShardR",
		CFrame.new(-22, 12, 24) * CFrame.Angles(math.rad(14), 0, math.rad(16)),
		Vector3.new(6, 21, 6),
		ICE_DEEP
	)

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
