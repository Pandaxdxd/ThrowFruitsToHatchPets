--!nonstrict
-- Animação "ArremessoPesca" estilo anime (rig R15): saque rápido da vara, encaixe da fruta-isca com impacto,
-- pose shonen pronta (ReadyTime = 2.55), carga de energia com torção profunda, chicote supersônico e follow-through.
--
-- Marcadores sincronizados com Markers (o backend dispara sons e AnimeCastVFX neles):
--   PegarVara (0.35), PegarIsca (0.88), IscaNoAnzol (1.85), CargaEnergia (2.95),
--   SoltarLinha (3.58), SplashMar (4.45).
--
-- No jogo publicado a animação toca pelo Config.FishingAnimationId (asset publicado). Enquanto ele estiver
-- vazio, o cliente monta esta KeyframeSequence e registra um id temporário (só funciona no Studio).

local ArremessoPesca = {
	ReadyTime = 2.55, -- pose pronta estilo shonen segurando a vara com a isca, enquanto o medidor aparece
	Duration = 5.20,
	Markers = {
		PegarVara = 0.35,
		PegarIsca = 0.88,
		IscaNoAnzol = 1.85,
		CargaEnergia = 2.95,
		SoltarLinha = 3.58,
		SplashMar = 4.45,
	},
}

local function rad(deg)
	return math.rad(deg or 0)
end

local function rot(x, y, z)
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

local FRAMES = {
	-- 1. Postura inicial confiante na ponta da doca
	{
		t = 0.00,
		p = {
			lt = { 0, -6, 0 },
			ut = { -3, -4, 0 },
			hd = { 2, 8, 0 },
			rUA = { 14, -4, 10 },
			rLA = { 24, 0, 0 },
			lUA = { 10, 4, -10 },
			lLA = { 18, 0, 0 },
			rUL = { -6, 0, 4 },
			rLL = { -8, 0, 0 },
			rF = { 8, 0, 0 },
			lUL = { 8, 0, -4 },
			lLL = { -10, 0, 0 },
			lF = { 4, 0, 0 },
		},
	},
	-- 2. Saque rápido da vara para o alto com giro de tronco
	{
		t = 0.35,
		marker = "PegarVara",
		dir = Enum.PoseEasingDirection.Out,
		p = {
			lt = { 0, -22, 0 },
			ltPos = { 0, -0.10, 0.05 },
			ut = { 8, -28, -6 },
			hd = { -6, 40, 4 },
			rUA = { 72, -20, 26 },
			rLA = { 44, 0, 0 },
			rH = { 14, 0, 0 },
			lUA = { 18, 8, -22 },
			lLA = { 34, 0, 0 },
			rUL = { -14, 0, 6 },
			rLL = { -18, 0, 0 },
			rF = { 18, 0, 0 },
			lUL = { 18, 0, -6 },
			lLL = { -22, 0, 0 },
			lF = { 6, 0, 0 },
		},
	},
	-- 3. Agachada atlética puxando a fruta-isca na cintura
	{
		t = 0.88,
		marker = "PegarIsca",
		p = {
			lt = { 0, 14, 0 },
			ltPos = { 0, -0.22, 0.02 },
			ut = { -16, 20, 8 },
			hd = { -24, 24, 0 },
			rUA = { 34, 18, -14 },
			rLA = { 76, 0, 0 },
			rH = { 16, 0, 0 },
			lUA = { 12, 16, -34 },
			lLA = { 26, 0, 0 },
			lH = { 10, 0, 0 },
			rUL = { 16, 0, 5 },
			rLL = { -32, 0, 0 },
			rF = { 18, 0, 0 },
			lUL = { 24, 0, -5 },
			lLL = { -36, 0, 0 },
			lF = { 14, 0, 0 },
		},
	},
	-- 4. Alinhamento e foco anime antes do encaixe no anzol
	{
		t = 1.45,
		p = {
			lt = { 0, 6, 0 },
			ltPos = { 0, -0.12, 0 },
			ut = { -12, 8, 2 },
			hd = { -22, 4, -4 },
			rUA = { 36, 20, -18 },
			rLA = { 82, 0, 0 },
			rH = { 20, 0, 0 },
			lUA = { 56, -24, 26 },
			lLA = { 76, 0, 0 },
			lH = { -10, 0, 0 },
			rUL = { 8, 0, 4 },
			rLL = { -16, 0, 0 },
			rF = { 10, 0, 0 },
			lUL = { 14, 0, -4 },
			lLL = { -20, 0, 0 },
			lF = { 8, 0, 0 },
		},
	},
	-- 5. Encaixe com impacto da isca no anzol
	{
		t = 1.85,
		marker = "IscaNoAnzol",
		dir = Enum.PoseEasingDirection.Out,
		p = {
			lt = { 0, -4, 0 },
			ltPos = { 0, -0.04, -0.06 },
			ut = { -4, -6, 0 },
			hd = { 4, 10, 0 },
			rUA = { 46, 14, -10 },
			rLA = { 68, 0, 0 },
			rH = { 12, 0, 0 },
			lUA = { 40, -10, -24 },
			lLA = { 46, 0, 0 },
			lH = { 16, 0, 0 },
			rUL = { -8, 0, 4 },
			rLL = { -12, 0, 0 },
			rF = { 12, 0, 0 },
			lUL = { 14, 0, -4 },
			lLL = { -14, 0, 0 },
			lF = { 2, 0, 0 },
		},
	},
	-- 6. ReadyTime: pose pronta shonen mirando o mar (espera o jogador clicar no medidor)
	{
		t = 2.55,
		p = {
			lt = { 0, -18, 0 },
			ltPos = { 0, -0.18, 0 },
			ut = { -4, -16, -3 },
			hd = { 2, 32, 2 },
			rUA = { 58, -6, 12 },
			rLA = { 50, 0, 0 },
			rH = { 8, 0, 0 },
			lUA = { 72, 16, -12 },
			lLA = { 24, 0, 0 },
			lH = { 6, 0, 0 },
			rUL = { -16, 0, 6 },
			rLL = { -22, 0, 0 },
			rF = { 24, 0, 0 },
			lUL = { 26, 0, -6 },
			lLL = { -24, 0, 0 },
			lF = { 2, 0, 0 },
		},
	},
	-- 7. Carga de energia: torção explosiva para trás puxando a vara
	{
		t = 2.95,
		marker = "CargaEnergia",
		dir = Enum.PoseEasingDirection.In,
		p = {
			lt = { 0, -34, 0 },
			ltPos = { 0, -0.34, 0.40 },
			ut = { 20, -46, -10 },
			hd = { -8, 66, 8 },
			rUA = { 142, -16, 26 },
			rLA = { 34, 0, 0 },
			rH = { 20, 0, 0 },
			lUA = { 92, 22, -14 },
			lLA = { 14, 0, 0 },
			lH = { 8, 0, 0 },
			rUL = { -26, 0, 8 },
			rLL = { -38, 0, 0 },
			rF = { 40, 0, 0 },
			lUL = { 46, 0, -6 },
			lLL = { -30, 0, 0 },
			lF = { -14, 0, 0 },
		},
	},
	-- 8. Ápice da tensão anime (micro-pausa antes do chicote)
	{
		t = 3.28,
		dir = Enum.PoseEasingDirection.In,
		p = {
			lt = { 0, -40, 0 },
			ltPos = { 0, -0.38, 0.48 },
			ut = { 24, -52, -12 },
			hd = { -10, 74, 10 },
			rUA = { 152, -18, 28 },
			rLA = { 40, 0, 0 },
			rH = { 26, 0, 0 },
			lUA = { 98, 26, -16 },
			lLA = { 12, 0, 0 },
			lH = { 10, 0, 0 },
			rUL = { -30, 0, 8 },
			rLL = { -44, 0, 0 },
			rF = { 46, 0, 0 },
			lUL = { 52, 0, -6 },
			lLL = { -34, 0, 0 },
			lF = { -16, 0, 0 },
		},
	},
	-- 9. Passagem supersônica da vara por cima da cabeça
	{
		t = 3.44,
		dir = Enum.PoseEasingDirection.In,
		p = {
			lt = { 0, 8, 0 },
			ltPos = { 0, -0.14, -0.05 },
			ut = { -6, 6, 4 },
			hd = { 6, -12, -2 },
			rUA = { 106, 6, 10 },
			rLA = { 12, 0, 0 },
			rH = { 12, 0, 0 },
			lUA = { 10, -10, -34 },
			lLA = { 54, 0, 0 },
			rUL = { -24, 0, 6 },
			rLL = { -16, 0, 0 },
			rF = { 30, 0, 0 },
			lUL = { 34, 0, -5 },
			lLL = { -24, 0, 0 },
			lF = { -6, 0, 0 },
		},
	},
	-- 10. SoltarLinha: impact frame com avanço total e chicote do pulso para o mar
	{
		t = 3.58,
		marker = "SoltarLinha",
		dir = Enum.PoseEasingDirection.Out,
		p = {
			lt = { 0, 26, 0 },
			ltPos = { 0, -0.22, -0.46 },
			ut = { -24, 32, 8 },
			hd = { 20, -46, -6 },
			rUA = { 60, 14, -6 },
			rLA = { 8, 0, 0 },
			rH = { -46, 0, 0 },
			lUA = { -44, -14, -30 },
			lLA = { 60, 0, 0 },
			lH = { -12, 0, 0 },
			rUL = { -38, 0, 6 },
			rLL = { -14, 0, 0 },
			rF = { 44, 0, 0 },
			lUL = { 42, 0, -5 },
			lLL = { -34, 0, 0 },
			lF = { -6, 0, 0 },
		},
	},
	-- 11. Follow-through heroico acompanhando a fruta voar
	{
		t = 4.00,
		dir = Enum.PoseEasingDirection.Out,
		p = {
			lt = { 0, 18, 0 },
			ltPos = { 0, -0.14, -0.34 },
			ut = { -14, 22, 4 },
			hd = { 12, -32, -3 },
			rUA = { 42, 10, 2 },
			rLA = { 24, 0, 0 },
			rH = { -30, 0, 0 },
			lUA = { -18, -6, -20 },
			lLA = { 42, 0, 0 },
			rUL = { -24, 0, 5 },
			rLL = { -12, 0, 0 },
			rF = { 28, 0, 0 },
			lUL = { 26, 0, -5 },
			lLL = { -22, 0, 0 },
			lF = { -4, 0, 0 },
		},
	},
	-- 12. SplashMar: recuo firme segurando a linha esticada
	{
		t = 4.45,
		marker = "SplashMar",
		p = {
			lt = { 0, 10, 0 },
			ltPos = { 0, -0.08, -0.18 },
			ut = { -6, 12, 0 },
			hd = { 4, -18, 0 },
			rUA = { 34, 8, 4 },
			rLA = { 44, 0, 0 },
			rH = { -18, 0, 0 },
			lUA = { 16, -8, 8 },
			lLA = { 54, 0, 0 },
			rUL = { -12, 0, 4 },
			rLL = { -10, 0, 0 },
			rF = { 16, 0, 0 },
			lUL = { 14, 0, -4 },
			lLL = { -12, 0, 0 },
			lF = { -2, 0, 0 },
		},
	},
	-- 13. Pose final estável de pesca
	{
		t = 5.20,
		p = {
			lt = { 0, 8, 0 },
			ltPos = { 0, -0.06, -0.14 },
			ut = { -5, 10, 0 },
			hd = { 2, -14, 0 },
			rUA = { 32, 8, 4 },
			rLA = { 48, 0, 0 },
			rH = { -16, 0, 0 },
			lUA = { 20, -10, 12 },
			lLA = { 56, 0, 0 },
			rUL = { -10, 0, 4 },
			rLL = { -8, 0, 0 },
			rF = { 14, 0, 0 },
			lUL = { 12, 0, -4 },
			lLL = { -10, 0, 0 },
			lF = { -2, 0, 0 },
		},
	},
}

local function makePose(name, cf, dir, parent)
	local p = Instance.new("Pose")
	p.Name = name
	p.CFrame = cf or CFrame.identity
	p.EasingStyle = Enum.PoseEasingStyle.Cubic
	p.EasingDirection = dir or Enum.PoseEasingDirection.InOut
	p.Parent = parent
	return p
end

local function vecRot(t)
	return if t then rot(t[1], t[2], t[3]) else CFrame.identity
end

local function vecPos(t)
	return if t then CFrame.new(t[1], t[2], t[3]) else CFrame.identity
end

-- Monta a KeyframeSequence (para registrar no Studio ou publicar pelo Animation Editor).
function ArremessoPesca.build(): KeyframeSequence
	local seq = Instance.new("KeyframeSequence")
	seq.Name = "ArremessoPesca"
	seq.Loop = false
	seq.Priority = Enum.AnimationPriority.Action
	for _, f in FRAMES do
		local kf = Instance.new("Keyframe")
		kf.Time = f.t
		kf.Parent = seq
		if f.marker then
			local m = Instance.new("KeyframeMarker")
			m.Name = f.marker
			kf:AddMarker(m)
		end
		local p, d = f.p, f.dir
		local root = makePose("HumanoidRootPart", CFrame.identity, d, kf)
		local lt = makePose("LowerTorso", vecPos(p.ltPos) * vecRot(p.lt), d, root)
		local ut = makePose("UpperTorso", vecRot(p.ut), d, lt)
		makePose("Head", vecRot(p.hd), d, ut)
		local rUA = makePose("RightUpperArm", vecRot(p.rUA), d, ut)
		local rLA = makePose("RightLowerArm", vecRot(p.rLA), d, rUA)
		makePose("RightHand", vecRot(p.rH), d, rLA)
		local lUA = makePose("LeftUpperArm", vecRot(p.lUA), d, ut)
		local lLA = makePose("LeftLowerArm", vecRot(p.lLA), d, lUA)
		makePose("LeftHand", vecRot(p.lH), d, lLA)
		local rUL = makePose("RightUpperLeg", vecRot(p.rUL), d, lt)
		local rLL = makePose("RightLowerLeg", vecRot(p.rLL), d, rUL)
		makePose("RightFoot", vecRot(p.rF), d, rLL)
		local lUL = makePose("LeftUpperLeg", vecRot(p.lUL), d, lt)
		local lLL = makePose("LeftLowerLeg", vecRot(p.lLL), d, lUL)
		makePose("LeftFoot", vecRot(p.lF), d, lLL)
	end
	return seq
end

return ArremessoPesca
