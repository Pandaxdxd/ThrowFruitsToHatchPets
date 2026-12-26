--!strict
-- Animações ambientes em tempo real dos 14 Lagos de Treinamento (Workspace.Map.Ponds):
--   • Água correndo e ondulando em TODOS os 14 níveis (Water + WaterWave1..4 + espumas + estrelas).
--   • Monumentos e props vivos em cada nível (bolhas no Pântano Nv.1, pétalas Sakura Nv.3, lótus Nv.4,
--     pérola levitando Nv.5, ponta da pirâmide Nv.6, esporos em espiral Nv.7, pirulito girando Nv.8,
--     fumaça e brasas do vulcão Nv.9, cristal glacial e neve Nv.10, cubo holográfico girando + cubos
--     orbitando Nv.11, tridente flutuante Nv.12, planeta com anéis + orbes Nv.13, halo celestial + nuvens Nv.14).
--
-- Contrato AGENTS.md §5:
--   - Não roda sozinho: o backend (WorldController) chama TrainingPondVFX.Create() e guarda o handle com Destroy().
--   - Atualiza a até 30 Hz com um único workspace:BulkMoveTo por passo, só nos lagos perto da câmera.
--   - Nunca troca cor a cada quadro e acompanha upgrades dinâmicos (ChildAdded / ChildRemoved em Map.Ponds).

-- Lagos em malhas (servidor: Map/LagoBuilder): cada peça que se mexe traz os atributos Anim (movimento),
-- AnimIdx, AnimPivot (centro do movimento, em relação ao lago) e AnimAnchor. Os lagos antigos vão pelo nome.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TrainingPondVFX = {}

local UPDATE_INTERVAL = 1 / 30 -- 30 Hz (orçamento mobile AGENTS.md §5)
local MAX_DISTANCE = 170 -- lago mais longe que isso da câmera fica parado

type AnimEntry = {
	part: BasePart,
	base: CFrame,
	rel: CFrame?, -- lugar da peça em relação ao centro do movimento (base)
	kind: string,
	idx: number,
	anchor: Vector3?,
}

type PondState = {
	model: Model,
	phase: number,
	entries: { AnimEntry },
	position: Vector3,
	added: RBXScriptConnection?,
}

local function collectPond(pond: Model): PondState
	local entries: { AnimEntry } = {}
	local index = tonumber(pond:GetAttribute("PenIndex")) or 1

	local function add(part: BasePart, kind: string, idx: number, anchor: Vector3?)
		table.insert(entries, {
			part = part,
			base = part.CFrame,
			kind = kind,
			idx = idx,
			anchor = anchor,
		})
	end

	-- Pivôs de grupos rígidos (planeta + anel, tridente, lótus + vitória-régia, cubo + orbes)
	local water = pond:FindFirstChild("Water")
	local waterCenter = if water and water:IsA("BasePart") then water.Position else Vector3.zero
	local planet = pond:FindFirstChild("CosmicPlanet")
	local planetCenter = if planet and planet:IsA("BasePart") then planet.Position else Vector3.zero
	local tridentShaft = pond:FindFirstChild("TridentShaft")
	local tridentCenter = if tridentShaft and tridentShaft:IsA("BasePart")
		then tridentShaft.Position
		else Vector3.zero
	local holoCube = pond:FindFirstChild("HoloCube")
	local holoCenter = if holoCube and holoCube:IsA("BasePart") then holoCube.Position else Vector3.zero
	local lily = pond:FindFirstChild("LilyPad")
	local lilyCenter = if lily and lily:IsA("BasePart") then lily.Position else Vector3.zero
	local lolHead = pond:FindFirstChild("LollipopHead")
	local lolCenter = if lolHead and lolHead:IsA("BasePart") then lolHead.Position else Vector3.zero

	local origin = pond:GetPivot()
	local function addMesh(child: Instance): boolean
		local kind = child:GetAttribute("Anim")
		local pivot = child:GetAttribute("AnimPivot")
		if not child:IsA("BasePart") or type(kind) ~= "string" or typeof(pivot) ~= "CFrame" then
			return false
		end
		local anchor = child:GetAttribute("AnimAnchor")
		local base = origin * pivot
		table.insert(entries, {
			part = child,
			base = base,
			rel = base:ToObjectSpace(child.CFrame),
			kind = kind,
			idx = tonumber(child:GetAttribute("AnimIdx")) or 1,
			anchor = if typeof(anchor) == "Vector3" then origin * anchor else nil,
		})
		return true
	end

	for _, child in pond:GetChildren() do
		if not child:IsA("BasePart") or addMesh(child) then
			continue
		end
		local name = child.Name

		-- Água comum a todos os 14 níveis
		if name == "Water" then
			add(child, "waterBody", 1)
		elseif string.sub(name, 1, 9) == "WaterWave" then
			add(child, "waterWave", tonumber(string.sub(name, 10)) or 1, waterCenter)
		elseif name == "WaterFoamL" then
			add(child, "waterFoam", -1)
		elseif name == "WaterFoamR" then
			add(child, "waterFoam", 1)
		elseif string.sub(name, 1, 9) == "WaterStar" then
			add(child, "waterStar", tonumber(string.sub(name, 10)) or 1)
		elseif string.sub(name, 1, 10) == "CornerGlow" then
			add(child, "lampBob", tonumber(string.sub(name, 11)) or 1)
		elseif string.sub(name, 1, 7) == "PadLamp" then
			add(child, "lampBob", (tonumber(string.sub(name, 8)) or 1) + 4)
		-- Nv. 1: Pântano
		elseif string.sub(name, 1, 11) == "SwampBubble" then
			add(child, "bubble", tonumber(string.sub(name, 12)) or 1)
		elseif string.sub(name, 1, 9) == "ReedStalk" then
			add(child, "sway", tonumber(string.sub(name, 10)) or 1)
		elseif string.sub(name, 1, 7) == "ReedTip" then
			add(child, "swayTip", tonumber(string.sub(name, 8)) or 1)
		-- Nv. 2: Riacho
		elseif name == "CrateFloat" then
			add(child, "bounce", 1)
		elseif name == "LanternGlow" then
			add(child, "lampBob", 1)
		-- Nv. 3: Sakura
		elseif name == "Petal1" or name == "Petal2" then
			add(child, "waterDrift", tonumber(string.sub(name, 6)) or 1)
		elseif string.sub(name, 1, 9) == "FallPetal" then
			add(child, "fallPetal", tonumber(string.sub(name, 10)) or 1)
		-- Nv. 4: Bambu
		elseif name == "LilyPad" or name == "LotusFlower" then
			add(child, "lilyGroup", 1, lilyCenter)
		elseif string.sub(name, 1, 10) == "BambooLeaf" then
			add(child, "swayTip", tonumber(string.sub(name, 11)) or 1)
		-- Nv. 5: Corais
		elseif name == "GiantPearl" then
			add(child, "spinFloat", 1)
		-- Nv. 6: Oásis
		elseif name == "PyrCapstone" then
			add(child, "spinFloat", 2)
		elseif name == "PalmLeavesX" or name == "PalmLeavesZ" then
			add(child, "palmSway", 1)
		-- Nv. 7: Cogumelo
		elseif name == "GlowCap" then
			add(child, "lampBob", 2)
		elseif string.sub(name, 1, 5) == "Spore" then
			add(child, "spore", tonumber(string.sub(name, 6)) or 1)
		-- Nv. 8: Doce
		elseif name == "CandyCrest" then
			add(child, "lampBob", 3)
		elseif name == "LollipopHead" or name == "LollipopSwirl" then
			add(child, "lollipopSpin", 1, lolCenter)
		-- Nv. 9: Vulcão
		elseif string.sub(name, 1, 9) == "VolcSmoke" then
			add(child, "smoke", tonumber(string.sub(name, 10)) or 1)
		elseif string.sub(name, 1, 9) == "VolcEmber" then
			add(child, "ember", tonumber(string.sub(name, 10)) or 1)
		-- Nv. 10: Glacial
		elseif name == "IceCrystal" then
			add(child, "spinFloat", 3)
		elseif string.sub(name, 1, 9) == "SnowFlake" then
			add(child, "snow", tonumber(string.sub(name, 10)) or 1)
		-- Nv. 11: Neon Cyber (Cubo holográfico + 2 orbes)
		elseif name == "HoloCube" then
			add(child, "tumbleFloat", 1)
		elseif string.sub(name, 1, 7) == "HoloOrb" then
			add(child, "orbitCube", tonumber(string.sub(name, 8)) or 1, holoCenter)
		-- Nv. 12: Abissal (Tridente completo)
		elseif string.sub(name, 1, 7) == "Trident" then
			add(child, "tridentGroup", 1, tridentCenter)
		-- Nv. 13: Cósmico (Planeta + anel + orbes lunares)
		elseif name == "CosmicPlanet" or name == "PlanetRing" then
			add(child, "planetGroup", 1, planetCenter)
		elseif string.sub(name, 1, 8) == "LunarOrb" then
			add(child, "spinFloat", (tonumber(string.sub(name, 9)) or 1) + 4)
		-- Nv. 14: Celestial (Halo + nuvens)
		elseif name == "CelestialHalo" then
			add(child, "tumbleFloat", 2)
		elseif name == "CloudLow" or name == "CloudTop" then
			add(child, "cloudBob", 1)
		end
	end

	return {
		model = pond,
		phase = index * 0.73,
		entries = entries,
		position = origin.Position,
		-- peça que chega depois do lago (o servidor manda aos poucos)
		added = pond.ChildAdded:Connect(addMesh),
	}
end

local function evaluateCFrame(e: AnimEntry, t: number): CFrame
	local b = e.base
	local k = e.kind
	local idx = e.idx

	if k == "waterBody" then
		return b * CFrame.new(0, math.sin(t * 2.4) * 0.04, 0)
	elseif k == "waterWave" then
		local center = e.anchor or b.Position
		local u = (t * 0.32 + (idx - 1) * 0.25) % 1
		local x = center.X - 3.6 + u * 7.2
		local z = b.Position.Z + math.sin(t * 2.0 + idx) * 0.22
		local y = b.Position.Y + math.sin(t * 3.5 + idx * 1.4) * 0.05
		return CFrame.new(x, y, z)
	elseif k == "waterFoam" then
		return b * CFrame.new(idx * math.sin(t * 3.2) * 0.08, math.sin(t * 2.4) * 0.04, 0)
	elseif k == "waterStar" then
		local dy = math.abs(math.sin(t * 2.1 + idx * 1.1)) * 0.65
		local dz = math.sin(t * 0.9 + idx * 2.1) * 0.35
		return (b + Vector3.new(0, dy, dz)) * CFrame.Angles(0, t * 1.4 + idx, 0)
	elseif k == "lampBob" then
		return b + Vector3.new(0, math.sin(t * 3.2 + idx) * 0.1, 0)
	elseif k == "bubble" then
		local u = (t * 0.85 + (idx - 1) * 0.25) % 1
		return b + Vector3.new(math.sin(t * 2.5 + idx) * 0.18, u * 1.5, math.cos(t * 2.0 + idx) * 0.15)
	elseif k == "sway" then
		return b * CFrame.Angles(0, 0, math.sin(t * 2.3 + idx) * 0.09)
	elseif k == "swayTip" then
		return b
			* CFrame.new(math.sin(t * 2.3 + idx) * 0.16, 0, 0)
			* CFrame.Angles(0, 0, math.sin(t * 2.3 + idx) * 0.09)
	elseif k == "bounce" then
		return b + Vector3.new(0, math.abs(math.sin(t * 3.2)) * 0.32, 0)
	elseif k == "waterDrift" then
		local dx = math.sin(t * 1.2 + idx * 2) * 0.85
		local dz = math.cos(t * 1.0 + idx) * 0.45
		return (b + Vector3.new(dx, math.sin(t * 2.6 + idx) * 0.04, dz)) * CFrame.Angles(0, t * 0.8 + idx, 0)
	elseif k == "fallPetal" then
		local u = (t * 0.42 + (idx - 1) * 0.33) % 1
		return (b + Vector3.new(-u * 4.4, -u * 4.1, -u * 2.6 + math.sin(t * 3 + idx) * 0.45))
			* CFrame.Angles(t * 1.4 + idx, t * 2.2, 0)
	elseif k == "lilyGroup" then
		local c = e.anchor or b.Position
		local rel = b.Position - c
		local groupCF = CFrame.new(
			c + Vector3.new(math.sin(t * 1.1) * 0.55, math.sin(t * 2.6) * 0.06, math.cos(t * 0.9) * 0.38)
		) * CFrame.Angles(0, t * 0.65, 0)
		return groupCF * CFrame.new(rel)
	elseif k == "spinFloat" then
		local dy = math.sin(t * 2.6 + idx) * 0.38
		return CFrame.new(b.Position + Vector3.new(0, dy, 0)) * CFrame.Angles(0.35, t * 1.6 + idx, 0.25)
	elseif k == "palmSway" then
		return b * CFrame.Angles(0, math.sin(t * 1.6) * 0.16, math.sin(t * 1.9) * 0.05)
	elseif k == "spore" then
		local u = (t * 0.52 + (idx - 1) * 0.25) % 1
		local ang = t * 2.4 + idx * 1.57
		return b + Vector3.new(math.cos(ang) * 2.5, u * 4.6, math.sin(ang) * 2.1)
	elseif k == "lollipopSpin" then
		local c = e.anchor or b.Position
		local rel = b.Position - c
		return CFrame.new(c) * CFrame.Angles(0, 0, t * 2.4) * CFrame.new(rel)
	elseif k == "smoke" then
		local u = (t * 0.6 + (idx - 1) * 0.333) % 1
		return (
			b
			+ Vector3.new(
				math.sin(t * 2.0 + idx) * 0.5,
				u * 3.4 - (idx - 1) * 1.1,
				math.cos(t * 1.7 + idx) * 0.3
			)
		) * CFrame.Angles(0, t * 0.6 + idx, 0)
	elseif k == "ember" then
		local u = (t * 1.05 + (idx - 1) * 0.333) % 1
		local ang = idx * 2.1 + t * 1.6
		return b + Vector3.new(math.cos(ang) * 1.3, u * 3.1, math.sin(ang) * 1.1)
	elseif k == "snow" then
		local u = (t * 0.38 + (idx - 1) * 0.25) % 1
		return b + Vector3.new(math.sin(t * 1.8 + idx) * 0.6, -u * 5.0, math.cos(t * 1.5 + idx) * 0.5)
	elseif k == "tumbleFloat" then
		local dy = math.sin(t * 2.6 + idx) * 0.48
		return CFrame.new(b.Position + Vector3.new(0, dy, 0)) * CFrame.Angles(t * 1.15, t * 1.75, t * 0.85)
	elseif k == "orbitCube" then
		local c = e.anchor or b.Position
		local ang = t * 2.5 + idx * math.pi
		local pos = c + Vector3.new(math.cos(ang) * 2.2, math.sin(t * 2.8 + idx) * 0.45, math.sin(ang) * 1.8)
		return CFrame.new(pos) * CFrame.Angles(t * 2.0, t * 2.4, 0)
	elseif k == "tridentGroup" then
		local c = e.anchor or b.Position
		local rel = b.Position - c
		local groupCF = CFrame.new(c + Vector3.new(0, math.sin(t * 2.4) * 0.42, 0))
			* CFrame.Angles(0, t * 1.15, 0)
		return groupCF * CFrame.new(rel)
	elseif k == "planetGroup" then
		local c = e.anchor or b.Position
		local dy = math.sin(t * 2.1) * 0.45
		return CFrame.new(c + Vector3.new(0, dy, 0)) * CFrame.Angles(math.rad(18), t * 1.05, math.rad(14))
	elseif k == "cloudBob" then
		return b + Vector3.new(math.sin(t * 0.9 + idx) * 0.25, math.sin(t * 1.6 + idx) * 0.26, 0)
	-- movimentos dos lagos em malhas
	elseif k == "wheel" then
		return b * CFrame.Angles(t * 0.9, 0, 0)
	elseif k == "bob" then
		return (b + Vector3.new(0, math.sin(t * 2.2 + idx) * 0.09, 0))
			* CFrame.Angles(math.sin(t * 1.5) * 0.08, t * 0.12, math.sin(t * 1.9) * 0.08)
	elseif k == "tip" then
		-- balancim de bambu: enche devagar, vira de uma vez e volta
		local u = (t / 4) % 1
		local a = if u < 0.72
			then 0.22 - u * 0.1
			elseif u < 0.8 then 0.15 - (u - 0.72) / 0.08 * 0.55
			elseif u < 0.92 then -0.4
			else -0.4 + (u - 0.92) / 0.08 * 0.62
		return b * CFrame.Angles(0, 0, -a)
	elseif k == "lollipop" then
		return b * CFrame.Angles(0, 0, t * 0.9 * (if idx % 2 == 0 then -1 else 1))
	elseif k == "yaw" then
		return b * CFrame.Angles(0, t * 0.9, 0)
	elseif k == "firefly" then
		return b
			+ Vector3.new(
				math.sin(t * 0.8 + idx * 2) * 1.6,
				math.sin(t * 1.3 + idx) * 0.7,
				math.cos(t * 0.6 + idx * 3) * 1.1
			)
	elseif k == "orbit" or k == "orbitWide" then
		local c = e.anchor or b.Position
		local wide = k == "orbitWide"
		local radius = if wide then 3.7 else 1.75
		local ang = t * (if wide then 0.8 else 1.9) + idx * (if wide then math.pi else math.pi * 2 / 3)
		local rise = if wide then math.sin(ang) * 0.9 else math.sin(t * 2.4 + idx * 2) * 0.8
		return CFrame.new(c + Vector3.new(math.cos(ang) * radius, rise, math.sin(ang) * radius * 0.85))
			* CFrame.Angles(0, t, 0)
	elseif k == "trident" then
		return (b + Vector3.new(0, math.sin(t * 1.6) * 0.3, 0)) * CFrame.Angles(0, t * 0.8, 0)
	elseif k == "jelly" then
		return (b + Vector3.new(math.sin(t * 0.7 + idx) * 0.5, math.sin(t * 1.5 + idx * 2) * 0.55, 0))
			* CFrame.Angles(math.sin(t * 1.1 + idx) * 0.12, t * 0.3, 0)
	elseif k == "planet" then
		return (b + Vector3.new(0, math.sin(t * 1.4) * 0.25, 0))
			* CFrame.Angles(math.rad(18), 0, math.rad(12))
			* CFrame.Angles(0, t * 0.6, 0)
	elseif k == "halo" then
		return (b + Vector3.new(0, math.sin(t * 1.5) * 0.2, 0)) * CFrame.Angles(0, 0, t * 0.5)
	end

	return b
end

function TrainingPondVFX.Create(_params: { [string]: any }?): { Destroy: () -> () }
	local alive = true
	local pondsByModel: { [Model]: PondState } = {}
	local connections: { RBXScriptConnection } = {}

	local function registerPond(inst: Instance)
		if inst:IsA("Model") then
			pondsByModel[inst] = collectPond(inst)
		end
	end

	local function unregisterPond(inst: Instance)
		local state = if inst:IsA("Model") then pondsByModel[inst] else nil
		if state then
			if state.added then
				state.added:Disconnect()
			end
			pondsByModel[inst :: Model] = nil
		end
	end

	local function attachFolder(pondsFolder: Instance)
		for _, child in pondsFolder:GetChildren() do
			registerPond(child)
		end
		table.insert(connections, pondsFolder.ChildAdded:Connect(registerPond))
		table.insert(connections, pondsFolder.ChildRemoved:Connect(unregisterPond))
	end

	task.spawn(function()
		local map = Workspace:WaitForChild("Map", 15)
		if not alive or not map then
			return
		end
		local pondsFolder = map:WaitForChild("Ponds", 15)
		if not alive or not pondsFolder then
			return
		end
		attachFolder(pondsFolder)
	end)

	local moveParts: { BasePart } = {}
	local moveCFs: { CFrame } = {}
	local lastStep = 0

	table.insert(
		connections,
		RunService.Heartbeat:Connect(function()
			if not alive then
				return
			end
			local now = os.clock()
			if now - lastStep < UPDATE_INTERVAL then
				return
			end
			lastStep = now

			table.clear(moveParts)
			table.clear(moveCFs)

			local camera = Workspace.CurrentCamera
			local eye = if camera then camera.CFrame.Position else Vector3.zero
			for model, state in pondsByModel do
				if not model.Parent then
					unregisterPond(model)
					continue
				end
				if (state.position - eye).Magnitude > MAX_DISTANCE then
					continue
				end
				local t = now + state.phase
				for _, entry in state.entries do
					if entry.part.Parent then
						table.insert(moveParts, entry.part)
						local cf = evaluateCFrame(entry, t)
						table.insert(moveCFs, if entry.rel then cf * entry.rel else cf)
					end
				end
			end

			if #moveParts > 0 then
				Workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
			end
		end)
	)

	return {
		Destroy = function()
			alive = false
			for _, conn in connections do
				conn:Disconnect()
			end
			table.clear(connections)
			for model in pondsByModel do
				unregisterPond(model)
			end
		end,
	}
end

return TrainingPondVFX
