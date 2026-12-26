-- Command Bar (Edit): organiza as malhas da vila em ServerStorage.MapModels.
-- Antes: suba assets/map/vila.glb como Model e insira no Workspace com o nome "vila_import".
-- Os cubos Marco0/MarcoX/MarcoY do arquivo dizem onde ficam a origem e os eixos.
local m = workspace.vila_import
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
local storage = game:GetService("ServerStorage")
local old = storage:FindFirstChild("MapModels")
if old then
	old:Destroy()
end
local GLOW = { lamp = true, gT = true, gP = true, gV = true, gG = true, gW = true }
local folder = Instance.new("Folder")
folder.Name = "MapModels"
local count = 0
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
			mesh.Material, mesh.Color = Enum.Material.SmoothPlastic, Color3.new(1, 1, 1)
		end
		mesh.Parent = folder
		count += 1
	end
end
folder.Parent = storage
m:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("MapModels da vila")
print("MapModels:", count, "malhas")
