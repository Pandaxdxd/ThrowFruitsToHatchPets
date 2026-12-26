--!strict
-- Monta os lagos de treino (um por nível) com as malhas de ServerStorage.PondModels e os lugares de LagosData.
-- As peças obrigatórias do treino (TrainPad, PondSign e FishPoint) são blocos comuns, aqui mesmo.
-- As peças que se mexem são filhas diretas do lago, com os atributos Anim, AnimIdx, AnimPivot e AnimAnchor
-- (posições em relação ao lago): quem mexe é o cliente, em Visual/TrainingPondVFX.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local LagosData = require(script.Parent.LagosData)
local VilaBuilder = require(script.Parent.VilaBuilder)

local LagoBuilder = {}

local PAD_POSITION = Vector3.new(7.4, 0.32, 3.2)
local SIGN_POSITION = Vector3.new(7.4, 2.85, -1.2)
local WATER_CENTER = Vector3.new(17.2, 1.4, 2.1)

local templates: { [number]: Model } = {}

local function vector(v: { number }): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

-- As malhas ficam no lugar (Studio), fora do git: sem elas o MapService usa os lagos anteriores.
function LagoBuilder.available(): boolean
	local folder = ServerStorage:FindFirstChild("PondModels")
	if not folder then
		warn("[LagoBuilder] ServerStorage.PondModels não existe: usando os lagos anteriores")
		return false
	end
	local function missing(names: { string }): boolean
		for _, name in names do
			if not folder:FindFirstChild(name) then
				warn("[LagoBuilder] falta a malha", name, ": usando os lagos anteriores")
				return true
			end
		end
		return false
	end
	for _, pond in LagosData.Ponds do
		if missing(pond.Parts) then
			return false
		end
		for _, mover in pond.Movers do
			if mover.Parts and missing(mover.Parts) then
				return false
			end
		end
	end
	return true
end

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function mesh(parent: Instance, name: string): BasePart
	local folder = ServerStorage:FindFirstChild("PondModels") :: Instance
	local copy = (folder:FindFirstChild(name) :: BasePart):Clone()
	local suffix = string.match(name, "__(.+)$") or ""
	if string.sub(suffix, 1, 1) == "d" then
		CollectionService:AddTag(copy, VilaBuilder.DetailTag)
		copy.CastShadow = false
	end
	local glow = LagosData.Glow[(string.gsub(suffix, "^d_", ""))]
	if glow then
		copy.Color = Color3.fromHex(glow)
	end
	copy.Parent = parent
	return copy
end

local function template(level: number): Model
	local info = LagosData.Ponds[level]
	local model = Instance.new("Model")
	model.Name = "TrainingPond"
	for _, name in info.Parts do
		mesh(model, name)
	end
	for _, s in info.Solid do
		local part = block(
			model,
			"Solid",
			Vector3.new(s[4], s[5], s[6]),
			CFrame.new(s[1], s[2], s[3]) * CFrame.Angles(0, math.rad(s[7]), 0),
			Color3.new(1, 1, 1)
		)
		part.Transparency = 1
		part:SetAttribute("Collide", true)
	end
	for _, mover in info.Movers do
		local pivot = CFrame.new(vector(mover.At))
		local parts: { BasePart } = {}
		for _, name in mover.Parts or {} do
			table.insert(parts, mesh(model, name))
		end
		for _, b in mover.Boxes or {} do
			local part = block(
				model,
				mover.Name,
				Vector3.new(b[6], b[7], b[8]),
				CFrame.new(b[3], b[4], b[5], b[9], b[10], b[11], b[12], b[13], b[14], b[15], b[16], b[17]),
				Color3.fromHex(b[1])
			)
			if b[2] then
				part.Material = Enum.Material.Neon
			end
			table.insert(parts, part)
		end
		for _, part in parts do
			part.Name = mover.Name
			part.CFrame = pivot * part.CFrame
			part:SetAttribute("Anim", mover.Kind)
			part:SetAttribute("AnimIdx", mover.Idx)
			part:SetAttribute("AnimPivot", pivot)
			if mover.Anchor then
				part:SetAttribute("AnimAnchor", vector(mover.Anchor))
			end
		end
	end
	local pad =
		block(model, "TrainPad", Vector3.new(5, 0.64, 5.8), CFrame.new(PAD_POSITION), Color3.new(1, 1, 1))
	pad.Transparency = 1
	pad.PivotOffset = CFrame.new(-PAD_POSITION)
	pad:SetAttribute("Collide", true)
	model.PrimaryPart = pad
	block(
		model,
		"PondSign",
		Vector3.new(4.6, 2.2, 0.36),
		CFrame.new(SIGN_POSITION),
		Color3.fromHex(info.Sign)
	)
	local point = block(model, "FishPoint", Vector3.one, CFrame.new(WATER_CENTER), Color3.new(1, 1, 1))
	point.Transparency = 1
	return model
end

-- Lago do nível, com a origem de montagem em (0, 0, 0): o meio do portal, frente para -Z.
function LagoBuilder.build(level: number): Model
	local index = math.clamp(level, 1, #LagosData.Ponds)
	local model = templates[index]
	if not model then
		model = template(index)
		templates[index] = model
	end
	return model:Clone()
end

return LagoBuilder
