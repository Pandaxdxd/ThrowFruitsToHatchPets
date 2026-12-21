--!strict
-- Movimento procedural visual dos pets no cercado, na chocagem e em exibição (AGENTS.md seção 6).
-- Suporta tanto o movimento de corpo inteiro (PetMotion.offset / PetMotion.scale) quanto a animação
-- articulada das juntas Motor6D (PetMotion.animateRig): pernas, patas, asas, caudas, nadadeiras,
-- pinças e tentáculos sincronizados a 60 fps para todos os 88 pets sem precisar publicar AnimationIds.

export type MotionState = {
	time: number,
	moving: boolean,
	speed: number,
	phase: number,
	rarity: string,
	characterId: string,
}

type GaitType =
	"quadruped_proud"
	| "quadruped_winged"
	| "quadruped_heavy"
	| "quadruped_fast"
	| "dragon_stride"
	| "frog_hop"
	| "bunny_hop"
	| "bird_tall"
	| "bird_fly_walk"
	| "penguin_waddle"
	| "reptile_scurry"
	| "waddle_dig"
	| "crab_scuttle"
	| "scorpion_scuttle"
	| "starfish_walk"
	| "octopus_walk"
	| "jelly_pulse"
	| "serpent_slither"
	| "whale_swim"
	| "fish_swim"
	| "turtle_swim"
	| "seal_flop"
	| "wraith_float"
	| "moth_flutter"
	| "firefly_buzz"
	| "bat_flap"
	| "snail_glide"

type LimbEntry = {
	name: string,
	motor: Motor6D,
	baseC0: CFrame,
	side: number, -- +1 = lado direito (+X), -1 = lado esquerdo (-X)
	front: number, -- +1 = frente (-Z), -1 = trás (+Z)
	radialAxis: Vector3, -- eixo tangencial para curvar tentáculos para cima/fora
	tentIndex: number?,
	legIndex: number?,
}

type RigInfo = {
	limbs: { LimbEntry },
	unitScale: number,
}

local GAIT_BY_ID: { [string]: GaitType } = {
	-- 01 Bosque das Cerejeiras
	sakura_mochi = "bunny_hop",
	sakura_kero = "frog_hop",
	sakura_pon = "quadruped_fast",
	sakura_tsuru = "bird_tall",
	sakura_hachi = "quadruped_proud",
	sakura_hoshi = "quadruped_proud",

	-- 02 Floresta de Bambu
	bamboo_bambu = "quadruped_heavy",
	bamboo_lili = "quadruped_proud",
	bamboo_tico = "quadruped_fast",
	bamboo_ryo = "quadruped_proud",
	bamboo_jade = "dragon_stride",
	bamboo_shika = "quadruped_proud",

	-- 03 Ilha do Vulcão
	volcano_brasa = "reptile_scurry",
	volcano_fagulha = "bat_flap",
	volcano_carvao = "quadruped_proud",
	volcano_rubi = "quadruped_heavy",
	volcano_ignis = "dragon_stride",
	volcano_fenix = "bird_fly_walk",

	-- 04 Cidade Neon
	neon_pixel = "quadruped_fast",
	neon_byte = "quadruped_fast",
	neon_glitch = "bird_fly_walk",
	neon_holo = "fish_swim",
	neon_mecha = "quadruped_proud",
	neon_dragao = "dragon_stride",

	-- 05 Recife de Coral
	coral_bolota = "fish_swim",
	coral_estrela = "starfish_walk",
	coral_pinca = "crab_scuttle",
	coral_tuga = "turtle_swim",
	coral_tintas = "octopus_walk",
	coral_leviata = "serpent_slither",

	-- 06 Geleira Ártica
	ice_pingo = "penguin_waddle",
	ice_floco = "seal_flop",
	ice_neve = "quadruped_proud",
	ice_gelida = "bird_fly_walk",
	ice_iceberg = "quadruped_heavy",
	ice_aurora = "quadruped_proud",

	-- 07 Oásis do Deserto
	desert_areia = "quadruped_fast",
	desert_sol = "reptile_scurry",
	desert_duna = "quadruped_heavy",
	desert_ferrao = "scorpion_scuttle",
	desert_falcao = "bird_fly_walk",
	desert_esfinge = "quadruped_winged",

	-- 08 Pântano Assombrado
	swamp_lodo = "frog_hop",
	swamp_pisca = "firefly_buzz",
	swamp_cocao = "reptile_scurry",
	swamp_musgo = "quadruped_heavy",
	swamp_garca = "bird_tall",
	swamp_espectro = "wraith_float",

	-- 09 Floresta de Cogumelos
	mushroom_cogu = "snail_glide",
	mushroom_espinho = "quadruped_fast",
	mushroom_avela = "quadruped_fast",
	mushroom_fungo = "bunny_hop",
	mushroom_javali = "quadruped_heavy",
	mushroom_mariposa = "moth_flutter",

	-- 10 Ilha dos Doces
	candy_goma = "quadruped_heavy",
	candy_nuvem = "bunny_hop",
	candy_pirulito = "quadruped_fast",
	candy_confeito = "quadruped_proud",
	candy_caramelo = "dragon_stride",
	candy_chiclete = "bird_fly_walk",

	-- 11 Reino das Nuvens
	sky_piu = "bird_fly_walk",
	sky_la = "quadruped_fast",
	sky_brisa = "quadruped_winged",
	sky_grifinho = "quadruped_winged",
	sky_pegaso = "quadruped_winged",
	sky_dragao_nuvem = "dragon_stride",

	-- 12 Abismo Profundo
	abyss_lampiao = "fish_swim",
	abyss_gelatina = "jelly_pulse",
	abyss_ventosa = "octopus_walk",
	abyss_martelo = "fish_swim",
	abyss_volt = "serpent_slither",
	abyss_kraken = "octopus_walk",

	-- 13 Caverna de Cristal
	crystal_quartzo = "bat_flap",
	crystal_geodo = "quadruped_heavy",
	crystal_ametista = "waddle_dig",
	crystal_prisma = "reptile_scurry",
	crystal_pavao = "bird_tall",
	crystal_diamante = "dragon_stride",

	-- 14 Mar Galáctico
	cosmic_cometa = "quadruped_fast",
	cosmic_lua = "bunny_hop",
	cosmic_orbita = "octopus_walk",
	cosmic_nebulosa = "quadruped_proud",
	cosmic_leao_solar = "quadruped_proud",
	cosmic_galactica = "whale_swim",

	-- Evento: Ovo Celestial
	event_tenshi = "quadruped_winged",
	event_lantern = "quadruped_fast",
	event_thunder = "quadruped_proud",
	event_moon = "dragon_stride",
}

local HOVER_IDLE_GAITS: { [GaitType]: boolean } = {
	bird_fly_walk = true,
	moth_flutter = true,
	bat_flap = true,
	firefly_buzz = true,
	jelly_pulse = true,
	octopus_walk = true,
	fish_swim = true,
	whale_swim = true,
	serpent_slither = true,
	wraith_float = true,
	turtle_swim = true,
}

local rigCache: { [Model]: RigInfo } = setmetatable({}, { __mode = "k" }) :: any

local PetMotion = {}

local function getGait(characterId: string): GaitType
	return GAIT_BY_ID[characterId] or "quadruped_proud"
end

-- No cercado os pets andam a 3.5..5.5 studs/s; normaliza em torno de 4.5 para cadência natural.
local function getSpeedFactor(speed: number?): number
	return math.clamp((speed or 4.5) / 4.5, 0.65, 1.85)
end

local function isQuadrupedGait(gait: GaitType): boolean
	return gait == "quadruped_proud"
		or gait == "quadruped_winged"
		or gait == "quadruped_heavy"
		or gait == "quadruped_fast"
		or gait == "dragon_stride"
end

local function quadrupedFreq(gait: GaitType): number
	if gait == "quadruped_fast" then
		return 8.2
	elseif gait == "quadruped_heavy" then
		return 5.4
	elseif gait == "dragon_stride" then
		return 6.0
	end
	return 6.8
end

-- Descobre e guarda em cache os Motor6D articulados ("Motor_<Membro>") criados pelo CharacterFactory.
local function getRigInfo(model: Model): RigInfo
	local cached = rigCache[model]
	if cached then
		return cached
	end

	local limbs: { LimbEntry } = {}
	local root = model.PrimaryPart
	local container: Instance = if root then root else model

	for _, desc in container:GetDescendants() do
		if desc:IsA("Motor6D") and string.sub(desc.Name, 1, 6) == "Motor_" then
			local limbName = string.sub(desc.Name, 7)
			local pos = desc.C0.Position
			local ang = math.atan2(pos.Z, pos.X)
			local tentStr = string.match(limbName, "^Tent(%d+)$")
			local legStr = string.match(limbName, "^Leg[LR](%d)$")
			table.insert(limbs, {
				name = limbName,
				motor = desc,
				baseC0 = desc.C0,
				side = if pos.X >= 0 then 1 else -1,
				front = if pos.Z <= 0 then 1 else -1,
				radialAxis = Vector3.new(-math.sin(ang), 0, math.cos(ang)),
				tentIndex = if tentStr then tonumber(tentStr) else nil,
				legIndex = if legStr then tonumber(legStr) else nil,
			})
		end
	end

	-- Fallback: caso algum motor esteja fora da PrimaryPart mas dentro do Model
	if #limbs == 0 and container ~= model then
		for _, desc in model:GetDescendants() do
			if desc:IsA("Motor6D") and string.sub(desc.Name, 1, 6) == "Motor_" then
				local limbName = string.sub(desc.Name, 7)
				local pos = desc.C0.Position
				local ang = math.atan2(pos.Z, pos.X)
				local tentStr = string.match(limbName, "^Tent(%d+)$")
				local legStr = string.match(limbName, "^Leg[LR](%d)$")
				table.insert(limbs, {
					name = limbName,
					motor = desc,
					baseC0 = desc.C0,
					side = if pos.X >= 0 then 1 else -1,
					front = if pos.Z <= 0 then 1 else -1,
					radialAxis = Vector3.new(-math.sin(ang), 0, math.cos(ang)),
					tentIndex = if tentStr then tonumber(tentStr) else nil,
					legIndex = if legStr then tonumber(legStr) else nil,
				})
			end
		end
	end

	local extY = model:GetExtentsSize().Y
	local info: RigInfo = {
		limbs = limbs,
		unitScale = math.clamp(extY / 26, 0.06, 0.35),
	}
	rigCache[model] = info
	return info
end

-- Retorna true se o modelo possui juntas articuladas Motor6D prontas para animação.
function PetMotion.hasRig(model: Model): boolean
	return #getRigInfo(model).limbs > 0
end

-- Deslocamento visual do corpo relativo ao ponto do pet no chão neste quadro.
-- Agora os pets terrestres caminham firmes no chão (sem ficar só pulando), sincronizados com as pernas!
function PetMotion.offset(state: MotionState): CFrame
	local t = state.time + state.phase
	local gait = getGait(state.characterId)
	local speedFactor = getSpeedFactor(state.speed)
	local isMythic = state.rarity == "Mythic"
	local isLegendary = state.rarity == "Legendary"

	if not state.moving then
		local br = math.sin(t * 2.4)
		if HOVER_IDLE_GAITS[gait] then
			local baseLift = if isMythic then 0.58 elseif isLegendary then 0.44 else 0.32
			local y = baseLift + math.sin(t * 2.2) * 0.16
			local pitch = math.cos(t * 2.2) * 0.035
			local roll = math.sin(t * 1.4) * 0.05
			return CFrame.new(0, y, 0) * CFrame.Angles(pitch, 0, roll)
		end
		local y = math.max(0, br * 0.04)
		return CFrame.new(0, y, 0)
			* CFrame.Angles(br * 0.02, math.sin(t * 0.85) * 0.035, math.sin(t * 1.3) * 0.025)
	end

	if isQuadrupedGait(gait) then
		local w = t * quadrupedFreq(gait) * speedFactor
		local s = math.sin(w)
		local bobAmp = if gait == "quadruped_heavy" then 0.14 else 0.11
		local wingLift = if gait == "quadruped_winged" or gait == "dragon_stride" then 0.08 else 0
		local y = wingLift + math.abs(s) * bobAmp
		local pitch = -0.045 + math.cos(w * 2) * 0.032
		local roll = s * (if gait == "quadruped_heavy" then 0.085 else 0.055)
		return CFrame.new(0, y, 0) * CFrame.Angles(pitch, 0, roll)
	elseif gait == "frog_hop" then
		local w = t * 4.8 * speedFactor
		local u = (w % (math.pi * 2)) / (math.pi * 2)
		if u < 0.22 then
			local k = math.sin((u / 0.22) * math.pi)
			return CFrame.Angles(-0.14 * k, 0, 0)
		elseif u < 0.78 then
			local p = (u - 0.22) / 0.56
			local arc = math.sin(p * math.pi)
			return CFrame.new(0, arc * 0.88, 0) * CFrame.Angles((0.5 - p) * 0.50, 0, 0)
		else
			local k = math.sin(((u - 0.78) / 0.22) * math.pi)
			return CFrame.Angles(-0.10 * k, 0, 0)
		end
	elseif gait == "bunny_hop" then
		local w = t * 5.8 * speedFactor
		local u = (w % (math.pi * 2)) / (math.pi * 2)
		if u < 0.68 then
			local p = u / 0.68
			local air = math.sin(p * math.pi)
			return CFrame.new(0, air * 0.68, 0) * CFrame.Angles((0.34 - u) * 0.45, 0, 0)
		else
			local crouch = math.sin(((u - 0.68) / 0.32) * math.pi)
			return CFrame.Angles(-crouch * 0.12, 0, 0)
		end
	elseif gait == "bird_tall" then
		local w = t * 6.0 * speedFactor
		local s = math.sin(w)
		return CFrame.new(0, math.abs(s) * 0.13, 0)
			* CFrame.Angles(-0.04 + math.cos(w * 2) * 0.03, 0, s * 0.065)
	elseif gait == "bird_fly_walk" then
		local w = t * 7.2 * speedFactor
		local baseLift = if isMythic then 0.55 elseif isLegendary then 0.42 else 0.30
		local y = baseLift + math.sin(w - 0.6) * 0.18
		return CFrame.new(0, y, 0) * CFrame.Angles(-0.10 + math.cos(w) * 0.05, 0, math.sin(w * 0.5) * 0.07)
	elseif gait == "penguin_waddle" then
		local w = t * 7.5 * speedFactor
		local s = math.sin(w)
		return CFrame.new(0, math.abs(s) * 0.11, 0) * CFrame.Angles(-0.03, math.cos(w) * 0.09, s * 0.17)
	elseif gait == "reptile_scurry" then
		local w = t * 7.6 * speedFactor
		local s = math.sin(w)
		return CFrame.new(0, math.abs(s) * 0.07, 0) * CFrame.Angles(-0.03, s * 0.11, s * 0.06)
	elseif gait == "waddle_dig" then
		local w = t * 7.4 * speedFactor
		local s = math.sin(w)
		return CFrame.new(0, math.abs(s) * 0.09, 0) * CFrame.Angles(-0.04, 0, s * 0.10)
	elseif gait == "crab_scuttle" or gait == "scorpion_scuttle" then
		local w = t * 9.5 * speedFactor
		local s = math.sin(w)
		return CFrame.new(0, math.abs(s) * 0.08, 0) * CFrame.Angles(0, 0, s * 0.06)
	elseif gait == "starfish_walk" then
		local w = t * 7.0 * speedFactor
		local s = math.sin(w)
		return CFrame.new(0, math.abs(s) * 0.14, 0) * CFrame.Angles(0, 0, s * 0.11)
	elseif gait == "octopus_walk" then
		local w = t * 5.6 * speedFactor
		local baseLift = if isMythic then 0.44 else 0.28
		return CFrame.new(0, baseLift + math.sin(w) * 0.16, 0)
			* CFrame.Angles(-0.08 + math.cos(w) * 0.06, 0, math.sin(w * 0.5) * 0.08)
	elseif gait == "jelly_pulse" then
		local w = t * 4.6 * speedFactor
		return CFrame.new(0, 0.45 + math.sin(w - 0.8) * 0.26, 0)
			* CFrame.Angles(-0.10 + math.sin(w) * 0.06, 0, 0)
	elseif gait == "serpent_slither" then
		local w = t * 5.8 * speedFactor
		local baseLift = if isMythic then 0.48 else 0.34
		return CFrame.new(0, baseLift + math.sin(w * 0.8) * 0.16, 0)
			* CFrame.Angles(-0.05, math.sin(w) * 0.14, math.cos(w) * 0.10)
	elseif gait == "whale_swim" then
		local w = t * 3.8 * speedFactor
		return CFrame.new(0, 0.54 + math.sin(w - 0.7) * 0.22, 0)
			* CFrame.Angles(-0.05 + math.cos(w) * 0.06, 0, math.sin(w * 0.5) * 0.05)
	elseif gait == "fish_swim" then
		local w = t * 7.8 * speedFactor
		local s = math.sin(w)
		return CFrame.new(0, 0.38 + math.sin(w * 0.5) * 0.12, 0) * CFrame.Angles(-0.04, s * 0.09, s * 0.06)
	elseif gait == "turtle_swim" then
		local w = t * 4.8 * speedFactor
		return CFrame.new(0, 0.36 + math.sin(w - 0.6) * 0.15, 0)
			* CFrame.Angles(-0.06 + math.sin(w) * 0.06, 0, 0)
	elseif gait == "seal_flop" then
		local w = t * 6.2 * speedFactor
		return CFrame.new(0, math.max(0, math.sin(w)) * 0.16, 0)
			* CFrame.Angles(-0.05 + math.cos(w) * 0.10, 0, math.sin(w * 0.5) * 0.08)
	elseif gait == "wraith_float" then
		local w = t * 4.4 * speedFactor
		return CFrame.new(0, 0.54 + math.sin(w) * 0.20, 0)
			* CFrame.Angles(-0.14 + math.cos(w) * 0.05, 0, math.sin(w * 0.6) * 0.08)
	elseif gait == "moth_flutter" or gait == "bat_flap" then
		local freq = if gait == "bat_flap" then 9.2 else 6.4
		local w = t * freq * speedFactor
		local baseLift = if isMythic then 0.56 else 0.38
		return CFrame.new(0, baseLift + math.sin(w - 0.7) * 0.19, 0)
			* CFrame.Angles(-0.10 + math.cos(w) * 0.06, 0, 0)
	elseif gait == "firefly_buzz" then
		local ws = t * 7.5 * speedFactor
		return CFrame.new(0, 0.38 + math.sin(ws) * 0.16, 0) * CFrame.Angles(-0.08 + math.cos(ws) * 0.04, 0, 0)
	end

	-- snail_glide
	local w = t * 4.5 * speedFactor
	return CFrame.new(0, 0, math.sin(w) * 0.06) * CFrame.Angles(0, 0, math.sin(w * 0.5) * 0.03)
end

-- Anima todas as juntas Motor6D articuladas do pet (pernas, asas, cauda, cabeça, pinças e tentáculos).
-- Seguro chamar mesmo em modelos antigos sem juntas (retorna false sem erro).
function PetMotion.animateRig(model: Model, state: MotionState): boolean
	local rig = getRigInfo(model)
	if #rig.limbs == 0 then
		return false
	end

	local t = state.time + state.phase
	local gait = getGait(state.characterId)
	local speedFactor = getSpeedFactor(state.speed)
	local uScale = rig.unitScale

	-- IDLE ORGÂNICO (respiração, cabeça olhando, cauda balançando, asas/tentáculos vivos)
	if not state.moving then
		local headRot =
			CFrame.Angles(math.sin(t * 2.4) * 0.06, math.sin(t * 1.1) * 0.14, math.sin(t * 0.9) * 0.04)
		local tailRot = CFrame.Angles(math.sin(t * 2.6) * 0.06, math.sin(t * 2.2) * 0.18, 0)
		local wingFlap = math.sin(t * 3.0) * 0.22 + 0.06
		local finWave = math.sin(t * 2.5)
		local clawWave = math.sin(t * 3.2) * 0.10
		local armWave = math.sin(t * 2.2) * 0.12
		local shellRot = CFrame.Angles(math.sin(t * 1.8) * 0.03, 0, math.sin(t * 1.3) * 0.03)
		local coilRot = CFrame.Angles(0, math.sin(t * 2.2 - 1.2) * 0.14, 0)

		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "Head" then
				entry.motor.C0 = entry.baseC0 * headRot
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0 * tailRot
			elseif n == "WingL" or n == "WingR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, 0, side * wingFlap)
			elseif n == "FinL" or n == "FinR" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(0, -side * finWave * 0.16, side * finWave * 0.10)
			elseif n == "ClawL" or n == "ClawR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0.08 + side * clawWave, -side * 0.08, 0)
			elseif n == "ArmL" or n == "ArmR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(side * armWave, 0, side * 0.06)
			elseif n == "Shell" then
				entry.motor.C0 = entry.baseC0 * shellRot
			elseif n == "CoilMid" then
				entry.motor.C0 = entry.baseC0 * coilRot
			elseif entry.tentIndex ~= nil then
				local idx = entry.tentIndex :: number
				local curl = math.sin(t * 2.4 + idx * 0.8) * 0.18
				local sway = math.sin(t * 2.0 + idx * 0.9) * 0.08
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(0, sway, 0)
					* CFrame.fromAxisAngle(entry.radialAxis, curl)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
		return true
	end

	-- CAMINHADA / MOVIMENTO ARTICULADO POR ESPÉCIE
	if isQuadrupedGait(gait) then
		local w = t * quadrupedFreq(gait) * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		local legAmp = if gait == "quadruped_heavy"
			then 0.46
			elseif gait == "quadruped_fast" then 0.62
			else 0.56
		local liftAmp = if gait == "quadruped_heavy" then 0.75 else 1.05
		local flapAmp = if gait == "dragon_stride" then 0.44 else 0.48
		local flap = math.sin(w * 0.55) * flapAmp + 0.10
		local tailYaw = s * (if gait == "dragon_stride" then 0.34 else 0.28)

		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "LegFL" or n == "LegFR" or n == "LegBL" or n == "LegBR" then
				-- Trote diagonal real: (FL + BR) avançam juntas enquanto (FR + BL) impulsionam!
				local diag = side * entry.front
				local rx = -diag * s * legAmp
				local liftY = math.max(0, -diag * c) * liftAmp * uScale
				entry.motor.C0 = entry.baseC0 * CFrame.new(0, liftY, 0) * CFrame.Angles(rx, 0, 0)
			elseif n == "WingL" or n == "WingR" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(0.06, -side * 0.08 * math.cos(w * 0.55), side * flap)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(-math.cos(w * 2) * 0.075 + 0.04, s * 0.06, -s * 0.035)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(math.cos(w * 2) * 0.11, tailYaw, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "frog_hop" then
		local w = t * 4.8 * speedFactor
		local u = (w % (math.pi * 2)) / (math.pi * 2)
		local hindRx, frontRx = 0, 0
		if u < 0.22 then
			local k = math.sin((u / 0.22) * math.pi)
			hindRx = 0.32 * k
			frontRx = -0.20 * k
		elseif u < 0.78 then
			local p = (u - 0.22) / 0.56
			hindRx = -0.95 * math.sin(math.min(1, p * 1.35) * math.pi)
			frontRx = 0.72 * math.sin(p * math.pi)
		else
			local k = math.sin(((u - 0.78) / 0.22) * math.pi)
			hindRx = 0.22 * k
			frontRx = 0.25 * k
		end
		for _, entry in rig.limbs do
			local n = entry.name
			if n == "LegBL" or n == "LegBR" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(hindRx, 0, -entry.side * 0.12 * math.abs(hindRx))
			elseif n == "LegFL" or n == "LegFR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(frontRx, 0, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "bunny_hop" then
		local w = t * 5.8 * speedFactor
		local u = (w % (math.pi * 2)) / (math.pi * 2)
		local air = if u < 0.68 then math.sin((u / 0.68) * math.pi) else 0
		local crouch = if u >= 0.68 then math.sin(((u - 0.68) / 0.32) * math.pi) else 0
		local bodyPitch = if air > 0 then (0.34 - u) * 0.45 else -crouch * 0.12
		local hind = if air > 0 then -0.78 * air else 0.26 * crouch
		local front = if air > 0 then 0.68 * air else -0.18 * crouch
		for _, entry in rig.limbs do
			local n = entry.name
			if n == "LegBL" or n == "LegBR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(hind, 0, 0)
			elseif n == "LegFL" or n == "LegFR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(front, 0, 0)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(-bodyPitch * 0.45 + air * 0.10, math.sin(w * 0.5) * 0.08, 0)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(-air * 0.35, 0, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "bird_tall" then
		local w = t * 6.0 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		local wf = 0.14 + math.abs(s) * 0.14
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "LegL" or n == "LegR" then
				local rx = -side * s * 0.58
				local liftY = math.max(0, -side * c) * 1.15 * uScale
				entry.motor.C0 = entry.baseC0 * CFrame.new(0, liftY, 0) * CFrame.Angles(rx, 0, 0)
			elseif n == "WingL" or n == "WingR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, 0, side * wf)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(math.sin(w * 2) * 0.13, 0, -s * 0.04)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(math.sin(w * 2) * 0.06, s * 0.14, s * 0.06)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "bird_fly_walk" then
		local w = t * 7.2 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		local flap = s * 0.62 + 0.08
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "WingL" or n == "WingR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0.08, -side * c * 0.12, side * flap)
			elseif n == "LegL" or n == "LegR" then
				local rx = -side * s * 0.45 - 0.22
				local liftY = math.max(0, -side * c) * 0.6 * uScale
				entry.motor.C0 = entry.baseC0 * CFrame.new(0, liftY, 0) * CFrame.Angles(rx, 0, 0)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(-c * 0.07, math.sin(w * 0.5) * 0.06, 0)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(math.sin(w - 1.1) * 0.22, math.sin(w * 0.5) * 0.14, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "penguin_waddle" then
		local w = t * 7.5 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "LegL" or n == "LegR" then
				local rx = -side * s * 0.55
				local liftY = math.max(0, -side * c) * 0.7 * uScale
				entry.motor.C0 = entry.baseC0 * CFrame.new(0, liftY, 0) * CFrame.Angles(rx, 0, 0)
			elseif n == "WingL" or n == "WingR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, 0, side * 0.24 + s * 0.28)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, -s * 0.08, -s * 0.08)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "reptile_scurry" then
		local w = t * 7.6 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		for _, entry in rig.limbs do
			local n = entry.name
			if n == "LegFL" or n == "LegFR" or n == "LegBL" or n == "LegBR" then
				local diag = entry.side * entry.front
				local rx = -diag * s * 0.44
				local ry = entry.front * s * 0.40
				local liftY = math.max(0, -diag * c) * 0.85 * uScale
				entry.motor.C0 = entry.baseC0 * CFrame.new(0, liftY, 0) * CFrame.Angles(rx, ry, 0)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0.03, -s * 0.15, 0)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0.04, -s * 0.44, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "waddle_dig" then
		local w = t * 7.4 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "LegFL" or n == "LegFR" then
				local rx = -side * s * 0.62
				local liftY = math.max(0, -side * c) * 0.7 * uScale
				entry.motor.C0 = entry.baseC0
					* CFrame.new(0, liftY, 0)
					* CFrame.Angles(rx, side * 0.15 * c, 0)
			elseif n == "LegBL" or n == "LegBR" then
				local rx = side * s * 0.50
				local liftY = math.max(0, side * c) * 0.5 * uScale
				entry.motor.C0 = entry.baseC0 * CFrame.new(0, liftY, 0) * CFrame.Angles(rx, 0, 0)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(math.sin(w * 2) * 0.08, s * 0.08, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "crab_scuttle" or gait == "scorpion_scuttle" then
		local w = t * 9.5 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		local sw = s * 0.38
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if entry.legIndex ~= nil then
				local idx = entry.legIndex :: number
				local tri = if (side == -1 and idx % 2 == 1) or (side == 1 and idx % 2 == 0) then 1 else -1
				local lift = math.max(0, tri * c) * 0.34
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, tri * sw, side * lift)
			elseif n == "ClawL" or n == "ClawR" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(
						0.18 + side * math.sin(w * 0.5) * 0.24,
						-side * (0.10 + math.cos(w * 0.5) * 0.14),
						0
					)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(math.sin(w * 0.5) * 0.22, math.cos(w * 0.5) * 0.14, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "starfish_walk" then
		local w = t * 7.0 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "LegL" or n == "LegR" then
				local rx = -side * s * 0.58
				local liftY = math.max(0, -side * c) * 0.7 * uScale
				entry.motor.C0 = entry.baseC0 * CFrame.new(0, liftY, 0) * CFrame.Angles(rx, 0, 0)
			elseif n == "ArmL" or n == "ArmR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(-side * s * 0.25, 0, side * 0.25 + s * 0.28)
			elseif n == "ArmT" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(math.sin(w * 2) * 0.10, 0, -s * 0.12)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "octopus_walk" then
		local w = t * 5.6 * speedFactor
		for _, entry in rig.limbs do
			if entry.tentIndex ~= nil then
				local idx = entry.tentIndex :: number
				local ph = w + (if idx % 2 == 0 then 0 else math.pi) + idx * 0.35
				local curl = math.sin(ph) * 0.44
				local sideSway = math.cos(ph) * 0.18
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(0, sideSway, 0)
					* CFrame.fromAxisAngle(entry.radialAxis, curl)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "jelly_pulse" then
		local w = t * 4.6 * speedFactor
		for _, entry in rig.limbs do
			if entry.tentIndex ~= nil then
				local idx = entry.tentIndex :: number
				local curl = math.sin(w - 1.0 + idx * 0.9) * 0.38
				local sideSway = math.cos(w + idx) * 0.14
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(0, sideSway, 0)
					* CFrame.fromAxisAngle(entry.radialAxis, curl)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "serpent_slither" then
		local w = t * 5.8 * speedFactor
		for _, entry in rig.limbs do
			local n = entry.name
			if n == "Head" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(math.sin(w * 0.8) * 0.10, -math.sin(w - 0.6) * 0.26, 0)
			elseif n == "CoilMid" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(math.sin(w - 1.2) * 0.08, math.sin(w - 1.6) * 0.30, 0)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(math.cos(w - 2.2) * 0.12, math.sin(w - 2.6) * 0.42, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "whale_swim" then
		local w = t * 3.8 * speedFactor
		local s = math.sin(w)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "FinL" or n == "FinR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, -side * s * 0.22, side * s * 0.34)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(math.sin(w - 1.2) * 0.32, 0, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "fish_swim" then
		local w = t * 7.8 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "Tail" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, -s * 0.48, 0)
			elseif n == "FinL" or n == "FinR" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(0, -side * (0.15 + math.sin(w + 0.8) * 0.34), side * c * 0.18)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(math.sin(w * 0.7) * 0.14, s * 0.14, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "turtle_swim" then
		local w = t * 4.8 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "FinL" or n == "FinR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, -side * s * 0.45, side * c * 0.32)
			elseif n == "LegBL" or n == "LegBR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(side * s * 0.35, -side * c * 0.22, 0)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(s * 0.08, 0, 0)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, math.sin(w * 2) * 0.25, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "seal_flop" then
		local w = t * 6.2 * speedFactor
		local s = math.sin(w)
		local c = math.cos(w)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "FinL" or n == "FinR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0, -side * s * 0.52, side * c * 0.24)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(math.sin(w - 1.0) * 0.26, math.sin(w * 0.5) * 0.18, 0)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(-c * 0.12, math.sin(w * 0.5) * 0.10, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "wraith_float" then
		local w = t * 4.4 * speedFactor
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "ArmL" or n == "ArmR" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(0.22 + side * math.sin(w) * 0.26, 0, side * (0.14 + math.cos(w) * 0.12))
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(0.08 + math.sin(w) * 0.06, math.sin(w * 0.6) * 0.12, 0)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0
					* CFrame.Angles(-0.10 + math.sin(w * 1.4) * 0.16, math.cos(w * 1.2) * 0.22, 0)
			elseif entry.tentIndex ~= nil then
				local idx = entry.tentIndex :: number
				local curl = -0.18 + math.sin(w * 1.3 + idx * 1.0) * 0.26
				entry.motor.C0 = entry.baseC0 * CFrame.fromAxisAngle(entry.radialAxis, curl)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "moth_flutter" or gait == "bat_flap" then
		local freq = if gait == "bat_flap" then 9.2 else 6.4
		local w = t * freq * speedFactor
		local flap = math.sin(w) * 0.68
		local c = math.cos(w)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "WingL" or n == "WingR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0.08, -side * c * 0.14, side * flap)
			elseif n == "LegL" or n == "LegR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(-side * math.sin(w * 0.5) * 0.35 - 0.25, 0, 0)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(-c * 0.08, 0, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	elseif gait == "firefly_buzz" then
		local w = t * 16.0 * speedFactor
		local ws = t * 7.5 * speedFactor
		local flap = 0.22 + math.sin(w) * 0.52
		local s = math.sin(ws)
		for _, entry in rig.limbs do
			local n = entry.name
			local side = entry.side
			if n == "WingL" or n == "WingR" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(0.10, 0, side * flap)
			elseif entry.legIndex ~= nil then
				local idx = entry.legIndex :: number
				local tri = if (side == -1 and idx % 2 == 1) or (side == 1 and idx % 2 == 0) then 1 else -1
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(tri * s * 0.45, 0, 0)
			elseif n == "Tail" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(s * 0.18, 0, 0)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(math.cos(ws) * 0.08, 0, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	else
		-- snail_glide
		local w = t * 4.5 * speedFactor
		local s = math.sin(w)
		for _, entry in rig.limbs do
			local n = entry.name
			if n == "Shell" then
				entry.motor.C0 = entry.baseC0 * CFrame.Angles(s * 0.08, 0, math.sin(w * 0.5) * 0.10)
			elseif n == "Head" then
				entry.motor.C0 = entry.baseC0
					* CFrame.new(0, 0, -s * 0.6 * uScale)
					* CFrame.Angles(0.06 + math.cos(w) * 0.14, math.sin(w * 0.5) * 0.16, 0)
			else
				entry.motor.C0 = entry.baseC0
			end
		end
	end

	return true
end

-- Escala suave de esmagar/esticar sincronizada com saltos e respiração (1 = normal).
function PetMotion.scale(state: MotionState): number
	local t = state.time + state.phase
	local gait = getGait(state.characterId)
	local speedFactor = getSpeedFactor(state.speed)

	if not state.moving then
		return 1.0 + math.sin(t * 2.4) * 0.018
	end

	if gait == "frog_hop" then
		local w = t * 4.8 * speedFactor
		local u = (w % (math.pi * 2)) / (math.pi * 2)
		if u < 0.22 then
			return 1.0 - 0.10 * math.sin((u / 0.22) * math.pi)
		elseif u < 0.78 then
			return 1.0 + 0.08 * math.sin(((u - 0.22) / 0.56) * math.pi)
		else
			return 1.0 - 0.08 * math.sin(((u - 0.78) / 0.22) * math.pi)
		end
	elseif gait == "bunny_hop" then
		local w = t * 5.8 * speedFactor
		local u = (w % (math.pi * 2)) / (math.pi * 2)
		if u < 0.68 then
			return 1.0 + 0.07 * math.sin((u / 0.68) * math.pi)
		else
			return 1.0 - 0.07 * math.sin(((u - 0.68) / 0.32) * math.pi)
		end
	elseif gait == "jelly_pulse" then
		return 1.0 + math.sin(t * 4.6 * speedFactor) * 0.08
	elseif HOVER_IDLE_GAITS[gait] then
		return 1.0 + math.sin(t * 3.0 * speedFactor) * 0.025
	end

	return 0.985 + math.abs(math.sin(t * 6.4 * speedFactor)) * 0.025
end

return PetMotion
