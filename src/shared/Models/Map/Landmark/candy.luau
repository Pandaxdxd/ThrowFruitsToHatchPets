--!strict
-- Marco temático da área Doces (remodelado do zero em estilo LEGO/voxel):
-- Castelo de Wafer & Glacê com torres de casquinha, portal de bengala doce (-X),
-- telhados de sorvete, pirulitos gigantes e confeitos brilhantes.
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

local FROST_PINK = Color3.fromHex("#F8BBD0")
local WAFER = Color3.fromHex("#F2C28F")
local WHITE = Color3.fromHex("#FFFFFF")
local CHERRY = Color3.fromHex("#FF4081")
local MINT = Color3.fromHex("#80CBC4")
local LEMON_GLOW = Color3.fromHex("#FFF176")
local CHOCO = Color3.fromHex("#5D4037")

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
	model.Name = "Landmark_candy"

	local base = addPart(model, nil, {
		Name = "FrostingCourt",
		Size = Vector3.new(62, 2.2, 62),
		CFrame = CFrame.new(0, 1.1, 0),
		Color = FROST_PINK,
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

	-- Corpo principal do Castelo de Wafer com cobertura de glacê branco
	box("CastleKeep", CFrame.new(6, 13.0, 0), Vector3.new(28, 22, 30), WAFER, nil, false, true)
	box("CastleIcing", CFrame.new(6, 25.0, 0), Vector3.new(31, 2.8, 33), WHITE)
	box("CastleGateDoor", CFrame.new(-8.2, 7.6, 0), Vector3.new(1.0, 11.0, 9.0), CHOCO)
	box(
		"CastleGateArch",
		CFrame.new(-8.6, 14.0, 0),
		Vector3.new(1.6, 2.2, 12.0),
		CHERRY,
		Enum.Material.Neon,
		true
	)
	box("CastleCenterTower", CFrame.new(8, 34.0, 0), Vector3.new(14, 16, 14), FROST_PINK)
	box("CastleCenterCone1", CFrame.new(8, 43.5, 0), Vector3.new(16, 3.6, 16), CHERRY)
	box("CastleCenterCone2", CFrame.new(8, 47.0, 0), Vector3.new(10, 3.6, 10), WHITE)
	box(
		"CastleCherryTop",
		CFrame.new(8, 51.0, 0),
		Vector3.new(4.6, 4.6, 4.6),
		LEMON_GLOW,
		Enum.Material.Neon,
		true
	)

	-- 4 Torres laterais listradas de menta e morango
	for _, tx in { -9, 21 } do
		for _, tz in { -17, 17 } do
			box("CandyTowerLow", CFrame.new(tx, 10.0, tz), Vector3.new(9.5, 16, 9.5), WHITE, nil, false, true)
			box(
				"CandyTowerMid",
				CFrame.new(tx, 21.5, tz),
				Vector3.new(9.5, 7, 9.5),
				if tx < 0 then CHERRY else MINT
			)
			box(
				"CandyTowerRoof",
				CFrame.new(tx, 27.5, tz),
				Vector3.new(11.2, 5.2, 11.2),
				if tz < 0 then MINT else CHERRY
			)
			box(
				"CandyTowerOrb",
				CFrame.new(tx, 31.8, tz),
				Vector3.new(3.4, 3.4, 3.4),
				LEMON_GLOW,
				Enum.Material.Neon,
				true
			)
		end
	end

	-- 2 Pirulitos gigantes guardando a entrada (-X) + caminho de confeitos
	for _, lz in { -18, 18 } do
		box("LollyStick", CFrame.new(-22, 9.5, lz), Vector3.new(1.8, 15, 1.8), WHITE)
		box(
			"LollyDisc",
			CFrame.new(-22, 19.5, lz),
			Vector3.new(3.0, 10.5, 10.5),
			if lz < 0 then CHERRY else MINT
		)
		box("LollySwirl", CFrame.new(-22, 19.5, lz), Vector3.new(3.6, 5.2, 5.2), WHITE)
	end
	for i = 0, 3 do
		box(
			"GumdropStep_" .. i,
			CFrame.new(-12 - i * 4.8, 2.4, 0),
			Vector3.new(3.4, 0.7, 7.0),
			if i % 2 == 0 then MINT else LEMON_GLOW
		)
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return Landmark
