--!strict
-- Desenha os personagens equipados de TODOS os jogadores dentro do cercado de cada um. Eles passeiam
-- devagar pelo cercado (andam até um ponto aleatório, param, escolhem outro).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared.Characters)
local CharacterFactory = require(Shared.Factories.CharacterFactory)

local PenController = {}

type Walker = {
	model: Model,
	groundOffset: number,
	position: Vector3,
	target: Vector3,
	facing: Vector3,
	pause: number,
	speed: number,
	phase: number,
}
type Entry = { key: string, walkers: { Walker }, connections: { RBXScriptConnection } }

local entries: { [Player]: Entry } = {}
local rng = Random.new()
local MARGIN = 4

local function folder(): Instance
	local existing = Workspace:FindFirstChild("Followers")
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Followers"
	created.Parent = Workspace
	return created
end

local function decode(raw: any): { string }
	if type(raw) ~= "string" or raw == "" then
		return {}
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if ok and type(decoded) == "table" then
		local list = {}
		for _, id in decoded do
			if type(id) == "string" and Characters.get(id) then
				table.insert(list, id)
			end
		end
		return list
	end
	return {}
end

local function penFloor(player: Player): BasePart?
	local index = player:GetAttribute("PenIndex")
	local map = Workspace:FindFirstChild("Map")
	local pens = map and map:FindFirstChild("Pens")
	local pen = pens and typeof(index) == "number" and pens:FindFirstChild("Pen_" .. index)
	local floor = pen and pen:FindFirstChild("Floor")
	return if floor and floor:IsA("BasePart") then floor else nil
end

local function randomPoint(floor: BasePart): Vector3
	local half = floor.Size / 2 - Vector3.new(MARGIN, 0, MARGIN)
	local local_ = Vector3.new(rng:NextNumber(-half.X, half.X), 0, rng:NextNumber(-half.Z, half.Z))
	local world = floor.CFrame:PointToWorldSpace(local_)
	return Vector3.new(world.X, floor.Position.Y + floor.Size.Y / 2, world.Z)
end

local function clear(entry: Entry)
	for _, walker in entry.walkers do
		walker.model:Destroy()
	end
	entry.walkers = {}
end

local function refresh(player: Player)
	local entry = entries[player]
	if not entry then
		return
	end
	local raw = player:GetAttribute("EquippedIds")
	local index = player:GetAttribute("PenIndex")
	local key = (if type(raw) == "string" then raw else "") .. "|" .. tostring(index)
	if key == entry.key then
		return
	end
	local floor = penFloor(player)
	if not floor then
		return -- cercado ainda não chegou (streaming); tenta de novo depois
	end
	entry.key = key
	clear(entry)
	for i, id in decode(raw) do
		local model = CharacterFactory.create(id, { showName = true })
		local rootPart = model.PrimaryPart :: BasePart
		rootPart.Anchored = true
		model.Name = player.Name .. "_" .. id
		local def = Characters.get(id)
		local start = randomPoint(floor)
		local walker: Walker = {
			model = model,
			groundOffset = if def and def.Body == "beast" then 1.75 else 1.6,
			position = start,
			target = randomPoint(floor),
			facing = Vector3.new(0, 0, -1),
			pause = rng:NextNumber(0, 2),
			speed = rng:NextNumber(3.5, 5.5),
			phase = i * 0.9,
		}
		model:PivotTo(CFrame.new(start + Vector3.new(0, walker.groundOffset, 0)))
		model.Parent = folder()
		table.insert(entry.walkers, walker)
	end
end

local function track(player: Player)
	if entries[player] then
		return
	end
	local entry: Entry = { key = "__none__", walkers = {}, connections = {} }
	entries[player] = entry
	table.insert(
		entry.connections,
		player:GetAttributeChangedSignal("EquippedIds"):Connect(function()
			refresh(player)
		end)
	)
	table.insert(
		entry.connections,
		player:GetAttributeChangedSignal("PenIndex"):Connect(function()
			refresh(player)
		end)
	)
	refresh(player)
end

local function untrack(player: Player)
	local entry = entries[player]
	if entry then
		clear(entry)
		for _, connection in entry.connections do
			connection:Disconnect()
		end
		entries[player] = nil
	end
end

function PenController:Init()
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(untrack)
	for _, player in Players:GetPlayers() do
		track(player)
	end

	-- Tenta de novo quem ainda não tem cercado carregado
	task.spawn(function()
		while true do
			task.wait(1)
			for player in entries do
				refresh(player)
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		for player, entry in entries do
			local floor = if #entry.walkers > 0 then penFloor(player) else nil
			if not floor then
				continue
			end
			for _, walker in entry.walkers do
				local moving = false
				if walker.pause > 0 then
					walker.pause -= dt
				else
					local offset = walker.target - walker.position
					local flat = Vector3.new(offset.X, 0, offset.Z)
					local step = walker.speed * dt
					if flat.Magnitude <= step then
						walker.position = walker.target
						walker.target = randomPoint(floor)
						walker.pause = rng:NextNumber(1, 3.5)
					else
						walker.facing = flat.Unit
						walker.position += flat.Unit * step
						moving = true
					end
				end
				local hop = if moving then math.abs(math.sin(now * 9 + walker.phase)) * 0.6 else 0
				local bob = math.sin(now * 2.5 + walker.phase) * 0.15
				local position = walker.position + Vector3.new(0, walker.groundOffset + 0.3 + hop + bob, 0)
				local target = CFrame.lookAt(position, position + walker.facing)
				local current = walker.model:GetPivot()
				walker.model:PivotTo(current:Lerp(target, math.clamp(dt * 10, 0, 1)))
			end
		end
	end)
end

return PenController
