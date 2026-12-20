--!strict
-- Canto de Treinamento 3D na frente do cercado (estilo LEGO/voxel), com 14 temas exclusivos
-- correspondendo aos 14 níveis de Shared.Training (do Nv. 1 Pântano Sujo até o Nv. 13 Lago Cósmico
-- e Nv. 14 Paraíso Celestial Dourado).
-- Inclui peças nomeadas animadas em tempo real pelo cliente em Visual/TrainingPondVFX.luau
-- (ondas/correnteza da água em todos os 14 níveis + monumentos e partículas exclusivas de cada tema).
--
-- Peças obrigatórias (verificadas pelo MapService / TrainingService / TrainingController):
--   "TrainPad" (Collide = true, PrimaryPart), "FishPoint" (invisível no centro da água), "PondSign" (face -Z lisa).

local TrainingPond = {}

type BlockSpec = {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	SmoothTop: boolean?,
	Transparency: number?,
	Collide: boolean?,
	LightColor: Color3?,
	LightRange: number?,
	LightBrightness: number?,
}

type ThemeSpec = {
	kind: string,
	water: Color3,
	waterHi: Color3,
	neonWater: boolean,
	rim: Color3,
	rimDark: Color3,
	pad: Color3,
	padTrim: Color3,
	sign: Color3,
	signFrame: Color3,
	path: Color3,
	accent: Color3,
}

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

local THEMES: { ThemeSpec } = {
	-- Nv. 1: Pântano Sujo
	{
		kind = "swamp",
		water = hex("#5A6B32"),
		waterHi = hex("#8FA354"),
		neonWater = false,
		rim = hex("#5D4A3A"),
		rimDark = hex("#423328"),
		pad = hex("#7D5A3C"),
		padTrim = hex("#543B26"),
		sign = hex("#594230"),
		signFrame = hex("#3D2B1F"),
		path = hex("#8C7A63"),
		accent = hex("#B2FF59"),
	},
	-- Nv. 2: Riacho de Pedra
	{
		kind = "creek",
		water = hex("#4EA38A"),
		waterHi = hex("#8BE2C8"),
		neonWater = false,
		rim = hex("#8A857C"),
		rimDark = hex("#6B665E"),
		pad = hex("#A0754F"),
		padTrim = hex("#6E4C30"),
		sign = hex("#6D4C41"),
		signFrame = hex("#A1887F"),
		path = hex("#B5AE9E"),
		accent = hex("#FFE082"),
	},
	-- Nv. 3: Lago Sakura
	{
		kind = "sakura",
		water = hex("#4CC6F0"),
		waterHi = hex("#B3ECFF"),
		neonWater = false,
		rim = hex("#E6DCCB"),
		rimDark = hex("#C8B9A3"),
		pad = hex("#C94B4B"),
		padTrim = hex("#7A2323"),
		sign = hex("#5D4037"),
		signFrame = hex("#E53935"),
		path = hex("#EDE3D5"),
		accent = hex("#FF8FC0"),
	},
	-- Nv. 4: Fonte de Bambu
	{
		kind = "bamboo",
		water = hex("#1FB5A3"),
		waterHi = hex("#74EDE0"),
		neonWater = false,
		rim = hex("#6D7A6E"),
		rimDark = hex("#4D594E"),
		pad = hex("#8BC34A"),
		padTrim = hex("#558B2F"),
		sign = hex("#4E342E"),
		signFrame = hex("#66BB6A"),
		path = hex("#B8C4A8"),
		accent = hex("#81C784"),
	},
	-- Nv. 5: Praia de Corais
	{
		kind = "coral",
		water = hex("#1DB8D4"),
		waterHi = hex("#8EF2FC"),
		neonWater = false,
		rim = hex("#F2D08A"),
		rimDark = hex("#D4AC62"),
		pad = hex("#F5EFE0"),
		padTrim = hex("#C9B898"),
		sign = hex("#D96B52"),
		signFrame = hex("#FFF3E0"),
		path = hex("#F7DFAB"),
		accent = hex("#FF8A80"),
	},
	-- Nv. 6: Oásis Dourado
	{
		kind = "desert",
		water = hex("#24A8BA"),
		waterHi = hex("#85ECF5"),
		neonWater = false,
		rim = hex("#DFB062"),
		rimDark = hex("#B88437"),
		pad = hex("#C9964B"),
		padTrim = hex("#8A5E22"),
		sign = hex("#8D5B2B"),
		signFrame = hex("#FFD54F"),
		path = hex("#EBD09B"),
		accent = hex("#FFD54F"),
	},
	-- Nv. 7: Lagoa Cogumelo
	{
		kind = "mushroom",
		water = hex("#9E3372"),
		waterHi = hex("#EB8BC0"),
		neonWater = false,
		rim = hex("#6B4280"),
		rimDark = hex("#4A2B5C"),
		pad = hex("#E8D5B7"),
		padTrim = hex("#C2A681"),
		sign = hex("#5C2B4E"),
		signFrame = hex("#EF5350"),
		path = hex("#8C629E"),
		accent = hex("#FFEB3B"),
	},
	-- Nv. 8: Fonte Doce
	{
		kind = "candy",
		water = hex("#FF6FB5"),
		waterHi = hex("#FFC2E2"),
		neonWater = false,
		rim = hex("#D99B66"),
		rimDark = hex("#B57845"),
		pad = hex("#FFF5FA"),
		padTrim = hex("#FF80AB"),
		sign = hex("#EC407A"),
		signFrame = hex("#FFFFFF"),
		path = hex("#FFD1E6"),
		accent = hex("#FFEB3B"),
	},
	-- Nv. 9: Termas Vulcânicas
	{
		kind = "volcano",
		water = hex("#E64A19"),
		waterHi = hex("#FFB300"),
		neonWater = true,
		rim = hex("#362B2B"),
		rimDark = hex("#1F1818"),
		pad = hex("#4E3835"),
		padTrim = hex("#FF6D00"),
		sign = hex("#2B1B1A"),
		signFrame = hex("#FF6D00"),
		path = hex("#423535"),
		accent = hex("#FF6D00"),
	},
	-- Nv. 10: Poço Glacial
	{
		kind = "ice",
		water = hex("#228BE6"),
		waterHi = hex("#B8EAFF"),
		neonWater = false,
		rim = hex("#DDF2FF"),
		rimDark = hex("#99D2F5"),
		pad = hex("#B3E5FC"),
		padTrim = hex("#4FC3F7"),
		sign = hex("#1E5B8A"),
		signFrame = hex("#E1F5FE"),
		path = hex("#CBEAFF"),
		accent = hex("#4FC3F7"),
	},
	-- Nv. 11: Fonte Neon Cyber
	{
		kind = "neon",
		water = hex("#5B2BD6"),
		waterHi = hex("#00E5FF"),
		neonWater = true,
		rim = hex("#1E163D"),
		rimDark = hex("#120C29"),
		pad = hex("#251D47"),
		padTrim = hex("#00E5FF"),
		sign = hex("#150F2E"),
		signFrame = hex("#E040FB"),
		path = hex("#2A1F52"),
		accent = hex("#00E5FF"),
	},
	-- Nv. 12: Santuário Abissal
	{
		kind = "abyss",
		water = hex("#0F2366"),
		waterHi = hex("#00E5FF"),
		neonWater = true,
		rim = hex("#1E3152"),
		rimDark = hex("#101C33"),
		pad = hex("#243C63"),
		padTrim = hex("#00E5FF"),
		sign = hex("#0F1B38"),
		signFrame = hex("#00E5FF"),
		path = hex("#1D2F52"),
		accent = hex("#00E5FF"),
	},
	-- Nv. 13 (Penúltimo): Lago Cósmico
	{
		kind = "cosmic",
		water = hex("#1F0C4D"),
		waterHi = hex("#B388FF"),
		neonWater = true,
		rim = hex("#2D1D5E"),
		rimDark = hex("#190F38"),
		pad = hex("#362370"),
		padTrim = hex("#FFD54F"),
		sign = hex("#180D3B"),
		signFrame = hex("#B388FF"),
		path = hex("#2A1B59"),
		accent = hex("#B388FF"),
	},
	-- Nv. 14 (Máximo): Paraíso Celestial Dourado
	{
		kind = "celestial",
		water = hex("#38BDF8"),
		waterHi = hex("#FFE57F"),
		neonWater = true,
		rim = hex("#FFF8EB"),
		rimDark = hex("#E6D5B8"),
		pad = hex("#FFFDF7"),
		padTrim = hex("#FFC400"),
		sign = hex("#FFF3D1"),
		signFrame = hex("#FFC400"),
		path = hex("#FFF7E0"),
		accent = hex("#FFD54F"),
	},
}

local function makePart(parent: Model, root: BasePart?, spec: BlockSpec): Part
	local part = Instance.new("Part")
	part.Name = spec.Name
	part.Size = spec.Size
	part.CFrame = spec.CFrame
	part.Color = spec.Color
	part.Transparency = spec.Transparency or 0
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true

	local mat = spec.Material or Enum.Material.Plastic
	part.Material = mat
	if mat == Enum.Material.Plastic and not spec.SmoothTop and (spec.Transparency or 0) == 0 then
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

	if spec.LightColor then
		local light = Instance.new("PointLight")
		light.Color = spec.LightColor
		light.Range = spec.LightRange or 12
		light.Brightness = spec.LightBrightness or 1.1
		light.Parent = part
	end

	part.Parent = parent
	if root and part ~= root then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	return part
end

local function box(
	model: Model,
	root: BasePart,
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	collide: boolean?,
	neon: boolean?
): Part
	return makePart(model, root, {
		Name = name,
		Size = Vector3.new(sx, sy, sz),
		CFrame = CFrame.new(x, y, z),
		Color = color,
		Material = if neon then Enum.Material.Neon else Enum.Material.Plastic,
		Collide = collide,
	})
end

local function buildThemeDecor(model: Model, root: BasePart, theme: ThemeSpec)
	local lx, lz = -13.8, 3.0
	local bx, bz = 16.0, 3.2
	local k = theme.kind

	if k == "swamp" then
		-- Poça de lama, tronco caído com musgo, balde velho, taboas e bolhas neon subindo
		box(model, root, "MudPuddle", lx + 1.0, 0.64, lz + 0.4, 6.2, 0.14, 3.8, hex("#4F5D2A"))
		box(model, root, "DeadLog", lx - 2.5, 1.15, lz + 0.6, 4.8, 1.2, 1.3, hex("#5C4033"), true)
		box(model, root, "LogMoss", lx - 3.6, 1.85, lz + 0.6, 1.4, 0.38, 1.0, hex("#6B8E23"))
		box(model, root, "BaitBucket", lx + 3.8, 1.2, lz - 1.4, 1.3, 1.4, 1.3, hex("#8D5B3E"), true)
		box(model, root, "BucketMud", lx + 3.8, 1.95, lz - 1.4, 1.0, 0.18, 1.0, hex("#4F5D2A"))
		local reeds = {
			{ 21.3, 6.5 },
			{ 20.5, 6.8 },
			{ lx + 4.3, lz + 2.1 },
			{ lx + 3.5, lz + 2.4 },
		}
		for i, r in reeds do
			box(model, root, "ReedStalk" .. i, r[1], 1.85, r[2], 0.3, 2.5, 0.3, hex("#558B2F"))
			box(model, root, "ReedTip" .. i, r[1], 2.85, r[2], 0.48, 0.85, 0.48, hex("#5D4037"))
		end
		local bubbles = {
			{ lx + 0.2, 0.78, lz + 0.3 },
			{ lx + 1.8, 0.78, lz + 1.1 },
			{ bx - 1.5, 1.02, bz - 1.0 },
			{ bx + 1.6, 1.02, bz + 1.1 },
		}
		for i, b in bubbles do
			box(
				model,
				root,
				"SwampBubble" .. i,
				b[1],
				b[2],
				b[3],
				0.42,
				0.42,
				0.42,
				hex("#B2FF59"),
				false,
				true
			)
		end
	elseif k == "creek" then
		-- Pedras musgosas, caixote de pesca com boia quicando e lanterna de pedra acesa
		box(model, root, "CreekBoulder", lx - 2.5, 1.4, lz + 1.0, 3.2, 1.8, 2.6, hex("#7E7A72"), true)
		box(model, root, "MossPatch", lx - 2.3, 2.35, lz + 1.0, 2.0, 0.2, 1.6, hex("#66BB6A"))
		box(model, root, "FishCrate", lx + 2.4, 1.5, lz - 0.6, 2.2, 2.0, 2.2, hex("#A0754F"), true)
		box(model, root, "CrateFloat", lx + 2.4, 2.75, lz - 0.6, 1.0, 0.55, 1.0, hex("#FF9800"))
		box(model, root, "LanternPost", lx - 0.2, 1.95, lz - 1.4, 0.9, 2.7, 0.9, hex("#8E8A82"), true)
		makePart(model, root, {
			Name = "LanternGlow",
			Size = Vector3.new(1.2, 1.1, 1.2),
			CFrame = CFrame.new(lx - 0.2, 3.75, lz - 1.4),
			Color = hex("#FFE082"),
			Material = Enum.Material.Neon,
			LightColor = hex("#FFE082"),
			LightRange = 12,
			LightBrightness = 0.9,
		})
		box(model, root, "LanternCap", lx - 0.2, 4.55, lz - 1.4, 1.9, 0.5, 1.9, hex("#6B665E"))
		box(model, root, "PondRock", 20.8, 1.2, 6.4, 2.2, 1.3, 1.8, hex("#8A857C"), true)
	elseif k == "sakura" then
		-- Mini Portal Torii à esquerda + cerejeira voxel + pétalas caindo e boiando
		box(model, root, "ToriiLeft", lx - 2.6, 2.85, lz - 0.6, 0.85, 4.7, 0.85, hex("#E53935"), true)
		box(model, root, "ToriiRight", lx + 1.8, 2.85, lz - 0.6, 0.85, 4.7, 0.85, hex("#E53935"), true)
		box(model, root, "ToriiBeamLow", lx - 0.4, 4.2, lz - 0.6, 5.4, 0.55, 0.75, hex("#E53935"))
		box(model, root, "ToriiBeamTop", lx - 0.4, 5.15, lz - 0.6, 6.4, 0.75, 1.0, hex("#E53935"))
		box(model, root, "ToriiCap", lx - 0.4, 5.7, lz - 0.6, 7.0, 0.45, 1.2, hex("#212121"))
		box(model, root, "SakuraTrunk", 20.8, 2.75, 6.7, 1.1, 4.2, 1.1, hex("#6D4C41"), true)
		box(model, root, "SakuraCanopyLow", 20.8, 5.35, 6.7, 4.4, 2.1, 3.6, hex("#FF9EC7"))
		box(model, root, "SakuraCanopyTop", 20.8, 6.75, 6.7, 2.8, 1.2, 2.4, hex("#FFD1E6"))
		box(model, root, "Petal1", 14.0, 1.02, 4.8, 0.65, 0.1, 0.65, hex("#FFB3D9"))
		box(model, root, "Petal2", 18.2, 1.02, 1.7, 0.55, 0.1, 0.55, hex("#FFD1E6"))
		for i = 1, 3 do
			box(model, root, "FallPetal" .. i, 20.2, 5.2, 6.2, 0.45, 0.12, 0.45, hex("#FFB3D9"))
		end
	elseif k == "bamboo" then
		-- Moita de bambus + mini pagode zen + vitória-régia e lótus boiando/girando
		local stalks = {
			{ -4.2, 1.4, 6.0 },
			{ -2.8, 2.0, 7.2 },
			{ -3.5, 0.1, 5.0 },
			{ 3.5, 1.7, 6.4 },
		}
		for i, st in stalks do
			box(
				model,
				root,
				"Bamboo" .. i,
				lx + st[1],
				st[3] / 2 + 0.5,
				lz + st[2],
				0.65,
				st[3],
				0.65,
				hex("#66BB6A"),
				true
			)
			box(
				model,
				root,
				"BambooLeaf" .. i,
				lx + st[1],
				st[3] + 0.5,
				lz + st[2],
				2.0,
				0.6,
				1.2,
				hex("#8BC34A")
			)
		end
		box(model, root, "ZenBase", lx + 0.2, 1.55, lz - 0.3, 3.2, 1.9, 3.2, hex("#4E5B4F"), true)
		box(model, root, "ZenRoof1", lx + 0.2, 3.05, lz - 0.3, 4.2, 0.9, 4.2, hex("#2E7D32"))
		box(model, root, "ZenRoof2", lx + 0.2, 4.0, lz - 0.3, 2.6, 0.8, 2.6, hex("#43A047"))
		box(model, root, "LilyPad", 14.0, 1.02, 4.8, 1.5, 0.14, 1.5, hex("#4CAF50"))
		box(model, root, "LotusFlower", 14.0, 1.26, 4.8, 0.65, 0.38, 0.65, hex("#FF80AB"))
	elseif k == "coral" then
		-- Concha gigante com pérola levitando/girando + recife de corais coloridos
		box(model, root, "ClamBottom", lx, 1.45, lz + 0.4, 4.8, 1.7, 3.4, hex("#FF8A80"), true)
		box(model, root, "ClamLid", lx, 3.05, lz + 1.5, 4.6, 2.1, 0.8, hex("#FF6F61"), true)
		makePart(model, root, {
			Name = "GiantPearl",
			Size = Vector3.new(1.5, 1.5, 1.5),
			CFrame = CFrame.new(lx, 2.95, lz + 0.2),
			Color = hex("#FFFFFF"),
			Material = Enum.Material.Neon,
			LightColor = hex("#FFF3E0"),
			LightRange = 12,
			LightBrightness = 1.0,
		})
		box(model, root, "CoralGold", lx - 4.0, 1.95, lz - 0.5, 1.4, 2.9, 1.4, hex("#FFD54F"), true)
		box(model, root, "CoralPurple", lx + 4.0, 2.15, lz - 0.7, 1.4, 3.1, 1.4, hex("#CE93D8"), true)
		box(model, root, "PondCoralRed", 21.0, 2.05, 6.4, 1.6, 2.5, 1.6, hex("#FF5252"))
		box(model, root, "PondCoralYellow", 20.0, 1.75, 6.9, 1.2, 1.8, 1.2, hex("#FFD54F"))
	elseif k == "desert" then
		-- Mini pirâmide em degraus com ponta dourada levitando + palmeira do oásis
		box(model, root, "PyrStep1", lx - 1.0, 1.25, lz + 0.4, 5.2, 1.5, 5.2, hex("#DCA24E"), true)
		box(model, root, "PyrStep2", lx - 1.0, 2.65, lz + 0.4, 3.6, 1.3, 3.6, hex("#E8B866"), true)
		box(model, root, "PyrStep3", lx - 1.0, 3.95, lz + 0.4, 2.0, 1.3, 2.0, hex("#F5CA7A"))
		makePart(model, root, {
			Name = "PyrCapstone",
			Size = Vector3.new(1.15, 1.15, 1.15),
			CFrame = CFrame.new(lx - 1.0, 5.35, lz + 0.4),
			Color = hex("#FFD54F"),
			Material = Enum.Material.Neon,
			LightColor = hex("#FFD54F"),
			LightRange = 12,
			LightBrightness = 1.0,
		})
		box(model, root, "DesertUrn", lx + 3.6, 1.35, lz - 0.6, 1.3, 1.6, 1.3, hex("#C98A32"), true)
		box(model, root, "PalmTrunk", 20.8, 2.95, 6.7, 1.0, 4.7, 1.0, hex("#8D6E63"), true)
		box(model, root, "PalmLeavesX", 20.8, 5.55, 6.7, 4.6, 0.9, 1.4, hex("#43A047"))
		box(model, root, "PalmLeavesZ", 20.8, 5.55, 6.7, 1.4, 0.9, 4.6, hex("#66BB6A"))
	elseif k == "mushroom" then
		-- Cogumelo gigante vermelho + cogumelo neon + 4 esporos subindo em espiral
		box(model, root, "ShroomStem", lx - 1.0, 2.15, lz + 0.4, 2.2, 3.1, 2.2, hex("#FFF3E0"), true)
		box(model, root, "ShroomCap1", lx - 1.0, 4.35, lz + 0.4, 6.0, 1.6, 5.6, hex("#E53935"), true)
		box(model, root, "ShroomCap2", lx - 1.0, 5.55, lz + 0.4, 3.8, 1.0, 3.4, hex("#E53935"))
		box(model, root, "ShroomSpot1", lx - 2.6, 5.2, lz - 0.8, 1.0, 0.25, 1.0, hex("#FFFFFF"))
		box(model, root, "ShroomSpot2", lx + 0.9, 5.2, lz + 1.2, 1.0, 0.25, 1.0, hex("#FFFFFF"))
		box(model, root, "GlowStem", lx + 3.6, 1.55, lz - 0.9, 1.0, 1.8, 1.0, hex("#E1BEE7"), true)
		makePart(model, root, {
			Name = "GlowCap",
			Size = Vector3.new(2.6, 0.9, 2.6),
			CFrame = CFrame.new(lx + 3.6, 2.75, lz - 0.9),
			Color = hex("#EA80FC"),
			Material = Enum.Material.Neon,
			LightColor = hex("#EA80FC"),
			LightRange = 13,
			LightBrightness = 1.1,
		})
		for i = 1, 4 do
			box(
				model,
				root,
				"Spore" .. i,
				lx - 1.0,
				2.0,
				lz + 0.4,
				0.36,
				0.36,
				0.36,
				hex("#FFEB3B"),
				false,
				true
			)
		end
	elseif k == "candy" then
		-- Arco doce listrado com estrela flutuante + pirulito gigante girando
		box(model, root, "CandyPillarL", lx - 3.6, 2.75, lz, 1.2, 4.5, 1.2, hex("#FFFFFF"), true)
		box(model, root, "CandyPillarR", lx + 3.6, 2.75, lz, 1.2, 4.5, 1.2, hex("#FFFFFF"), true)
		box(model, root, "CandyBandL", lx - 3.6, 2.75, lz, 1.32, 1.2, 1.32, hex("#FF4081"))
		box(model, root, "CandyBandR", lx + 3.6, 2.75, lz, 1.32, 1.2, 1.32, hex("#40C4FF"))
		box(model, root, "CandyArch", lx, 5.35, lz, 8.8, 1.2, 1.4, hex("#FF80AB"))
		box(model, root, "CandyCrest", lx, 6.35, lz, 5.0, 0.68, 1.0, hex("#FFEB3B"), false, true)
		box(model, root, "LollipopStick", 21.0, 2.35, 6.7, 0.5, 3.3, 0.5, hex("#FFFFFF"), true)
		box(model, root, "LollipopHead", 21.0, 4.55, 6.7, 2.2, 2.2, 0.7, hex("#FF4081"))
		box(model, root, "LollipopSwirl", 21.0, 4.55, 6.7, 1.1, 1.1, 0.85, hex("#FFFFFF"))
	elseif k == "volcano" then
		-- Mini vulcão em degraus + 3 nuvens de fumaça subindo + 3 brasas neon
		box(model, root, "VolcStep1", lx, 1.35, lz + 0.4, 7.6, 1.8, 6.0, hex("#261C1D"), true)
		box(model, root, "VolcStep2", lx, 2.95, lz + 0.4, 5.4, 1.6, 4.4, hex("#362426"), true)
		box(model, root, "VolcStep3", lx, 4.45, lz + 0.4, 3.4, 1.4, 2.8, hex("#261C1D"))
		makePart(model, root, {
			Name = "VolcCrater",
			Size = Vector3.new(2.2, 0.5, 1.8),
			CFrame = CFrame.new(lx, 5.25, lz + 0.4),
			Color = hex("#FF6D00"),
			Material = Enum.Material.Neon,
			LightColor = hex("#FF6D00"),
			LightRange = 16,
			LightBrightness = 1.4,
		})
		for i = 1, 3 do
			box(
				model,
				root,
				"VolcSmoke" .. i,
				lx,
				6.0 + (i - 1) * 1.1,
				lz + 0.4,
				1.35,
				1.0,
				1.35,
				hex("#9E9E9E")
			)
			box(
				model,
				root,
				"VolcEmber" .. i,
				lx,
				5.6,
				lz + 0.4,
				0.34,
				0.34,
				0.34,
				hex("#FFAB00"),
				false,
				true
			)
		end
	elseif k == "ice" then
		-- Arco de gelo cristalino com cristal girando + pinheiro nevado + flocos caindo
		box(model, root, "IcePillarL", lx - 3.4, 2.85, lz, 1.4, 4.7, 1.4, hex("#81D4FA"), true)
		box(model, root, "IcePillarR", lx + 3.4, 2.85, lz, 1.4, 4.7, 1.4, hex("#81D4FA"), true)
		box(model, root, "IceArch", lx, 5.55, lz, 8.6, 1.1, 1.6, hex("#E1F5FE"))
		makePart(model, root, {
			Name = "IceCrystal",
			Size = Vector3.new(1.4, 1.8, 1.4),
			CFrame = CFrame.new(lx, 7.0, lz),
			Color = hex("#4FC3F7"),
			Material = Enum.Material.Neon,
			LightColor = hex("#80D8FF"),
			LightRange = 14,
			LightBrightness = 1.1,
		})
		box(model, root, "PineTrunk", 20.8, 1.95, 6.7, 1.0, 2.6, 1.0, hex("#5D4037"), true)
		box(model, root, "PineLayer1", 20.8, 3.65, 6.7, 3.4, 1.4, 3.4, hex("#2E7D32"))
		box(model, root, "PineLayer2", 20.8, 4.75, 6.7, 2.4, 1.2, 2.4, hex("#FFFFFF"))
		box(model, root, "PineTop", 20.8, 5.75, 6.7, 1.4, 1.0, 1.4, hex("#E1F5FE"))
		for i = 1, 4 do
			box(
				model,
				root,
				"SnowFlake" .. i,
				lx - 3.0 + (i - 1) * 2.0,
				5.8,
				lz,
				0.32,
				0.32,
				0.32,
				hex("#FFFFFF"),
				false,
				true
			)
		end
	elseif k == "neon" then
		-- Nv. 11: Totem cyber + CUBO HOLOGRÁFICO girando/flutuando + 2 cubinhos ciano orbitando!
		box(model, root, "CyberPillarL", lx - 3.6, 3.05, lz, 1.3, 5.3, 1.3, hex("#171033"), true)
		box(model, root, "CyberPillarR", lx + 3.6, 3.05, lz, 1.3, 5.3, 1.3, hex("#171033"), true)
		box(model, root, "CyberLedL", lx - 3.6, 3.05, lz - 0.7, 0.35, 4.7, 0.18, hex("#00E5FF"), false, true)
		box(model, root, "CyberLedR", lx + 3.6, 3.05, lz - 0.7, 0.35, 4.7, 0.18, hex("#E040FB"), false, true)
		box(model, root, "CyberTop", lx, 5.85, lz, 8.8, 0.9, 1.5, hex("#171033"))
		box(model, root, "CyberTopLed", lx, 5.85, lz - 0.78, 8.2, 0.35, 0.18, hex("#00E5FF"), false, true)
		makePart(model, root, {
			Name = "HoloCube",
			Size = Vector3.new(1.85, 1.85, 1.85),
			CFrame = CFrame.new(lx, 3.4, lz) * CFrame.Angles(math.rad(35), math.rad(45), math.rad(25)),
			Color = hex("#E040FB"),
			Material = Enum.Material.Neon,
			LightColor = hex("#E040FB"),
			LightRange = 16,
			LightBrightness = 1.4,
		})
		box(model, root, "HoloOrb1", lx + 2.2, 3.4, lz, 0.48, 0.48, 0.48, hex("#00E5FF"), false, true)
		box(model, root, "HoloOrb2", lx - 2.2, 3.4, lz, 0.48, 0.48, 0.48, hex("#00E5FF"), false, true)
	elseif k == "abyss" then
		-- Pilares de Atlântida + Tridente luminoso flutuando e girando!
		for i, ox in { -4.0, 4.0 } do
			box(model, root, "AbyssPillar" .. i, lx + ox, 2.75, lz + 0.4, 1.5, 4.7, 1.5, hex("#1E3A5F"), true)
			box(
				model,
				root,
				"AbyssCap" .. i,
				lx + ox,
				5.35,
				lz + 0.4,
				2.0,
				0.6,
				2.0,
				hex("#00E5FF"),
				false,
				true
			)
		end
		makePart(model, root, {
			Name = "TridentShaft",
			Size = Vector3.new(0.55, 5.0, 0.55),
			CFrame = CFrame.new(lx, 3.8, lz + 0.4),
			Color = hex("#00E5FF"),
			Material = Enum.Material.Neon,
			LightColor = hex("#00E5FF"),
			LightRange = 16,
			LightBrightness = 1.3,
		})
		box(model, root, "TridentBar", lx, 5.4, lz + 0.4, 2.8, 0.48, 0.48, hex("#00E5FF"), false, true)
		box(
			model,
			root,
			"TridentProngL",
			lx - 1.2,
			6.2,
			lz + 0.4,
			0.45,
			1.6,
			0.45,
			hex("#00E5FF"),
			false,
			true
		)
		box(
			model,
			root,
			"TridentProngR",
			lx + 1.2,
			6.2,
			lz + 0.4,
			0.45,
			1.6,
			0.45,
			hex("#00E5FF"),
			false,
			true
		)
		box(model, root, "TridentTip", lx, 6.4, lz + 0.4, 0.5, 2.0, 0.5, hex("#E0F7FA"), false, true)
	elseif k == "cosmic" then
		-- Nv. 13 (Penúltimo): Pilares lunares + Planeta com anéis girando + Orbes lunares + Cristais!
		for i, ox in { -4.4, 4.4 } do
			box(model, root, "LunarPillar" .. i, lx + ox, 2.75, lz + 0.5, 1.4, 4.7, 1.4, hex("#241452"), true)
			box(
				model,
				root,
				"LunarRing" .. i,
				lx + ox,
				5.4,
				lz + 0.5,
				1.8,
				0.5,
				1.8,
				hex("#FFD54F"),
				false,
				true
			)
			box(
				model,
				root,
				"LunarOrb" .. i,
				lx + ox,
				6.3,
				lz + 0.5,
				0.9,
				1.1,
				0.9,
				hex("#00E5FF"),
				false,
				true
			)
		end
		local planetCF = CFrame.new(lx, 4.2, lz + 0.2)
			* CFrame.Angles(math.rad(18), math.rad(28), math.rad(14))
		makePart(model, root, {
			Name = "CosmicPlanet",
			Size = Vector3.new(2.6, 2.6, 2.6),
			CFrame = planetCF,
			Color = hex("#7C4DFF"),
			Material = Enum.Material.Neon,
			LightColor = hex("#B388FF"),
			LightRange = 18,
			LightBrightness = 1.5,
		})
		makePart(model, root, {
			Name = "PlanetRing",
			Size = Vector3.new(5.4, 0.28, 5.4),
			CFrame = planetCF,
			Color = hex("#FFD54F"),
			Material = Enum.Material.Neon,
		})
		box(model, root, "CosmicCrystal1", 21.2, 2.55, 6.7, 1.1, 3.1, 1.1, hex("#EA80FC"), false, true)
		box(model, root, "CosmicCrystal2", 20.2, 1.95, 7.1, 0.8, 1.9, 0.8, hex("#00E5FF"), false, true)
	elseif k == "celestial" then
		-- Nv. 14 (Máximo): Colunas divinas + Arco Celestial + Halo girando + Nuvens flutuando!
		for i, ox in { -4.4, 4.4 } do
			box(
				model,
				root,
				"CelestialBase" .. i,
				lx + ox,
				0.95,
				lz + 0.4,
				2.1,
				0.7,
				2.1,
				hex("#FFC400"),
				true
			)
			box(model, root, "CelestialCol" .. i, lx + ox, 3.1, lz + 0.4, 1.6, 5.2, 1.6, hex("#FFFDF7"), true)
			box(
				model,
				root,
				"CelestialCap" .. i,
				lx + ox,
				5.85,
				lz + 0.4,
				2.1,
				0.7,
				2.1,
				hex("#FFC400"),
				false,
				true
			)
		end
		box(model, root, "CelestialArch", lx, 6.55, lz + 0.4, 10.6, 0.8, 1.8, hex("#FFFDF7"))
		box(model, root, "CelestialCrown", lx, 7.15, lz + 0.4, 7.0, 0.55, 1.2, hex("#FFD54F"), false, true)
		makePart(model, root, {
			Name = "CelestialHalo",
			Size = Vector3.new(2.0, 2.0, 2.0),
			CFrame = CFrame.new(lx, 3.9, lz + 0.4) * CFrame.Angles(math.rad(35), math.rad(45), math.rad(35)),
			Color = hex("#FFE57F"),
			Material = Enum.Material.Neon,
			LightColor = hex("#FFE57F"),
			LightRange = 18,
			LightBrightness = 1.6,
		})
		box(model, root, "CloudLow", 20.8, 1.65, 6.7, 3.2, 1.2, 2.2, hex("#FFFFFF"))
		box(model, root, "CloudTop", 20.8, 2.45, 6.7, 2.0, 0.9, 1.6, hex("#FFF8E1"))
	end
end

function TrainingPond.build(params: { [string]: any }?): Model
	local opts = params or {}
	local level = math.clamp(math.floor(tonumber(opts.Level) or 1), 1, #THEMES)
	local theme = THEMES[level]

	local model = Instance.new("Model")
	model.Name = "TrainingPond"

	-- 1) TrainPad obrigatório (PrimaryPart com PivotOffset levando o pivô para (0, 0, 0))
	local px, pz = 7.4, 3.2
	local pad = makePart(model, nil, {
		Name = "TrainPad",
		Size = Vector3.new(5.0, 0.64, 5.8),
		CFrame = CFrame.new(px, 0.32, pz),
		Color = theme.pad,
		Collide = true,
	})
	pad.PivotOffset = CFrame.new(-px, -0.32, -pz)
	model.PrimaryPart = pad

	box(model, pad, "PadCurbFront", px + 2.3, 0.52, pz, 0.5, 0.5, 6.0, theme.padTrim, true)
	box(model, pad, "PadTrimBack", px, 0.14, pz + 3.05, 5.0, 0.28, 0.5, theme.padTrim)
	box(model, pad, "PadTrimFront", px, 0.14, pz - 3.05, 5.0, 0.28, 0.5, theme.padTrim)
	for i, dz in { -2.6, 2.6 } do
		box(model, pad, "PadPost" .. i, px + 2.2, 1.45, pz + dz, 0.6, 2.1, 0.6, theme.padTrim, true)
		if level >= 6 then
			box(
				model,
				pad,
				"PadLamp" .. i,
				px + 2.2,
				2.65,
				pz + dz,
				0.55,
				0.55,
				0.55,
				theme.accent,
				false,
				true
			)
		end
	end

	-- 2) PondSign obrigatória (face -Z totalmente lisa e desobstruída)
	box(model, pad, "SignPostL", px - 1.35, 1.05, -1.05, 0.45, 2.1, 0.45, theme.signFrame, true)
	box(model, pad, "SignPostR", px + 1.35, 1.05, -1.05, 0.45, 2.1, 0.45, theme.signFrame, true)
	box(model, pad, "SignFrame", px, 2.85, -0.92, 5.0, 2.55, 0.3, theme.signFrame, true)
	makePart(model, pad, {
		Name = "PondSign",
		Size = Vector3.new(4.6, 2.2, 0.36),
		CFrame = CFrame.new(px, 2.85, -1.2),
		Color = theme.sign,
		SmoothTop = true,
		Collide = true,
	})

	-- 3) Bacia do lago + água viva (4 ondas + 2 espumas animadas pelo TrainingPondVFX) + FishPoint
	local bx, bz = 16.0, 3.2
	box(model, pad, "RimBack", bx, 0.55, bz + 4.0, 12.2, 1.1, 1.2, theme.rim, true)
	box(model, pad, "RimFront", bx, 0.55, bz - 4.0, 12.2, 1.1, 1.2, theme.rim, true)
	box(model, pad, "RimRight", bx + 5.5, 0.55, bz, 1.2, 1.1, 6.8, theme.rimDark, true)
	box(model, pad, "RimLeft", bx - 5.5, 0.55, bz, 1.2, 1.1, 6.8, theme.rimDark, true)

	local cornerIdx = 0
	for _, sx in { -5.5, 5.5 } do
		for _, sz in { -4.0, 4.0 } do
			cornerIdx += 1
			box(
				model,
				pad,
				"BasinCorner" .. cornerIdx,
				bx + sx,
				0.85,
				bz + sz,
				1.5,
				1.7,
				1.5,
				theme.rimDark,
				true
			)
			if level >= 9 then
				box(
					model,
					pad,
					"CornerGlow" .. cornerIdx,
					bx + sx,
					1.9,
					bz + sz,
					0.9,
					0.55,
					0.9,
					theme.accent,
					false,
					true
				)
			end
		end
	end

	makePart(model, pad, {
		Name = "Water",
		Size = Vector3.new(9.8, 0.86, 6.8),
		CFrame = CFrame.new(bx, 0.52, bz),
		Color = theme.water,
		Material = if level == 9 then Enum.Material.Neon else Enum.Material.Plastic,
		SmoothTop = true,
	})
	-- 4 faixas de ondas/correnteza animadas continuamente pelo TrainingPondVFX
	for w = 1, 4 do
		local wz = bz - 2.3 + (w - 1) * 1.55
		makePart(model, pad, {
			Name = "WaterWave" .. w,
			Size = Vector3.new(2.4, 0.08, 0.45),
			CFrame = CFrame.new(bx - 3.0 + (w - 1) * 2.0, 0.97, wz),
			Color = theme.waterHi,
			Material = if theme.neonWater then Enum.Material.Neon else Enum.Material.Plastic,
			SmoothTop = true,
		})
	end
	makePart(model, pad, {
		Name = "WaterFoamL",
		Size = Vector3.new(0.36, 0.08, 6.4),
		CFrame = CFrame.new(bx - 4.65, 0.96, bz),
		Color = theme.waterHi,
		Material = if theme.neonWater then Enum.Material.Neon else Enum.Material.Plastic,
		SmoothTop = true,
	})
	makePart(model, pad, {
		Name = "WaterFoamR",
		Size = Vector3.new(0.36, 0.08, 6.4),
		CFrame = CFrame.new(bx + 4.65, 0.96, bz),
		Color = theme.waterHi,
		Material = if theme.neonWater then Enum.Material.Neon else Enum.Material.Plastic,
		SmoothTop = true,
	})

	if level >= 13 then
		local stars = {
			{ -3.2, -1.8 },
			{ -1.2, 2.0 },
			{ 0.6, -2.1 },
			{ 2.5, 0.4 },
			{ 3.5, -1.6 },
		}
		for i, st in stars do
			local starCol = if level == 13 and i % 2 == 0 then hex("#00E5FF") else hex("#FFE066")
			box(
				model,
				pad,
				"WaterStar" .. i,
				bx + st[1],
				1.02,
				bz + st[2],
				0.38,
				0.38,
				0.38,
				starCol,
				false,
				true
			)
		end
	end

	makePart(model, pad, {
		Name = "FishPoint",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(bx, 1.05, bz),
		Color = theme.water,
		Transparency = 1,
		SmoothTop = true,
	})

	-- 4) Caminho central temático plano (X = -5.5..+5.5 livre para o portão do cercado)
	local pathShade = theme.path:Lerp(Color3.new(0, 0, 0), 0.06)
	for i = 0, 2 do
		local zStep = -1.0 + i * 3.1
		box(model, pad, "PathL" .. i, -1.9, 0.07, zStep, 3.2, 0.14, 2.2, theme.path)
		box(model, pad, "PathR" .. i, 1.9, 0.07, zStep + 0.3, 3.2, 0.14, 2.2, pathShade)
	end

	-- 5) Base do canto esquerdo temático + decoração exclusiva de cada um dos 14 níveis
	local lx, lz = -13.8, 3.0
	box(model, pad, "GardenRim", lx, 0.22, lz, 14.0, 0.44, 8.6, theme.rim, true)
	box(model, pad, "GardenFloor", lx, 0.48, lz, 12.2, 0.22, 6.8, theme.path, true)

	buildThemeDecor(model, pad, theme)

	return model
end

return TrainingPond
