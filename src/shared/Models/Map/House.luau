--!strict
-- Casa temática voxel para as vilas nas margens das 14 áreas do canal.
-- Suporta build({ Theme = idDaArea }) com 6 arquétipos distintos (cottage, flat, dome, mushroom, stilts, candy).
-- Pivô no centro da base no chão (y = 0), frente virada para -Z. Limite <= 150 peças.

local House = {}

export type Params = {
	Theme: string?,
}

type ThemeSpec = {
	wall: string,
	roof: string,
	trim: string,
	glow: string,
	stone: string,
	kind: string, -- "cottage" | "flat" | "dome" | "mushroom" | "stilts" | "candy"
	neonTrim: boolean?,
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

local THEMES: { [string]: ThemeSpec } = {
	sakura = {
		wall = "#FFF3E0",
		roof = "#FF6FB5",
		trim = "#6D4C41",
		glow = "#FFE082",
		stone = "#B8B2A6",
		kind = "cottage",
	},
	bamboo = {
		wall = "#E8F5E9",
		roof = "#2E7D32",
		trim = "#5D4037",
		glow = "#FFF59D",
		stone = "#9E988E",
		kind = "cottage",
	},
	volcano = {
		wall = "#4E342E",
		roof = "#212121",
		trim = "#BF360C",
		glow = "#FF6D00",
		stone = "#2B201E",
		kind = "flat",
		neonTrim = true,
	},
	neon = {
		wall = "#211340",
		roof = "#311B92",
		trim = "#00E5FF",
		glow = "#E040FB",
		stone = "#160B2E",
		kind = "flat",
		neonTrim = true,
	},
	coral = {
		wall = "#FFE8D6",
		roof = "#FF6F61",
		trim = "#FFFFFF",
		glow = "#80DEEA",
		stone = "#E8CA94",
		kind = "cottage",
	},
	ice = {
		wall = "#E3F6FF",
		roof = "#B3E5FC",
		trim = "#4FC3F7",
		glow = "#FFE082",
		stone = "#90CAF9",
		kind = "dome",
	},
	desert = {
		wall = "#F5DEB3",
		roof = "#E0B26F",
		trim = "#1E88E5",
		glow = "#FFCA28",
		stone = "#D7A95A",
		kind = "flat",
	},
	swamp = {
		wall = "#5D4037",
		roof = "#689F38",
		trim = "#3E2723",
		glow = "#B2FF59",
		stone = "#4E342E",
		kind = "stilts",
	},
	mushroom = {
		wall = "#FFF3E0",
		roof = "#E53935",
		trim = "#FFFFFF",
		glow = "#FFE082",
		stone = "#8D7B68",
		kind = "mushroom",
	},
	candy = {
		wall = "#C68642",
		roof = "#FF80AB",
		trim = "#FFFFFF",
		glow = "#FFF176",
		stone = "#F8BBD0",
		kind = "candy",
	},
	sky = {
		wall = "#FFFFFF",
		roof = "#FFC107",
		trim = "#64B5F6",
		glow = "#FFF59D",
		stone = "#E3F2FD",
		kind = "cottage",
	},
	abyss = {
		wall = "#1E2B4D",
		roof = "#1A237E",
		trim = "#00E5FF",
		glow = "#00E5FF",
		stone = "#0D1530",
		kind = "dome",
		neonTrim = true,
	},
	crystal = {
		wall = "#4A3B6B",
		roof = "#BA68C8",
		trim = "#EA80FC",
		glow = "#80D8FF",
		stone = "#2E2346",
		kind = "cottage",
		neonTrim = true,
	},
	cosmic = {
		wall = "#ECEFF1",
		roof = "#5E35B1",
		trim = "#FFD54F",
		glow = "#00E5FF",
		stone = "#281854",
		kind = "dome",
		neonTrim = true,
	},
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

function House.build(params: Params?): Model
	local themeId = if params and type(params.Theme) == "string" then string.lower(params.Theme) else "sakura"
	local theme = THEMES[themeId] or THEMES.sakura

	local wallCol = Color3.fromHex(theme.wall)
	local roofCol = Color3.fromHex(theme.roof)
	local roofDark = roofCol:Lerp(Color3.new(0, 0, 0), 0.16)
	local trimCol = Color3.fromHex(theme.trim)
	local glowCol = Color3.fromHex(theme.glow)
	local stoneCol = Color3.fromHex(theme.stone)
	local doorCol = Color3.fromHex("#4E342E")
	local trimMat: Enum.Material? = if theme.neonTrim then Enum.Material.Neon else nil

	local model = Instance.new("Model")
	model.Name = "House_" .. themeId

	local foundation = addPart(model, nil, {
		Name = "Foundation",
		Size = Vector3.new(16, 1.4, 14),
		CFrame = CFrame.new(0, 0.7, 0),
		Color = stoneCol,
		Collide = true,
	})
	model.PrimaryPart = foundation

	local function box(
		name: string,
		pos: Vector3,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		smooth: boolean?,
		collide: boolean?
	)
		addPart(model, foundation, {
			Name = name,
			Size = size,
			CFrame = CFrame.new(pos),
			Color = color,
			Material = mat,
			Smooth = smooth,
			Collide = collide,
		})
	end

	if theme.kind == "dome" then
		-- Arquétipo Cúpula (ice, abyss, cosmic)
		box("DomeRing1", Vector3.new(0, 3.2, 0), Vector3.new(13.6, 3.6, 13.6), wallCol, nil, false, true)
		box("DomeRing2", Vector3.new(0, 6.4, 0), Vector3.new(11.4, 2.8, 11.4), roofCol, nil, false, true)
		box("DomeRing3", Vector3.new(0, 8.9, 0), Vector3.new(8.4, 2.4, 8.4), wallCol, nil, false, true)
		box("DomeRing4", Vector3.new(0, 10.9, 0), Vector3.new(5.0, 1.8, 5.0), roofCol, nil, false, false)
		box(
			"DomeBeacon",
			Vector3.new(0, 12.6, 0),
			Vector3.new(2.4, 1.8, 2.4),
			glowCol,
			Enum.Material.Neon,
			true
		)
		box(
			"DomeBand",
			Vector3.new(0, 5.1, 0),
			Vector3.new(13.9, 0.8, 13.9),
			trimCol,
			trimMat,
			theme.neonTrim == true
		)
		-- Vestíbulo frontal (-Z)
		box("EntryHood", Vector3.new(0, 3.6, -7.2), Vector3.new(5.2, 4.6, 2.8), roofCol, nil, false, true)
		box("Door", Vector3.new(0, 3.2, -8.7), Vector3.new(3.0, 3.8, 0.4), trimCol, nil, true)
		for _, sx in { -1, 1 } do
			box(
				"Porthole",
				Vector3.new(sx * 4.2, 4.2, -6.9),
				Vector3.new(2.0, 2.0, 0.5),
				glowCol,
				Enum.Material.Neon,
				true
			)
			box(
				"SidePort",
				Vector3.new(sx * 6.9, 4.2, 0),
				Vector3.new(0.5, 2.0, 2.4),
				glowCol,
				Enum.Material.Neon,
				true
			)
		end
	elseif theme.kind == "mushroom" then
		-- Arquétipo Cogumelo (mushroom)
		box("Stem", Vector3.new(0, 5.2, 0), Vector3.new(10.0, 7.6, 10.0), wallCol, nil, false, true)
		box("Door", Vector3.new(0, 3.4, -5.2), Vector3.new(3.0, 4.2, 0.5), doorCol, nil, true)
		box("DoorFrame", Vector3.new(0, 5.6, -5.3), Vector3.new(3.8, 0.7, 0.8), trimCol, nil, false)
		box(
			"WinLeft",
			Vector3.new(-3.2, 5.8, -5.2),
			Vector3.new(1.8, 1.8, 0.5),
			glowCol,
			Enum.Material.Neon,
			true
		)
		box(
			"WinRight",
			Vector3.new(3.2, 5.8, -5.2),
			Vector3.new(1.8, 1.8, 0.5),
			glowCol,
			Enum.Material.Neon,
			true
		)
		box(
			"CapGills",
			Vector3.new(0, 9.4, 0),
			Vector3.new(14.0, 1.2, 14.0),
			Color3.fromHex("#FFE0B2"),
			nil,
			true
		)
		box("CapMain", Vector3.new(0, 11.4, 0), Vector3.new(17.2, 3.0, 17.2), roofCol, nil, false, true)
		box("CapMid", Vector3.new(0, 14.0, 0), Vector3.new(13.0, 2.4, 13.0), roofCol, nil, false, false)
		box("CapTop", Vector3.new(0, 16.0, 0), Vector3.new(8.2, 1.8, 8.2), roofDark, nil, false, false)
		for _, off in
			{
				Vector3.new(-5.5, 13.0, -4.5),
				Vector3.new(5.5, 13.0, -3.5),
				Vector3.new(-4.5, 13.0, 5.5),
				Vector3.new(4.5, 13.0, 4.5),
				Vector3.new(0, 15.3, -4.5),
				Vector3.new(-3.2, 15.3, 2.8),
			}
		do
			box("CapSpot", off, Vector3.new(2.2, 0.5, 2.2), trimCol, nil, true)
		end
	else
		-- Arquétipos com paredes retas: cottage, flat, stilts, candy
		local baseY = 1.4
		if theme.kind == "stilts" then
			baseY = 4.8
			for _, sx in { -6.5, 6.5 } do
				for _, sz in { -5.5, 5.5 } do
					box(
						"Stilt",
						Vector3.new(sx, 2.6, sz),
						Vector3.new(1.4, 4.6, 1.4),
						trimCol,
						nil,
						false,
						true
					)
				end
			end
			box(
				"StiltDeck",
				Vector3.new(0, 4.4, -0.8),
				Vector3.new(15.6, 0.9, 14.8),
				stoneCol,
				nil,
				false,
				true
			)
			box("PorchStep", Vector3.new(0, 2.4, -8.8), Vector3.new(4.4, 2.0, 2.4), trimCol, nil, false, true)
		end

		box("Walls", Vector3.new(0, baseY + 4.1, 0), Vector3.new(13.4, 8.2, 11.4), wallCol, nil, false, true)
		for _, sx in { -6.7, 6.7 } do
			for _, sz in { -5.7, 5.7 } do
				box(
					"CornerBeam",
					Vector3.new(sx, baseY + 4.1, sz),
					Vector3.new(1.1, 8.4, 1.1),
					trimCol,
					trimMat,
					theme.neonTrim == true
				)
			end
		end

		-- Porta frontal (-Z) + toldo + 2 janelas iluminadas + 2 janelas laterais
		box("Door", Vector3.new(0, baseY + 2.5, -5.85), Vector3.new(3.2, 5.0, 0.5), doorCol, nil, true)
		box("DoorAwning", Vector3.new(0, baseY + 5.5, -6.5), Vector3.new(4.8, 0.9, 1.8), roofCol, nil, false)
		box(
			"PorchLamp",
			Vector3.new(2.2, baseY + 4.5, -6.2),
			Vector3.new(0.8, 1.0, 0.8),
			glowCol,
			Enum.Material.Neon,
			true
		)
		for _, sx in { -4.2, 4.2 } do
			box(
				"FrontWindow",
				Vector3.new(sx, baseY + 4.4, -5.85),
				Vector3.new(2.4, 2.4, 0.45),
				glowCol,
				Enum.Material.Neon,
				true
			)
			box(
				"WinSill",
				Vector3.new(sx, baseY + 3.0, -6.1),
				Vector3.new(2.8, 0.5, 0.8),
				trimCol,
				nil,
				false
			)
		end
		for _, side in { -1, 1 } do
			box(
				"SideWindow",
				Vector3.new(side * 6.85, baseY + 4.4, 0),
				Vector3.new(0.45, 2.4, 3.0),
				glowCol,
				Enum.Material.Neon,
				true
			)
		end

		if theme.kind == "flat" then
			box(
				"FlatRoof",
				Vector3.new(0, baseY + 8.9, 0),
				Vector3.new(15.6, 1.6, 13.6),
				roofCol,
				nil,
				false,
				true
			)
			box(
				"RoofNeon",
				Vector3.new(0, baseY + 10.0, 0),
				Vector3.new(15.9, 0.7, 13.9),
				trimCol,
				trimMat,
				theme.neonTrim == true
			)
			box(
				"RoofPenthouse",
				Vector3.new(0, baseY + 11.4, 1.0),
				Vector3.new(8.6, 2.2, 7.6),
				roofDark,
				nil,
				false
			)
			box(
				"RoofBeacon",
				Vector3.new(0, baseY + 13.4, 1.0),
				Vector3.new(1.6, 2.2, 1.6),
				glowCol,
				Enum.Material.Neon,
				true
			)
		elseif theme.kind == "candy" then
			-- Telhado coberto de glacê branco e confeitos
			box(
				"RoofFrost1",
				Vector3.new(0, baseY + 9.2, 0),
				Vector3.new(16.6, 2.2, 14.4),
				roofCol,
				nil,
				false,
				true
			)
			box(
				"RoofFrost2",
				Vector3.new(0, baseY + 11.4, 0),
				Vector3.new(12.6, 2.2, 10.8),
				trimCol,
				nil,
				false,
				false
			)
			box(
				"RoofFrost3",
				Vector3.new(0, baseY + 13.4, 0),
				Vector3.new(8.2, 1.8, 7.2),
				roofCol,
				nil,
				false,
				false
			)
			box(
				"GumdropTop",
				Vector3.new(0, baseY + 15.2, 0),
				Vector3.new(3.0, 2.0, 3.0),
				glowCol,
				Enum.Material.Neon,
				true
			)
			for _, dx in { -6.0, -2.0, 2.0, 6.0 } do
				box(
					"IcingDrip",
					Vector3.new(dx, baseY + 7.9, -7.2),
					Vector3.new(1.4, 1.4, 0.6),
					trimCol,
					nil,
					true
				)
			end
		else
			-- Telhado em degraus estilo chalé (cottage e stilts) + chaminé
			box(
				"Roof1",
				Vector3.new(0, baseY + 9.2, 0),
				Vector3.new(16.6, 2.2, 14.6),
				roofCol,
				nil,
				false,
				true
			)
			box(
				"Roof2",
				Vector3.new(0, baseY + 11.4, 0),
				Vector3.new(12.8, 2.2, 11.2),
				roofDark,
				nil,
				false,
				false
			)
			box(
				"Roof3",
				Vector3.new(0, baseY + 13.4, 0),
				Vector3.new(8.8, 1.8, 7.8),
				roofCol,
				nil,
				false,
				false
			)
			box(
				"RoofRidge",
				Vector3.new(0, baseY + 14.7, 0),
				Vector3.new(9.2, 0.8, 1.4),
				trimCol,
				trimMat,
				theme.neonTrim == true
			)
			box(
				"Chimney",
				Vector3.new(4.2, baseY + 13.2, 2.6),
				Vector3.new(2.4, 5.2, 2.4),
				stoneCol,
				nil,
				false
			)
		end
	end

	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return House
