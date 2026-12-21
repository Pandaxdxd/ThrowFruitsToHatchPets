"""Gera tools/studio/ImportEpicPets.lua a partir de assets/characters/epic_v2/epic_pets_meta.json.

Uso (na raiz do repositório):  python tools/studio/gen_import_pets.py
O .lua gerado é colado na Command Bar do Roblox Studio depois de importar os zone_*.glb.
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
META = ROOT / "assets" / "characters" / "epic_v2" / "epic_pets_meta.json"
OUT = Path(__file__).resolve().parent / "ImportEpicPets.lua"

TEMPLATE = """-- GERADO por tools/studio/gen_import_pets.py (não edite à mão). {count} pets, {meshes} malhas.
-- 1) Importe os 15 assets/characters/epic_v2/zones/zone_*.glb pelo 3D Importer (para o Workspace).
-- 2) Cole este arquivo inteiro na Command Bar e aperte Enter.
-- Separa as malhas <id>_<cor> em ReplicatedStorage.CharacterModels.<id> (troca os antigos), põe cada pet
-- no centro (X = Z = 0, pés em Y = 0) e aplica a cor e o Neon do epic_pets_meta.json.
local M = {{
{rows}
}}
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local recording = ChangeHistoryService:TryBeginRecording("ImportEpicPets")
local folder = ReplicatedStorage:FindFirstChild("CharacterModels")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "CharacterModels"
	folder.Parent = ReplicatedStorage
end
local function meshName(part)
	for _, name in {{ part.Name, part.Parent and part.Parent.Name or "" }} do
		local clean = string.gsub(name, "%.%d+$", "")
		if M[clean] then
			return clean
		end
	end
	return nil
end
local groups, containers, seen = {{}}, {{}}, {{}}
for _, part in workspace:GetDescendants() do
	if part:IsA("BasePart") then
		local name = meshName(part)
		if name then
			if seen[name] then
				warn("[ImportEpicPets] malha repetida (importou duas vezes?):", part:GetFullName())
			else
				seen[name] = true
				local id = M[name][1]
				groups[id] = groups[id] or {{}}
				table.insert(groups[id], part)
				local top = part
				while top.Parent and top.Parent ~= workspace do
					top = top.Parent
				end
				containers[top] = true
			end
		end
	end
end
local done, missing = 0, 0
for id, parts in groups do
	local model = Instance.new("Model")
	model.Name = id
	local minV, maxV = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, part in parts do
		local info = M[meshName(part)]
		part.Name = string.gsub(meshName(part), "^" .. id .. "_", "")
		part.Color = Color3.fromHex(info[2])
		part.Material = if info[3] then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if part:IsA("MeshPart") then
			part.TextureID = ""
		end
		for _, child in part:GetChildren() do
			if child:IsA("SurfaceAppearance") or child:IsA("Decal") or child:IsA("Texture") then
				child:Destroy()
			end
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = model
		local cf, half = part.CFrame, part.Size / 2
		for _, sx in {{ -1, 1 }} do
			for _, sy in {{ -1, 1 }} do
				for _, sz in {{ -1, 1 }} do
					local p = cf:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
					minV, maxV = minV:Min(p), maxV:Max(p)
				end
			end
		end
	end
	local shift = Vector3.new(-(minV.X + maxV.X) / 2, -minV.Y, -(minV.Z + maxV.Z) / 2)
	for _, part in parts do
		part.CFrame = part.CFrame + shift
	end
	model.PrimaryPart = parts[1]
	model.WorldPivot = CFrame.new()
	local old = folder:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	model.Parent = folder
	done += 1
end
for top in containers do
	if #top:GetDescendants() == 0 or not top:FindFirstChildWhichIsA("BasePart", true) then
		top:Destroy()
	end
end
for name in M do
	if not seen[name] then
		missing += 1
	end
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(string.format("[ImportEpicPets] %d pets em ReplicatedStorage.CharacterModels; %d malhas não encontradas.", done, missing))
"""


def main() -> None:
    meta = json.loads(META.read_text(encoding="utf-8"))
    rows = []
    for pet_id, pet in meta["pets"].items():
        for mesh, info in pet["meshes"].items():
            neon = "true" if info.get("neon") else "false"
            rows.append(f'\t["{mesh}"] = {{ "{pet_id}", "{info["hex"]}", {neon} }},')
    OUT.write_text(
        TEMPLATE.format(count=len(meta["pets"]), meshes=len(rows), rows="\n".join(rows)),
        encoding="utf-8",
        newline="\n",
    )
    print(f"{OUT} ({len(meta['pets'])} pets, {len(rows)} malhas)")


if __name__ == "__main__":
    main()
