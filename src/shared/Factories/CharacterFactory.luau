--!strict
-- Gera os personagens "chibi". Usa o modelo 3D do Blender quando existe em ReplicatedStorage.CharacterModels;
-- senão monta por código. Usado no cliente (cercado, chocagem e índice).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(script.Parent.Parent.Characters)
local Rarities = require(script.Parent.Parent.Rarities)

local CharacterFactory = {}

export type Options = {
	showName: boolean?,
	silhouette: boolean?,
	noEffects: boolean?,
}

local SKIN = Color3.fromHex("#FFE0BD")
local EYE = Color3.fromHex("#1A1A1A")

local function darken(color: Color3, amount: number): Color3
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * (1 - amount), 0, 1))
end

type Builder = {
	model: Model,
	root: BasePart,
	parts: { BasePart },
}

local function addPart(
	builder: Builder,
	name: string,
	className: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	material: Enum.Material?
): BasePart
	local part = Instance.new(className) :: BasePart
	part.Name = name
	if shape and part:IsA("Part") then
		part.Shape = shape
	end
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = builder.model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = builder.root
	weld.Part1 = part
	weld.Parent = part
	table.insert(builder.parts, part)
	return part
end

local function has(list: { string }, value: string): boolean
	return table.find(list, value) ~= nil
end

type Anchors = {
	headCenter: Vector3,
	headRadius: number,
	handRight: Vector3,
	handLeft: Vector3,
	back: Vector3,
	tailBase: Vector3,
	eyeZ: number,
	eyeY: number,
}

local function buildChibi(b: Builder, def: Characters.CharacterDef): Anchors
	local primary = def.Primary
	local legColor = darken(primary, 0.35)

	addPart(b, "LegL", "Part", Vector3.new(0.5, 0.8, 0.5), CFrame.new(-0.35, -1.2, 0), legColor)
	addPart(b, "LegR", "Part", Vector3.new(0.5, 0.8, 0.5), CFrame.new(0.35, -1.2, 0), legColor)
	addPart(b, "Body", "Part", Vector3.new(1.4, 1.6, 0.8), CFrame.new(0, 0, 0), primary)
	addPart(b, "Belt", "Part", Vector3.new(1.45, 0.2, 0.85), CFrame.new(0, -0.45, 0), darken(primary, 0.5))
	addPart(b, "ArmL", "Part", Vector3.new(0.4, 1.2, 0.4), CFrame.new(-0.95, 0.1, 0), SKIN)
	addPart(b, "ArmR", "Part", Vector3.new(0.4, 1.2, 0.4), CFrame.new(0.95, 0.1, 0), SKIN)
	addPart(b, "SleeveL", "Part", Vector3.new(0.45, 0.5, 0.45), CFrame.new(-0.95, 0.5, 0), primary)
	addPart(b, "SleeveR", "Part", Vector3.new(0.45, 0.5, 0.45), CFrame.new(0.95, 0.5, 0), primary)

	local headCenter = Vector3.new(0, 1.9, 0)
	addPart(b, "Head", "Part", Vector3.one * 2.2, CFrame.new(headCenter), SKIN, Enum.PartType.Ball)

	-- Cabelo: "capacete" + 3–5 cunhas espetadas
	addPart(
		b,
		"HairCap",
		"Part",
		Vector3.one * 2.35,
		CFrame.new(headCenter + Vector3.new(0, 0.25, 0.18)),
		def.Hair,
		Enum.PartType.Ball
	)
	local spikes = 3 + (#def.Id % 3)
	for i = 1, spikes do
		local t = (i - 1) / math.max(spikes - 1, 1) - 0.5
		local cf = CFrame.new(headCenter + Vector3.new(t * 1.6, 1.15 - math.abs(t) * 0.4, 0.25))
			* CFrame.Angles(math.rad(-25), 0, math.rad(-t * 70))
		addPart(b, "Spike", "WedgePart", Vector3.new(0.35, 0.9, 0.9), cf, def.Hair)
	end
	-- Franja
	addPart(
		b,
		"Bangs",
		"WedgePart",
		Vector3.new(1.6, 0.45, 0.5),
		CFrame.new(headCenter + Vector3.new(0, 0.78, -0.82)) * CFrame.Angles(0, math.pi, 0),
		def.Hair
	)

	return {
		headCenter = headCenter,
		headRadius = 1.1,
		handRight = Vector3.new(0.95, -0.55, -0.1),
		handLeft = Vector3.new(-0.95, -0.55, -0.1),
		back = Vector3.new(0, 0.3, 0.45),
		tailBase = Vector3.new(0, -0.6, 0.45),
		eyeZ = -1.02,
		eyeY = 1.85,
	}
end

local function buildBeast(b: Builder, def: Characters.CharacterDef): Anchors
	local primary = def.Primary
	local detail = def.Hair
	addPart(b, "Torso", "Part", Vector3.new(1.6, 1.2, 2.4), CFrame.new(0, -0.3, 0.2), primary)
	addPart(b, "Belly", "Part", Vector3.new(1.3, 0.3, 1.9), CFrame.new(0, -0.85, 0.2), darken(primary, 0.15))
	for _, offset in
		{
			Vector3.new(-0.55, -1.3, -0.6),
			Vector3.new(0.55, -1.3, -0.6),
			Vector3.new(-0.55, -1.3, 1.0),
			Vector3.new(0.55, -1.3, 1.0),
		}
	do
		addPart(b, "Leg", "Part", Vector3.new(0.45, 0.9, 0.45), CFrame.new(offset), darken(primary, 0.3))
	end
	local headCenter = Vector3.new(0, 0.75, -1.3)
	addPart(b, "Head", "Part", Vector3.one * 1.9, CFrame.new(headCenter), primary, Enum.PartType.Ball)
	addPart(
		b,
		"Snout",
		"Part",
		Vector3.new(0.8, 0.55, 0.7),
		CFrame.new(headCenter + Vector3.new(0, -0.25, -0.85)),
		darken(primary, 0.1)
	)
	addPart(
		b,
		"Nose",
		"Part",
		Vector3.new(0.3, 0.2, 0.15),
		CFrame.new(headCenter + Vector3.new(0, -0.1, -1.22)),
		EYE
	)
	-- Detalhe (manchas / crista) na cor secundária
	addPart(
		b,
		"Crest",
		"WedgePart",
		Vector3.new(0.3, 0.6, 1.2),
		CFrame.new(headCenter + Vector3.new(0, 0.95, 0.15)),
		detail
	)
	addPart(
		b,
		"Tail",
		"Part",
		Vector3.new(0.4, 0.4, 1.2),
		CFrame.new(0, 0, 1.8) * CFrame.Angles(math.rad(30), 0, 0),
		detail
	)

	return {
		headCenter = headCenter,
		headRadius = 0.95,
		handRight = Vector3.new(0.9, -0.3, -0.6),
		handLeft = Vector3.new(-0.9, -0.3, -0.6),
		back = Vector3.new(0, 0.35, 0.2),
		tailBase = Vector3.new(0, -0.1, 1.4),
		eyeZ = headCenter.Z - 0.82,
		eyeY = headCenter.Y + 0.2,
	}
end

local function addEyes(b: Builder, a: Anchors, isBeast: boolean)
	local spread = if isBeast then 0.38 else 0.42
	for _, side in { -1, 1 } do
		addPart(
			b,
			"Eye",
			"Part",
			Vector3.new(0.32, 0.5, 0.12),
			CFrame.new(side * spread, a.eyeY, a.eyeZ),
			EYE,
			nil,
			Enum.Material.Neon
		)
		addPart(
			b,
			"EyeShine",
			"Part",
			Vector3.new(0.12, 0.14, 0.06),
			CFrame.new(side * spread - 0.06, a.eyeY + 0.12, a.eyeZ - 0.07),
			Color3.new(1, 1, 1),
			nil,
			Enum.Material.Neon
		)
	end
end

local function addAccessories(b: Builder, def: Characters.CharacterDef, a: Anchors)
	local acc = def.Accessory
	local hc = a.headCenter
	local hr = a.headRadius

	if has(acc, "ears") then
		for _, side in { -1, 1 } do
			addPart(
				b,
				"Ear",
				"WedgePart",
				Vector3.new(0.3, 0.8, 0.6),
				CFrame.new(hc + Vector3.new(side * hr * 0.6, hr * 0.95, 0.05))
					* CFrame.Angles(0, 0, math.rad(-side * 15)),
				def.Hair
			)
		end
	end
	if has(acc, "tails") then
		for i = -1, 1 do
			local cf = CFrame.new(a.tailBase + Vector3.new(i * 0.45, 0.6, 0.5))
				* CFrame.Angles(math.rad(-40), math.rad(i * 25), 0)
			addPart(b, "FoxTail", "Part", Vector3.new(0.5, 1.8, 0.5), cf, def.Hair)
			addPart(
				b,
				"FoxTailTip",
				"Part",
				Vector3.one * 0.6,
				cf * CFrame.new(0, 0.95, 0),
				Color3.new(1, 1, 1),
				Enum.PartType.Ball
			)
		end
	end
	if has(acc, "horns") then
		for _, side in { -1, 1 } do
			addPart(
				b,
				"Horn",
				"WedgePart",
				Vector3.new(0.25, 0.8, 0.35),
				CFrame.new(hc + Vector3.new(side * hr * 0.45, hr * 1.05, -0.2))
					* CFrame.Angles(math.rad(-15), 0, math.rad(-side * 20)),
				Color3.fromHex("#FFF8E1")
			)
		end
	end
	if has(acc, "wings") then
		for _, side in { -1, 1 } do
			addPart(
				b,
				"Wing",
				"Part",
				Vector3.new(1.8, 1.1, 0.12),
				CFrame.new(a.back + Vector3.new(side * 1.05, 0.5, 0.15))
					* CFrame.Angles(0, math.rad(side * 25), math.rad(side * 20)),
				def.Hair,
				nil,
				Enum.Material.Neon
			)
		end
	end
	if has(acc, "visor") then
		addPart(
			b,
			"Visor",
			"Part",
			Vector3.new(hr * 1.6, 0.35, 0.15),
			CFrame.new(0, a.eyeY + 0.05, a.eyeZ - 0.12),
			def.Hair,
			nil,
			Enum.Material.Neon
		)
	end
	if has(acc, "staff") then
		local base = a.handRight
		addPart(
			b,
			"Staff",
			"Part",
			Vector3.new(0.18, 3, 0.18),
			CFrame.new(base + Vector3.new(0.15, 0.8, 0)),
			Color3.fromHex("#6D4C41")
		)
		addPart(
			b,
			"StaffOrb",
			"Part",
			Vector3.one * 0.55,
			CFrame.new(base + Vector3.new(0.15, 2.4, 0)),
			def.Hair,
			Enum.PartType.Ball,
			Enum.Material.Neon
		)
	end
	if has(acc, "sword") then
		local base = a.handRight
		addPart(
			b,
			"Hilt",
			"Part",
			Vector3.new(0.5, 0.12, 0.2),
			CFrame.new(base + Vector3.new(0.15, 0.1, -0.1)),
			Color3.fromHex("#FFD54F")
		)
		addPart(
			b,
			"Blade",
			"Part",
			Vector3.new(0.12, 2, 0.3),
			CFrame.new(base + Vector3.new(0.15, 1.15, -0.1)),
			Color3.fromHex("#E0F7FA"),
			nil,
			Enum.Material.Neon
		)
	end
	if has(acc, "bow") then
		local base = a.handLeft
		addPart(
			b,
			"BowTop",
			"Part",
			Vector3.new(0.12, 1, 0.12),
			CFrame.new(base + Vector3.new(-0.1, 0.75, -0.25)) * CFrame.Angles(math.rad(-20), 0, 0),
			Color3.fromHex("#8D6E63")
		)
		addPart(
			b,
			"BowBottom",
			"Part",
			Vector3.new(0.12, 1, 0.12),
			CFrame.new(base + Vector3.new(-0.1, -0.15, -0.25)) * CFrame.Angles(math.rad(20), 0, 0),
			Color3.fromHex("#8D6E63")
		)
		addPart(
			b,
			"BowString",
			"Part",
			Vector3.new(0.04, 1.8, 0.04),
			CFrame.new(base + Vector3.new(-0.1, 0.3, -0.05)),
			Color3.new(1, 1, 1)
		)
	end
end

local MODEL_HEIGHT = 4.7 -- altura padrão dos modelos 3D

local function addEffects(b: Builder, def: Characters.CharacterDef, showName: boolean)
	local rarity = Rarities.get(def.Rarity)
	if rarity.Order >= 3 then
		local light = Instance.new("PointLight")
		light.Color = rarity.Color
		light.Range = 8
		light.Brightness = 1.2
		light.Parent = b.root
	end
	if rarity.Order >= 4 then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "RarityParticles"
		emitter.Color = ColorSequence.new(rarity.Color, Color3.new(1, 1, 1))
		emitter.LightEmission = 1
		emitter.Size = NumberSequence.new(0.25, 0)
		emitter.Transparency = NumberSequence.new(0.2, 1)
		emitter.Lifetime = NumberRange.new(0.8, 1.4)
		emitter.Rate = if rarity.Order >= 6 then 18 else 8
		emitter.Speed = NumberRange.new(0.5, 1.5)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Parent = b.root
	end
	if rarity.Order >= 5 then
		local highlight = Instance.new("Highlight")
		highlight.FillTransparency = 1
		highlight.OutlineColor = rarity.Color
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = b.model
	end
	if showName then
		local gui = Instance.new("BillboardGui")
		gui.Name = "NameTag"
		gui.Size = UDim2.new(6, 0, 1, 0)
		gui.StudsOffsetWorldSpace =
			Vector3.new(0, 3.9 + math.max(0, (def.Height or MODEL_HEIGHT) - MODEL_HEIGHT), 0)
		gui.MaxDistance = 60
		gui.LightInfluence = 0
		gui.Parent = b.root
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = rarity.Color
		label.TextStrokeTransparency = 0.2
		label.Text = def.Name
		label.Parent = gui
	end
end

-- Modelos 3D feitos no Blender (ReplicatedStorage.CharacterModels.<id>), já virados para -Z.
-- Quando existe, substitui o personagem montado por peças; mantém a mesma altura e o pé em y = -1.6.
local FEET_Y = -1.6

local function templateFor(characterId: string): Model?
	local folder = ReplicatedStorage:FindFirstChild("CharacterModels")
	local template = folder and folder:FindFirstChild(characterId)
	return if template and template:IsA("Model") then template else nil
end

local function buildFromTemplate(b: Builder, template: Model, wanted: number?)
	local clone = template:Clone()
	-- Modelos com esqueleto: a junta diz onde cada malha fica. Se o modelo foi salvo com as malhas fora do
	-- lugar, a solda abaixo brigaria com a junta e o pet apareceria longe do cercado, teleportando.
	for _, joint in clone:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
			joint.Part1.CFrame = joint.Part0.CFrame * joint.C0 * joint.C1:Inverse()
		end
	end
	local parts: { BasePart } = {}
	local minV = Vector3.new(math.huge, math.huge, math.huge)
	local maxV = -minV
	local pivot = clone:GetPivot()
	for _, descendant in clone:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
			if descendant.Transparency >= 1 then
				continue -- raiz invisível dos modelos com esqueleto não conta na altura
			end
			local half = descendant.Size / 2
			local cf = pivot:ToObjectSpace(descendant.CFrame)
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = cf:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
						minV = minV:Min(p)
						maxV = maxV:Max(p)
					end
				end
			end
		end
	end
	if #parts == 0 then
		clone:Destroy()
		return
	end
	-- Modelos voxel guardam a própria escala (atributo KeepScale): um sapo fica menor que um grou.
	local height = math.max(maxV.Y - minV.Y, 0.01)
	local scale = if wanted
		then wanted / height
		elseif template:GetAttribute("KeepScale") then 1
		else MODEL_HEIGHT / height
	if scale ~= 1 then
		clone:ScaleTo(clone:GetScale() * scale)
	end
	local bottomCenter = Vector3.new((minV.X + maxV.X) / 2, minV.Y, (minV.Z + maxV.Z) / 2) * scale
	-- Encaixa: centro da base do modelo em (0, FEET_Y, 0) relativo à raiz
	local newPivot = clone:GetPivot()
	clone:PivotTo(b.root.CFrame * CFrame.new(Vector3.new(0, FEET_Y, 0) - bottomCenter) * newPivot.Rotation)
	for _, part in parts do
		if part.Transparency >= 1 then
			part.Size = Vector3.one * 0.05 -- a raiz do esqueleto fica nos pés: grande, faria o pet flutuar
		end
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = false
		part.Parent = b.model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = b.root
		weld.Part1 = part
		weld.Parent = part
		table.insert(b.parts, part)
	end
	clone:Destroy()
end

-- Move o pivô do modelo para o centro da caixa dele (sem mover as peças) e devolve o tamanho.
-- As auras (PetAuraVFX) e a revelação contam com o pivô no meio do pet: pés em -Size.Y / 2.
function CharacterFactory.centerPivot(model: Model): Vector3
	local box, size = model:GetBoundingBox()
	local root = model.PrimaryPart
	if root then
		root.PivotOffset = CFrame.new(root.CFrame:PointToObjectSpace(box.Position))
	end
	return size
end

function CharacterFactory.hasModel(characterId: string): boolean
	return templateFor(characterId) ~= nil
end

function CharacterFactory.create(characterId: string, options: Options?): Model
	local def = Characters.get(characterId) or Characters.List[1]
	local opts: Options = options or {}

	local model = Instance.new("Model")
	model.Name = def.Id

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.one
	root.Transparency = 1
	root.Anchored = false
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Massless = true
	root.CFrame = CFrame.new()
	root.Parent = model

	local builder: Builder = { model = model, root = root, parts = {} }
	local template = templateFor(def.Id)
	if template then
		buildFromTemplate(builder, template, def.Height)
	else
		local isBeast = def.Body == "beast"
		local anchors = if isBeast then buildBeast(builder, def) else buildChibi(builder, def)
		addEyes(builder, anchors, isBeast)
		addAccessories(builder, def, anchors)
	end

	if opts.silhouette then
		for _, part in builder.parts do
			part.Color = Color3.new(0, 0, 0)
			part.Material = Enum.Material.SmoothPlastic
			if part:IsA("MeshPart") then
				part.TextureID = ""
			end
		end
	elseif not opts.noEffects then
		addEffects(builder, def, opts.showName ~= false)
	end

	model.PrimaryPart = root
	return model
end

return CharacterFactory
