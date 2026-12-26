--!strict
-- Monta as peças da vila inicial (praça, santuários dos pets, doca e paredões) a partir das malhas em
-- ServerStorage.MapModels e dos lugares em VilaData. As malhas não colidem: a colisão são caixas invisíveis.
-- O que é só enfeite leva a tag DetailTag, e o cliente esconde no modo desempenho (PerformanceController).

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local VilaData = require(script.Parent.VilaData)

local VilaBuilder = {}

VilaBuilder.DetailTag = "MapDetail"

local templates: { [string]: Model } = {}

local function solid(parent: Instance, size: Vector3, cf: CFrame): Part
	local part = Instance.new("Part")
	part.Name = "Solid"
	part.Size = size
	part.CFrame = cf
	part.Transparency = 1
	part.Anchored = true
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- As malhas ficam no lugar (Studio), fora do git: sem elas o MapService usa o mapa anterior.
function VilaBuilder.available(): boolean
	local folder = ServerStorage:FindFirstChild("MapModels")
	if not folder then
		warn("[VilaBuilder] ServerStorage.MapModels não existe: usando o mapa anterior")
		return false
	end
	for name, piece in VilaData.Pieces do
		for _, mesh in piece.Parts do
			if not folder:FindFirstChild(mesh) then
				warn("[VilaBuilder] falta a malha", mesh, "da peça", name, ": usando o mapa anterior")
				return false
			end
		end
	end
	return true
end

-- Uma cópia da peça, com a origem de montagem no pivô.
function VilaBuilder.piece(name: string): Model
	local template = templates[name]
	if not template then
		local folder = ServerStorage:FindFirstChild("MapModels") :: Instance
		local info = VilaData.Pieces[name]
		template = Instance.new("Model")
		template.Name = name
		for _, meshName in info.Parts do
			local mesh = (folder:FindFirstChild(meshName) :: BasePart):Clone()
			local suffix = string.match(meshName, "__(.+)$") or ""
			if string.sub(suffix, 1, 1) == "d" then
				CollectionService:AddTag(mesh, VilaBuilder.DetailTag)
			end
			local glow = VilaData.Glow[(string.gsub(suffix, "^d_", ""))]
			if glow then
				mesh.Color = Color3.fromHex(glow)
			end
			if VilaData.Decor[name] then
				mesh.CastShadow = false -- sombra de florzinha custa caro e quase não se vê
			end
			mesh.Parent = template
		end
		for _, s in info.Solid do
			solid(
				template,
				Vector3.new(s[4], s[5], s[6]),
				CFrame.new(s[1], s[2], s[3]) * CFrame.Angles(0, math.rad(s[7]), 0)
			)
		end
		template.WorldPivot = CFrame.new()
		if VilaData.Decor[name] then
			CollectionService:AddTag(template, VilaBuilder.DetailTag)
		end
		templates[name] = template
	end
	return template:Clone()
end

-- Põe todas as peças no lugar. Os santuários ficam com o MapService (um por jogador). onPiece recebe cada
-- peça já posicionada, para o MapService pendurar as funções do jogo (lojas, placar, doca).
function VilaBuilder.build(parent: Instance, onPiece: (name: string, model: Model) -> ())
	for _, place in VilaData.Places do
		local name: string = place[1]
		if string.sub(name, 1, 9) == "Santuario" then
			continue
		end
		local model = VilaBuilder.piece(name)
		if place[6] ~= 1 then
			model:ScaleTo(place[6])
		end
		model:PivotTo(CFrame.new(place[2], place[3], place[4]) * CFrame.Angles(0, math.rad(place[5]), 0))
		model.Parent = parent
		onPiece(name, model)
	end
end

-- Cor de cristal do santuário de cada cercado (1 a 12), na ordem da cena.
function VilaBuilder.sanctuary(index: number): Model
	local count = 0
	for _, place in VilaData.Places do
		if string.sub(place[1], 1, 9) == "Santuario" then
			count += 1
			if count == index then
				return VilaBuilder.piece(place[1])
			end
		end
	end
	return VilaBuilder.piece("SantuarioT")
end

return VilaBuilder
