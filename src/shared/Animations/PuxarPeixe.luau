--!nonstrict
-- Animação "PuxarPeixe" v2 em loop contínuo e ultra-fluido (rig R15) para o treino de Força:
--   • As 2 MÃOS seguram juntas o cabo da vara bem à frente do peito (sem atravessar o tronco).
--   • 32 quadros amostrados diretamente de ondas contínuas (seno/cosseno) com easing Linear entre
--     quadros próximos — elimina completamente o efeito "travado" de parada/arranque no Roblox Studio!
--   • Corpo inclinado para trás em base firme de cabo-de-guerra com 2 puxões orgânicos e balanço
--     lateral natural acompanhando o peixe.
--   • Quadro final (t = 2,00 s) matematicamente idêntico ao inicial (t = 0,00 s) para loop invisível.
--
-- Marcadores sincronizados com Markers:
--   Puxao1 (0.50 s), Puxao2 (1.50 s).

local PuxarPeixe = {
	Duration = 2.00,
	Loop = true,
	Markers = {
		Puxao1 = 0.50,
		Puxao2 = 1.50,
	},
}

local STEPS = 32
local DURATION = 2.00
local TAU = math.pi * 2

local function rad(deg: number): number
	return math.rad(deg)
end

local function rot(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

local function makePose(name: string, cf: CFrame, parent: Instance): Pose
	local p = Instance.new("Pose")
	p.Name = name
	p.CFrame = cf
	-- Linear entre 32 pontos de uma onda senoidal contínua garante velocidade 100% lisa, sem travar!
	p.EasingStyle = Enum.PoseEasingStyle.Linear
	p.EasingDirection = Enum.PoseEasingDirection.InOut
	p.Parent = parent
	return p
end

function PuxarPeixe.build(): KeyframeSequence
	local seq = Instance.new("KeyframeSequence")
	seq.Name = "PuxarPeixe"
	seq.Loop = true
	seq.Priority = Enum.AnimationPriority.Action

	for i = 0, STEPS do
		local u = i / STEPS -- 0.0 .. 1.0 (u = 1 coincide exatamente com u = 0)
		local t = u * DURATION
		local a = u * TAU

		-- Ondas contínuas C∞: 2 puxões fortes e fluidos por ciclo + variação orgânica + balanço lateral
		local pull = 0.5 - 0.5 * math.cos(a * 2) -- 0..1 (picos exatos em u = 0.25 -> 0.50s e u = 0.75 -> 1.50s)
		local surge = 0.5 + 0.5 * math.sin(a - 0.45) -- 0..1 diferença natural entre os dois puxões
		local sway = math.sin(a) -- -1..+1 balanço lateral lutando contra o peixe

		-- Inclinação para trás e recuo do quadril
		local ltPitch = 10 + pull * 8 + surge * 3
		local utPitch = 14 + pull * 14 + surge * 4
		local twistY = sway * 10
		local dropY = -0.18 - pull * 0.13 - surge * 0.03
		local backZ = 0.24 + pull * 0.24 + surge * 0.07

		-- Cabeça compensa a inclinação para manter o olhar travado no peixe
		local hdPitch = -(ltPitch + utPitch) * 0.74
		local hdYaw = -twistY * 0.85

		-- Braço direito (mão direita na parte de baixo do cabo, centralizada à frente do peito)
		local rUAPitch = 42 + pull * 16 + surge * 5
		local rUAYaw = 16 + pull * 4 - sway * 4
		local rUARoll = -20 - pull * 4
		local rLAPitch = 44 + pull * 16 + surge * 4
		local rHPitch = -24 + pull * 12 + surge * 3

		-- Braço esquerdo (mão esquerda logo acima da direita, segurando firme o mesmo cabo!)
		local lUAPitch = 54 + pull * 16 + surge * 5
		local lUAYaw = -20 - pull * 4 - sway * 4
		local lUARoll = 22 + pull * 4
		local lLAPitch = 46 + pull * 16 + surge * 4
		local lHPitch = -14 + pull * 8

		-- Pernas em base larga firme acompanhando suavemente a transferência de peso
		local lULPitch = 30 + pull * 6
		local lLLPitch = -20 - pull * 6
		local lFPitch = -8 - pull * 4

		local rULPitch = -20 - pull * 8 - surge * 2
		local rLLPitch = -26 - pull * 12 - surge * 3
		local rFPitch = 30 + pull * 12 + surge * 3

		local kf = Instance.new("Keyframe")
		kf.Time = t
		kf.Parent = seq

		if i == 8 then
			local m = Instance.new("KeyframeMarker")
			m.Name = "Puxao1"
			kf:AddMarker(m)
		elseif i == 24 then
			local m = Instance.new("KeyframeMarker")
			m.Name = "Puxao2"
			kf:AddMarker(m)
		end

		local root = makePose("HumanoidRootPart", CFrame.identity, kf)
		local lt = makePose(
			"LowerTorso",
			CFrame.new(0, dropY, backZ) * rot(ltPitch, twistY * 0.45, sway * 1.8),
			root
		)
		local ut = makePose("UpperTorso", rot(utPitch, twistY * 0.65, sway * 3.0), lt)
		makePose("Head", rot(hdPitch, hdYaw, -sway * 2.0), ut)

		local rUA = makePose("RightUpperArm", rot(rUAPitch, rUAYaw, rUARoll), ut)
		local rLA = makePose("RightLowerArm", rot(rLAPitch, 0, 0), rUA)
		makePose("RightHand", rot(rHPitch, 0, 0), rLA)

		local lUA = makePose("LeftUpperArm", rot(lUAPitch, lUAYaw, lUARoll), ut)
		local lLA = makePose("LeftLowerArm", rot(lLAPitch, 0, 0), lUA)
		makePose("LeftHand", rot(lHPitch, 0, 0), lLA)

		local rUL = makePose("RightUpperLeg", rot(rULPitch, 0, 6), lt)
		local rLL = makePose("RightLowerLeg", rot(rLLPitch, 0, 0), rUL)
		makePose("RightFoot", rot(rFPitch, 0, 0), rLL)

		local lUL = makePose("LeftUpperLeg", rot(lULPitch, 0, -6), lt)
		local lLL = makePose("LeftLowerLeg", rot(lLLPitch, 0, 0), lUL)
		makePose("LeftFoot", rot(lFPitch, 0, 0), lLL)
	end

	return seq
end

return PuxarPeixe
