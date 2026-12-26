-- Command Bar (Edit): organiza as malhas dos lagos de treino e dos peixes.
-- Antes: suba assets/map/lagos.glb como Model e insira no Workspace com o nome "lagos_import".
-- Lagos vão para ServerStorage.PondModels; peixes para ReplicatedStorage.FishModels (o cliente é quem monta o peixe).
-- O atlas de cores (assets/map/lagos_atlas.png, tirado do glb) vai como Image à parte: a textura que o importador
-- cria às vezes sai sem conteúdo e as malhas ficam cinza. Se as cores mudarem, suba de novo e troque o id.
local ATLAS = "rbxassetid://87093360359852"
local m = workspace.lagos_import
local function part(h)
	return if h:IsA("BasePart") then h else h:FindFirstChildWhichIsA("BasePart", true)
end
local a, x, y = part(m.Marco0), part(m.MarcoX), part(m.MarcoY)
local origin = CFrame.fromMatrix(
	a.Position - Vector3.new(0, a.Size.Y / 2, 0),
	-(x.Position - a.Position).Unit,
	Vector3.yAxis,
	(y.Position - a.Position).Unit
)
local GLOW = { lamp = true, gT = true, gP = true, gV = true, gG = true, gW = true }
for _, k in { "gL", "gO", "gY", "gC", "gM", "gI" } do
	GLOW[k] = true
end
local ponds, fish = Instance.new("Folder"), Instance.new("Folder")
ponds.Name, fish.Name = "PondModels", "FishModels"
for _, holder in m:GetChildren() do
	local source = part(holder)
	if source and holder.Name:sub(1, 5) ~= "Marco" then
		local mesh = source:Clone()
		mesh:ClearAllChildren()
		mesh.Name = holder.Name
		mesh.CFrame = origin:ToObjectSpace(source.CFrame)
		mesh.Anchored, mesh.Massless = true, true
		mesh.CanCollide, mesh.CanQuery, mesh.CanTouch = false, false, false
		mesh.CollisionFidelity = Enum.CollisionFidelity.Box
		local suffix = (holder.Name:match("__(.+)$") or ""):gsub("^d_", "")
		if GLOW[suffix] then
			mesh.Material, mesh.TextureID, mesh.CastShadow = Enum.Material.Neon, "", false
		else
			mesh.Material, mesh.Color, mesh.TextureID = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), ATLAS
		end
		mesh.Parent = if holder.Name:sub(1, 5) == "Peixe" then fish else ponds
	end
end
for folder, place in { [ponds] = game:GetService("ServerStorage"), [fish] = game:GetService("ReplicatedStorage") } do
	local old = place:FindFirstChild(folder.Name)
	if old then
		old:Destroy()
	end
	folder.Parent = place
end
m:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("Lagos de treino")
print("PondModels:", #ponds:GetChildren(), "FishModels:", #fish:GetChildren())
