--!strict
-- Modelos 3D LEGO/voxel dos 14 peixes do lago de treinamento (um peixe exclusivo para cada nível
-- de Shared.Training, do Nv. 1 Bagre do Pântano até o Nv. 13 Baleia-Estelar Cósmica e Nv. 14 Dragão-Koi Celestial).
--
-- Pivô no centro do corpo (`PrimaryPart = Body`), frente virada para -Z.
-- Contratos auxiliares para o TrainingController (backend):
--   • `Body.MouthAttachment` (Attachment na boca do peixe, onde o Beam da linha conecta).
--   • `Body:GetAttribute("TailPivotZ")` (Z local da junta da cauda) e atributo `TailGroup = true` nas peças da cauda.
--   • Atributo `SpinRing = true` no anel cósmico (Nv. 13) e no halo celestial (Nv. 14), se o backend quiser girá-los.

--
-- Os peixes novos são malhas em ReplicatedStorage.FishModels (dados em TrainingFishData, modelos em
-- tools/blender/train_fish.py). Os de blocos, aqui embaixo, ficam de reserva se as malhas não existirem.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TrainingFishData = require(script.Parent.TrainingFishData)

local TrainingFish = {}

type FishSpec = {
	kind: string,
	size: number,
	body: Color3,
	belly: Color3,
	fin: Color3,
	acc: Color3,
	eye: Color3,
	neon: boolean,
}

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

local FISHES: { FishSpec } = {
	-- Nv. 1: Bagre do Pântano
	{
		kind = "catfish",
		size = 1.00,
		body = hex("#6B7A3A"),
		belly = hex("#A3A874"),
		fin = hex("#495426"),
		acc = hex("#8FA354"),
		eye = hex("#FFE066"),
		neon = false,
	},
	-- Nv. 2: Truta do Riacho
	{
		kind = "trout",
		size = 1.08,
		body = hex("#4EA38A"),
		belly = hex("#FFAB66"),
		fin = hex("#F57C00"),
		acc = hex("#C8F7E8"),
		eye = hex("#FFFFFF"),
		neon = false,
	},
	-- Nv. 3: Carpa Sakura
	{
		kind = "koi",
		size = 1.15,
		body = hex("#FFF8F0"),
		belly = hex("#FFE4EE"),
		fin = hex("#FF6FB5"),
		acc = hex("#FF4081"),
		eye = hex("#1F2937"),
		neon = false,
	},
	-- Nv. 4: Carpa de Jade
	{
		kind = "jade",
		size = 1.20,
		body = hex("#1FB5A3"),
		belly = hex("#A5F3E0"),
		fin = hex("#43A047"),
		acc = hex("#FFD54F"),
		eye = hex("#FFD54F"),
		neon = false,
	},
	-- Nv. 5: Peixe-Vela de Coral
	{
		kind = "reef",
		size = 1.26,
		body = hex("#FF6F61"),
		belly = hex("#FFF3E0"),
		fin = hex("#4DD0E1"),
		acc = hex("#FFD54F"),
		eye = hex("#1E293B"),
		neon = false,
	},
	-- Nv. 6: Perca Faraó Dourada
	{
		kind = "pharaoh",
		size = 1.32,
		body = hex("#F5B700"),
		belly = hex("#FFF2B2"),
		fin = hex("#26C6DA"),
		acc = hex("#FFE066"),
		eye = hex("#00E5FF"),
		neon = true,
	},
	-- Nv. 7: Peixe-Cogumelo
	{
		kind = "shroom",
		size = 1.38,
		body = hex("#8E24AA"),
		belly = hex("#E1BEE7"),
		fin = hex("#E53935"),
		acc = hex("#FFEB3B"),
		eye = hex("#FFEB3B"),
		neon = true,
	},
	-- Nv. 8: Tubarão-Bala Doce
	{
		kind = "candy",
		size = 1.44,
		body = hex("#FF6FB5"),
		belly = hex("#FFF5FA"),
		fin = hex("#69F0AE"),
		acc = hex("#40C4FF"),
		eye = hex("#1F2937"),
		neon = false,
	},
	-- Nv. 9: Celacanto de Magma
	{
		kind = "magma",
		size = 1.52,
		body = hex("#261C1D"),
		belly = hex("#4E2A22"),
		fin = hex("#FF6D00"),
		acc = hex("#FFB300"),
		eye = hex("#FFEB3B"),
		neon = true,
	},
	-- Nv. 10: Narval Glacial
	{
		kind = "frost",
		size = 1.58,
		body = hex("#4FC3F7"),
		belly = hex("#E1F5FE"),
		fin = hex("#FFFFFF"),
		acc = hex("#80D8FF"),
		eye = hex("#0D47A1"),
		neon = true,
	},
	-- Nv. 11: Tubarão Cyber Neon
	{
		kind = "cyber",
		size = 1.65,
		body = hex("#171033"),
		belly = hex("#2B1F5C"),
		fin = hex("#E040FB"),
		acc = hex("#00E5FF"),
		eye = hex("#00E5FF"),
		neon = true,
	},
	-- Nv. 12: Leviatã Abissal
	{
		kind = "abyss",
		size = 1.72,
		body = hex("#0D1B4C"),
		belly = hex("#1B2E70"),
		fin = hex("#00E5FF"),
		acc = hex("#38BDF8"),
		eye = hex("#00E5FF"),
		neon = true,
	},
	-- Nv. 13 (Penúltimo): Baleia-Estelar Cósmica
	{
		kind = "cosmic",
		size = 1.82,
		body = hex("#271366"),
		belly = hex("#4B28A8"),
		fin = hex("#00E5FF"),
		acc = hex("#FFD54F"),
		eye = hex("#FFE066"),
		neon = true,
	},
	-- Nv. 14 (Máximo): Dragão-Koi Celestial
	{
		kind = "celestial",
		size = 1.94,
		body = hex("#FFFDF7"),
		belly = hex("#FFF0C2"),
		fin = hex("#FFD54F"),
		acc = hex("#FFE57F"),
		eye = hex("#38BDF8"),
		neon = true,
	},
}

local function makePart(
	model: Model,
	root: BasePart?,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	neon: boolean?,
	transparency: number?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Transparency = transparency or 0
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true

	local mat = if neon then Enum.Material.Neon else Enum.Material.Plastic
	part.Material = mat
	if mat == Enum.Material.Plastic and (transparency or 0) == 0 then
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

	part.Parent = model
	if root and part ~= root then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	return part
end

-- Peixe em malhas: o Body é um bloco invisível no meio do corpo, com a boca e a junta da cauda.
local function buildFromMeshes(level: number): Model?
	local folder = ReplicatedStorage:FindFirstChild("FishModels")
	local info = TrainingFishData.Fish[level]
	if not folder or not info then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "TrainingFish"
	model:SetAttribute("Level", level)
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(1, 1, info.Length * 0.5)
	body.Transparency = 1
	body:SetAttribute("TailPivotZ", info.Tail)
	body.Parent = model
	model.PrimaryPart = body
	local mouth = Instance.new("Attachment")
	mouth.Name = "MouthAttachment"
	mouth.Position = Vector3.new(info.Mouth[1], info.Mouth[2], info.Mouth[3])
	mouth.Parent = body
	local ring = CFrame.new(info.Ring[1], info.Ring[2], info.Ring[3])
		* CFrame.Angles(math.rad(info.Tilt[1]), math.rad(info.Tilt[2]), math.rad(info.Tilt[3]))
	for _, name in info.Parts do
		local source = folder:FindFirstChild(name)
		if not source or not source:IsA("BasePart") then
			model:Destroy()
			return nil
		end
		local part = source:Clone()
		local glow = TrainingFishData.Glow[string.match(name, "__(.+)$") or ""]
		if glow then
			part.Color = Color3.fromHex(glow)
		end
		if string.find(name, "_cauda", 1, true) then
			part:SetAttribute("TailGroup", true)
		elseif string.find(name, "_anel", 1, true) then
			part.CFrame = ring * part.CFrame.Rotation -- gira em volta do próprio centro
			part:SetAttribute("SpinRing", true)
		end
		part.Parent = model
	end
	return model
end

function TrainingFish.build(params: { [string]: any }?): Model
	local opts = params or {}
	local level = math.clamp(math.floor(tonumber(opts.Level) or 1), 1, #FISHES)
	local meshes = buildFromMeshes(level)
	if meshes then
		return meshes
	end
	local f = FISHES[level]
	local s = f.size

	local model = Instance.new("Model")
	model.Name = "TrainingFish"
	model:SetAttribute("Level", level)

	-- 1) Corpo principal (PrimaryPart na origem, frente para -Z)
	local body = makePart(
		model,
		nil,
		"Body",
		Vector3.new(0.95 * s, 0.85 * s, 1.75 * s),
		CFrame.identity,
		f.body,
		false
	)
	body:SetAttribute("TailPivotZ", 0.95 * s)
	model.PrimaryPart = body

	local mouth = Instance.new("Attachment")
	mouth.Name = "MouthAttachment"
	mouth.Position = Vector3.new(0, 0.02 * s, -1.16 * s)
	mouth.Parent = body

	-- Barriga e cabeça
	makePart(
		model,
		body,
		"Belly",
		Vector3.new(0.82 * s, 0.28 * s, 1.45 * s),
		CFrame.new(0, -0.34 * s, -0.05 * s),
		f.belly
	)
	makePart(
		model,
		body,
		"Head",
		Vector3.new(0.78 * s, 0.68 * s, 0.42 * s),
		CFrame.new(0, 0.02 * s, -0.95 * s),
		f.body
	)

	-- Olhos dos dois lados
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		makePart(
			model,
			body,
			"Eye" .. tag,
			Vector3.new(0.12 * s, 0.22 * s, 0.22 * s),
			CFrame.new(side * 0.44 * s, 0.14 * s, -0.78 * s),
			f.eye,
			f.neon
		)
		if not f.neon then
			makePart(
				model,
				body,
				"Pupil" .. tag,
				Vector3.new(0.08 * s, 0.11 * s, 0.11 * s),
				CFrame.new(side * 0.48 * s, 0.14 * s, -0.82 * s),
				hex("#0A0C14")
			)
		end
	end

	-- Nadadeiras peitorais
	local fLen = if f.kind == "celestial" or f.kind == "koi" then 0.85 * s else 0.55 * s
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		local finCF = CFrame.new(side * 0.56 * s, -0.14 * s, -0.1 * s)
			* CFrame.Angles(0, side * 0.45, 0)
			* CFrame.new(side * fLen * 0.35, 0, 0.15 * s)
		makePart(
			model,
			body,
			"Fin" .. tag,
			Vector3.new(fLen, 0.14 * s, 0.5 * s),
			finCF,
			f.fin,
			f.neon and level >= 9
		)
	end

	-- Cauda (marcada com TailGroup = true para o backend poder abanar)
	local tail = makePart(
		model,
		body,
		"Tail",
		Vector3.new(0.20 * s, 0.92 * s, 0.72 * s),
		CFrame.new(0, 0, 1.31 * s),
		f.fin,
		f.neon and level >= 9
	)
	tail:SetAttribute("TailGroup", true)
	if level >= 3 then
		local tTop = makePart(
			model,
			body,
			"TailTipTop",
			Vector3.new(0.16 * s, 0.36 * s, 0.45 * s),
			CFrame.new(0, 0.38 * s, 1.60 * s),
			f.acc,
			f.neon
		)
		tTop:SetAttribute("TailGroup", true)
		local tBot = makePart(
			model,
			body,
			"TailTipBot",
			Vector3.new(0.16 * s, 0.36 * s, 0.45 * s),
			CFrame.new(0, -0.38 * s, 1.60 * s),
			f.acc,
			f.neon
		)
		tBot:SetAttribute("TailGroup", true)
	end

	-- 2) Detalhes exclusivos de cada um dos 14 peixes
	local k = f.kind
	if k == "catfish" then
		for _, side in { -1, 1 } do
			local tag = if side < 0 then "L" else "R"
			makePart(
				model,
				body,
				"WhiskerTop" .. tag,
				Vector3.new(0.65 * s, 0.10 * s, 0.10 * s),
				CFrame.new(side * 0.58 * s, -0.12 * s, -1.06 * s),
				f.fin
			)
			makePart(
				model,
				body,
				"WhiskerBot" .. tag,
				Vector3.new(0.45 * s, 0.08 * s, 0.08 * s),
				CFrame.new(side * 0.44 * s, -0.24 * s, -1.08 * s),
				f.acc
			)
		end
		makePart(
			model,
			body,
			"DorsalFin",
			Vector3.new(0.20 * s, 0.28 * s, 0.95 * s),
			CFrame.new(0, 0.50 * s, 0.10 * s),
			f.fin
		)
	elseif k == "trout" then
		makePart(
			model,
			body,
			"DorsalFin",
			Vector3.new(0.18 * s, 0.34 * s, 0.85 * s),
			CFrame.new(0, 0.52 * s, 0.05 * s),
			f.fin
		)
		for i, oz in { -0.35, 0.10, 0.50 } do
			makePart(
				model,
				body,
				"Spot" .. i,
				Vector3.new(1.02 * s, 0.16 * s, 0.18 * s),
				CFrame.new(0, 0.15 * s, oz * s),
				f.acc
			)
		end
	elseif k == "koi" then
		makePart(
			model,
			body,
			"KoiSpot1",
			Vector3.new(0.68 * s, 0.16 * s, 0.52 * s),
			CFrame.new(0, 0.46 * s, -0.40 * s),
			f.acc
		)
		makePart(
			model,
			body,
			"KoiSpot2",
			Vector3.new(0.55 * s, 0.16 * s, 0.55 * s),
			CFrame.new(0, 0.46 * s, 0.35 * s),
			f.fin
		)
		makePart(
			model,
			body,
			"DorsalFin",
			Vector3.new(0.16 * s, 0.36 * s, 1.0 * s),
			CFrame.new(0, 0.62 * s, 0.05 * s),
			f.fin
		)
	elseif k == "jade" then
		makePart(
			model,
			body,
			"DorsalFin",
			Vector3.new(0.22 * s, 0.42 * s, 1.15 * s),
			CFrame.new(0, 0.54 * s, 0.05 * s),
			f.fin
		)
		for _, side in { -1, 1 } do
			makePart(
				model,
				body,
				"GoldBarbel" .. (if side < 0 then "L" else "R"),
				Vector3.new(0.55 * s, 0.10 * s, 0.10 * s),
				CFrame.new(side * 0.50 * s, -0.10 * s, -1.10 * s),
				f.acc
			)
		end
		makePart(
			model,
			body,
			"JadeScale",
			Vector3.new(1.04 * s, 0.24 * s, 0.42 * s),
			CFrame.new(0, 0.10 * s, 0.10 * s),
			f.acc
		)
	elseif k == "reef" then
		makePart(
			model,
			body,
			"SailFin",
			Vector3.new(0.16 * s, 0.72 * s, 1.15 * s),
			CFrame.new(0, 0.72 * s, 0.05 * s),
			f.fin
		)
		makePart(
			model,
			body,
			"Stripe1",
			Vector3.new(1.02 * s, 0.88 * s, 0.26 * s),
			CFrame.new(0, 0.05 * s, -0.25 * s),
			hex("#FFFFFF")
		)
		makePart(
			model,
			body,
			"Stripe2",
			Vector3.new(1.02 * s, 0.88 * s, 0.26 * s),
			CFrame.new(0, 0.05 * s, 0.35 * s),
			f.acc
		)
	elseif k == "pharaoh" then
		makePart(
			model,
			body,
			"RoyalCrown",
			Vector3.new(0.55 * s, 0.38 * s, 0.55 * s),
			CFrame.new(0, 0.62 * s, -0.35 * s),
			f.acc,
			true
		)
		makePart(
			model,
			body,
			"RoyalBand1",
			Vector3.new(1.03 * s, 0.82 * s, 0.24 * s),
			CFrame.new(0, 0.08 * s, -0.15 * s),
			f.fin
		)
		makePart(
			model,
			body,
			"RoyalBand2",
			Vector3.new(1.03 * s, 0.82 * s, 0.24 * s),
			CFrame.new(0, 0.08 * s, 0.42 * s),
			f.fin
		)
	elseif k == "shroom" then
		makePart(
			model,
			body,
			"Cap",
			Vector3.new(1.25 * s, 0.42 * s, 1.15 * s),
			CFrame.new(0, 0.68 * s, 0.10 * s),
			hex("#E53935")
		)
		makePart(
			model,
			body,
			"CapDot1",
			Vector3.new(0.24 * s, 0.10 * s, 0.24 * s),
			CFrame.new(-0.32 * s, 0.92 * s, -0.15 * s),
			hex("#FFFFFF")
		)
		makePart(
			model,
			body,
			"CapDot2",
			Vector3.new(0.24 * s, 0.10 * s, 0.24 * s),
			CFrame.new(0.28 * s, 0.92 * s, 0.28 * s),
			hex("#FFFFFF")
		)
		makePart(
			model,
			body,
			"LureStalk",
			Vector3.new(0.10 * s, 0.48 * s, 0.10 * s),
			CFrame.new(0, 0.42 * s, -1.12 * s),
			hex("#E1BEE7")
		)
		makePart(
			model,
			body,
			"LureGlow",
			Vector3.new(0.30 * s, 0.30 * s, 0.30 * s),
			CFrame.new(0, 0.26 * s, -1.38 * s),
			hex("#FFEB3B"),
			true
		)
	elseif k == "candy" then
		makePart(
			model,
			body,
			"SharkFin",
			Vector3.new(0.20 * s, 0.62 * s, 0.72 * s),
			CFrame.new(0, 0.68 * s, 0.05 * s),
			f.fin
		)
		makePart(
			model,
			body,
			"CandyStripe1",
			Vector3.new(1.02 * s, 0.88 * s, 0.28 * s),
			CFrame.new(0, 0.04 * s, -0.25 * s),
			hex("#FFFFFF")
		)
		makePart(
			model,
			body,
			"CandyStripe2",
			Vector3.new(1.02 * s, 0.88 * s, 0.28 * s),
			CFrame.new(0, 0.04 * s, 0.35 * s),
			f.acc
		)
	elseif k == "magma" then
		for i, oz in { -0.45, 0.05, 0.55 } do
			makePart(
				model,
				body,
				"MagmaSpike" .. i,
				Vector3.new(0.22 * s, 0.48 * s, 0.24 * s),
				CFrame.new(0, 0.64 * s, oz * s),
				hex("#FF6D00"),
				true
			)
			makePart(
				model,
				body,
				"MagmaCrack" .. i,
				Vector3.new(1.02 * s, 0.16 * s, 0.16 * s),
				CFrame.new(0, 0.05 * s, oz * s),
				hex("#FFB300"),
				true
			)
		end
	elseif k == "frost" then
		makePart(
			model,
			body,
			"IceHorn",
			Vector3.new(0.22 * s, 0.22 * s, 1.15 * s),
			CFrame.new(0, 0.12 * s, -1.65 * s),
			hex("#E1F5FE"),
			true
		)
		makePart(
			model,
			body,
			"IceDorsal",
			Vector3.new(0.20 * s, 0.55 * s, 0.88 * s),
			CFrame.new(0, 0.62 * s, 0.05 * s),
			hex("#80D8FF"),
			true
		)
	elseif k == "cyber" then
		makePart(
			model,
			body,
			"CyberVisor",
			Vector3.new(0.86 * s, 0.24 * s, 0.20 * s),
			CFrame.new(0, 0.15 * s, -1.12 * s),
			hex("#00E5FF"),
			true
		)
		makePart(
			model,
			body,
			"CyberFin",
			Vector3.new(0.18 * s, 0.68 * s, 0.72 * s),
			CFrame.new(0, 0.72 * s, 0.05 * s),
			hex("#E040FB"),
			true
		)
		makePart(
			model,
			body,
			"CyberStripe",
			Vector3.new(1.02 * s, 0.14 * s, 1.20 * s),
			CFrame.new(0, 0, 0.10 * s),
			hex("#00E5FF"),
			true
		)
	elseif k == "abyss" then
		for _, side in { -1, 1 } do
			makePart(
				model,
				body,
				"Fang" .. (if side < 0 then "L" else "R"),
				Vector3.new(0.14 * s, 0.26 * s, 0.14 * s),
				CFrame.new(side * 0.26 * s, -0.22 * s, -1.16 * s),
				hex("#FFFFFF")
			)
		end
		for i, oz in { -0.35, 0.10, 0.55 } do
			makePart(
				model,
				body,
				"BioRib" .. i,
				Vector3.new(1.02 * s, 0.52 * s, 0.14 * s),
				CFrame.new(0, 0.05 * s, oz * s),
				hex("#00E5FF"),
				true
			)
		end
		makePart(
			model,
			body,
			"AbyssStalk",
			Vector3.new(0.10 * s, 0.52 * s, 0.10 * s),
			CFrame.new(0, 0.52 * s, -1.18 * s),
			hex("#38BDF8"),
			true
		)
		makePart(
			model,
			body,
			"AbyssOrb",
			Vector3.new(0.32 * s, 0.32 * s, 0.32 * s),
			CFrame.new(0, 0.34 * s, -1.48 * s),
			hex("#00E5FF"),
			true
		)
	elseif k == "cosmic" then
		local ring = makePart(
			model,
			body,
			"CosmicRing",
			Vector3.new(1.85 * s, 0.10 * s, 1.85 * s),
			CFrame.Angles(math.rad(18), 0, math.rad(12)),
			hex("#FFD54F"),
			true,
			0.18
		)
		ring:SetAttribute("SpinRing", true)
		makePart(
			model,
			body,
			"CosmicDorsal",
			Vector3.new(0.22 * s, 0.52 * s, 0.95 * s),
			CFrame.new(0, 0.62 * s, 0.10 * s),
			hex("#00E5FF"),
			true
		)
	elseif k == "celestial" then
		for _, side in { -1, 1 } do
			makePart(
				model,
				body,
				"DragonHorn" .. (if side < 0 then "L" else "R"),
				Vector3.new(0.16 * s, 0.55 * s, 0.16 * s),
				CFrame.new(side * 0.34 * s, 0.58 * s, -0.72 * s),
				hex("#FFD54F"),
				true
			)
		end
		makePart(
			model,
			body,
			"CelestialCrest",
			Vector3.new(0.22 * s, 0.58 * s, 1.25 * s),
			CFrame.new(0, 0.72 * s, 0.05 * s),
			hex("#FFD54F"),
			true
		)
		local halo = makePart(
			model,
			body,
			"CelestialHalo",
			Vector3.new(0.75 * s, 0.12 * s, 0.75 * s),
			CFrame.new(0, 1.15 * s, -0.55 * s),
			hex("#FFE57F"),
			true
		)
		halo:SetAttribute("SpinRing", true)
	end

	return model
end

return TrainingFish
