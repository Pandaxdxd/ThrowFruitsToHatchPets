--!strict
-- Ovos do mar. Não há ovos soltos boiando: quando a isca de alguém cai na água, um ovo da área onde ela
-- caiu surge debaixo dela e morde. Captura, ovo que escapa (afunda) e o Ovo Celestial (contribuições).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EggFactory = require(Shared.Factories.EggFactory)
local Zones = require(Shared.Zones)

local HatchService = require(script.Parent.HatchService)

local EggService = {}

export type Contribution = { feed: number, luckWeighted: number }

export type EggState = {
	Id: string,
	Model: Model,
	ZoneId: string,
	FeedRequired: number,
	FeedCurrent: number,
	Contributions: { [Player]: Contribution },
	Active: boolean,
	IsEvent: boolean,
	Scale: number,
	Radius: number, -- raio vertical (metade da altura)
	HorizontalRadius: number,
	Center: Vector3,
	HookedBy: Player?,
	SwimToken: number,
	OnHatch: ((EggState) -> ())?,
	OnFed: ((EggState) -> ())?,
}

export type CreateOptions = {
	scale: number?,
	feedRequired: number?,
	isEvent: boolean?,
	onHatch: ((EggState) -> ())?,
	onFed: ((EggState) -> ())?,
}

local eggs: { [string]: EggState } = {}
local counter = 0
local rng = Random.new()

local FLOAT_FRACTION = 0.45 -- quanto do raio fica acima da água

local function eggsFolder(): Instance
	return Workspace:FindFirstChild("Eggs") or Workspace
end

function EggService:GetEgg(eggId: string): EggState?
	return eggs[eggId]
end

function EggService:GetEggs(): { [string]: EggState }
	return eggs
end

-- Cria um ovo boiando com a base na superfície (surfacePosition = ponto na água).
function EggService:CreateEgg(zoneId: string, surfacePosition: Vector3, options: CreateOptions?): EggState
	local opts: CreateOptions = options or {}
	local zone = Zones.get(zoneId) or Zones.List[1]
	local scale = opts.scale or zone.EggScale
	counter += 1
	local eggId = "egg_" .. counter

	local model = EggFactory.create(zone.Id, scale, true)
	local radius = EggFactory.radius(scale)
	local center = surfacePosition + Vector3.new(0, radius * FLOAT_FRACTION, 0)
	model:PivotTo(CFrame.new(center) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	local feedRequired = opts.feedRequired or 1
	model.Name = eggId
	model:SetAttribute("EggId", eggId)
	model:SetAttribute("ZoneId", zone.Id)
	model:SetAttribute("EggNameKey", zone.EggNameKey)
	model:SetAttribute("FeedRequired", feedRequired)
	model:SetAttribute("FeedCurrent", 0)
	model:SetAttribute("IsEvent", opts.isEvent == true)
	model:SetAttribute("Radius", radius)
	model:SetAttribute("HorizontalRadius", radius / 1.3)
	model:SetAttribute("HookedBy", 0)
	model:SetAttribute("Capturing", false)
	model:SetAttribute("Active", true)
	EggFactory.setProgress(model, 0, feedRequired)

	local state: EggState = {
		Id = eggId,
		Model = model,
		ZoneId = zone.Id,
		FeedRequired = feedRequired,
		FeedCurrent = 0,
		Contributions = {},
		Active = true,
		IsEvent = opts.isEvent == true,
		Scale = scale,
		Radius = radius,
		HorizontalRadius = radius / 1.3,
		Center = center,
		HookedBy = nil,
		SwimToken = 0,
		OnHatch = opts.onHatch,
		OnFed = opts.onFed,
	}
	eggs[eggId] = state

	-- Sobe da água ao nascer
	local finalPivot = model:GetPivot()
	local depth = radius * 1.6
	model:PivotTo(finalPivot * CFrame.new(0, -depth, 0))
	model.Parent = eggsFolder()
	task.spawn(function()
		for i = 1, 15 do
			if state.SwimToken ~= 0 then
				return
			end
			local alpha = i / 15
			model:PivotTo(finalPivot * CFrame.new(0, -depth * (1 - alpha) ^ 2, 0))
			task.wait(0.03)
		end
		if state.SwimToken == 0 then
			model:PivotTo(finalPivot)
		end
	end)
	return state
end

-- Remove o ovo (sem chocar). flyAway = sobe e some.
function EggService:RemoveEgg(state: EggState, flyAway: boolean?)
	state.Active = false
	state.SwimToken += 1
	eggs[state.Id] = nil
	local model = state.Model
	model:SetAttribute("Active", false)
	model:SetAttribute("Capturing", true)
	if flyAway then
		task.spawn(function()
			local start = model:GetPivot()
			for i = 1, 60 do
				model:PivotTo(start * CFrame.new(0, i * i * 0.05, 0) * CFrame.Angles(0, i * 0.08, 0))
				task.wait(1 / 30)
			end
			model:Destroy()
		end)
	else
		model:Destroy()
	end
end

local function burst(state: EggState)
	local model = state.Model
	local shell = model.PrimaryPart
	local emitter = shell and shell:FindFirstChild("Burst") :: ParticleEmitter?
	if shell and emitter then
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Transparency = 1
				descendant.CanCollide = false
			elseif
				descendant:IsA("BillboardGui")
				or descendant:IsA("PointLight")
				or (descendant:IsA("ParticleEmitter") and descendant ~= emitter)
			then
				(descendant :: any).Enabled = false
			end
		end
		emitter:Emit(if state.IsEvent then 200 else 70)
		task.wait(1.5)
	end
	model:Destroy()
end

-- Ovo é puxado para fora d'água em direção ao pescador e explode.
local function pullAndBurst(state: EggState, toward: Vector3?)
	local model = state.Model
	state.SwimToken += 1
	model:SetAttribute("Active", false)
	model:SetAttribute("Capturing", true)
	local start = model:GetPivot()
	if toward then
		local target = Vector3.new(toward.X, toward.Y + 6, toward.Z)
		local steps = 24
		for i = 1, steps do
			local t = i / steps
			local eased = 1 - (1 - t) ^ 2
			local position = start.Position:Lerp(target, eased * 0.9)
				+ Vector3.new(0, math.sin(t * math.pi) * (8 + state.Radius), 0)
			model:PivotTo(CFrame.new(position) * start.Rotation * CFrame.Angles(t * 3, 0, t))
			task.wait(0.03)
		end
	else
		for i = 1, 18 do
			local strength = 0.03 + i * 0.012
			model:PivotTo(
				start
					* CFrame.Angles(
						rng:NextNumber(-strength, strength),
						0,
						rng:NextNumber(-strength, strength)
					)
			)
			task.wait(0.03)
		end
	end
	burst(state)
end

-- Ovo que escapou: afunda e some.
function EggService:Sink(state: EggState)
	if not eggs[state.Id] then
		return
	end
	state.Active = false
	state.SwimToken += 1
	eggs[state.Id] = nil
	local model = state.Model
	model:SetAttribute("Active", false)
	task.spawn(function()
		local start = model:GetPivot()
		local depth = state.Radius * 2.5
		for i = 1, 20 do
			local t = i / 20
			model:PivotTo(start * CFrame.new(0, -depth * t * t, 0) * CFrame.Angles(0, 0, t * 0.6))
			task.wait(0.03)
		end
		model:Destroy()
	end)
end

-- Reserva o ovo para o jogador. O Ovo Celestial aceita vários pescadores ao mesmo tempo.
function EggService:TryHook(eggId: string, player: Player): boolean
	local state = eggs[eggId]
	if not state or not state.Active then
		return false
	end
	if state.IsEvent then
		return true
	end
	if state.HookedBy and state.HookedBy ~= player and state.HookedBy.Parent then
		return false
	end
	state.HookedBy = player
	state.Model:SetAttribute("HookedBy", player.UserId)
	return true
end

function EggService:Release(eggId: string, player: Player)
	local state = eggs[eggId]
	if state and state.HookedBy == player then
		state.HookedBy = nil
		state.Model:SetAttribute("HookedBy", 0)
	end
end

function EggService:IsAvailable(eggId: string, player: Player): boolean
	local state = eggs[eggId]
	if not state or not state.Active then
		return false
	end
	return state.IsEvent or state.HookedBy == nil or state.HookedBy == player or not state.HookedBy.Parent
end

-- Ovo que morde a isca: surge da água logo atrás dela (só existe enquanto alguém pesca).
function EggService:SpawnForBait(zoneId: string, bait: Vector3, direction: Vector3, player: Player): EggState?
	local zone = Zones.get(zoneId)
	if not zone or zone.Id == Zones.Event.Id then
		return nil
	end
	local radius = EggFactory.radius(zone.EggScale) / 1.3
	local point = bait + direction * (radius + 1.5)
	local state = EggService:CreateEgg(zone.Id, Vector3.new(point.X, Zones.WaterLevel, point.Z))
	state.HookedBy = player
	state.Model:SetAttribute("HookedBy", player.UserId)
	local look = Vector3.new(-direction.X, 0, -direction.Z)
	if look.Magnitude > 0.01 then
		local pivot = state.Model:GetPivot()
		state.Model:PivotTo(CFrame.lookAt(pivot.Position, pivot.Position + look.Unit))
	end
	return state
end

-- Captura um ovo normal fisgado pelo jogador: rola o personagem e o ovo some.
function EggService:Capture(eggId: string, player: Player, luck: number, origin: Vector3?): boolean
	local state = eggs[eggId]
	if not state or not state.Active or state.IsEvent or state.HookedBy ~= player then
		return false
	end
	state.Active = false
	eggs[eggId] = nil
	task.spawn(function()
		HatchService:Roll(player, state.ZoneId, luck)
	end)
	task.spawn(pullAndBurst, state, origin)
	return true
end

-- Contribuição no Ovo Celestial (1 por captura bem-sucedida).
function EggService:Feed(eggId: string, player: Player, amount: number, luck: number)
	local state = eggs[eggId]
	if not state or not state.Active or amount <= 0 then
		return
	end
	local contribution = state.Contributions[player]
	if not contribution then
		contribution = { feed = 0, luckWeighted = 0 }
		state.Contributions[player] = contribution
	end
	local applied = math.min(amount, state.FeedRequired - state.FeedCurrent)
	contribution.feed += applied
	contribution.luckWeighted += applied * luck
	state.FeedCurrent = math.min(state.FeedRequired, state.FeedCurrent + applied)
	state.Model:SetAttribute("FeedCurrent", state.FeedCurrent)
	EggFactory.setProgress(state.Model, state.FeedCurrent, state.FeedRequired)
	if state.OnFed then
		task.spawn(state.OnFed, state)
	end
	if state.FeedCurrent >= state.FeedRequired then
		state.Active = false
		eggs[state.Id] = nil
		if state.OnHatch then
			task.spawn(state.OnHatch, state)
		end
		task.spawn(pullAndBurst, state, nil)
	end
end

function EggService:Init()
	Players.PlayerRemoving:Connect(function(player)
		for _, state in eggs do
			state.Contributions[player] = nil
			if state.HookedBy == player then
				state.HookedBy = nil
				state.Model:SetAttribute("HookedBy", 0)
			end
		end
	end)
end

return EggService
