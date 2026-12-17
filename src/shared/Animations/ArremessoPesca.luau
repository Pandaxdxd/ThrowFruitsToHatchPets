--!nonstrict
-- Animação "ArremessoPesca" (poses feitas à mão): pega a vara, coloca a isca no anzol, faz o impulso e
-- arremessa no mar. Marcadores: PegarVara (0,55), PegarIsca (1,40), IscaNoAnzol (2,18),
-- SoltarLinha (3,76), SplashMar (4,45). Pose de "pronto para lançar" em 2,66.
--
-- No jogo publicado a animação toca pelo Config.FishingAnimationId (asset publicado). Enquanto ele estiver
-- vazio, o cliente monta esta KeyframeSequence e registra um id temporário (só funciona no Studio).

local ArremessoPesca = {
	ReadyTime = 2.66, -- pose segurando a vara com a isca, enquanto o medidor de força está na tela
	Markers = {
		IscaNoAnzol = 2.18,
		SoltarLinha = 3.76,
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
	-- 1. Pegando a vara
	{
		t = 0.00,
		p = {
			ut = { -2, 0, 0 },
			rUA = { 6, 0, 7 },
			rLA = { 12, 0, 0 },
			lUA = { 6, 0, -7 },
			lLA = { 12, 0, 0 },
		},
	},
	{
		t = 0.34,
		p = {
			lt = { 0, -14, 0 },
			ltPos = { 0, -0.05, 0 },
			ut = { -8, -20, 0 },
			hd = { -12, -26, 0 },
			rUA = { 34, -10, 22 },
			rLA = { 28, 0, 0 },
			lUA = { 8, 0, -10 },
			lLA = { 18, 0, 0 },
		},
	},
	{
		t = 0.55,
		marker = "PegarVara",
		p = {
			lt = { 0, -18, 0 },
			ltPos = { 0, -0.08, 0 },
			ut = { -10, -26, 0 },
			hd = { -14, -28, 0 },
			rUA = { 42, -12, 24 },
			rLA = { 32, 0, 0 },
			rH = { -6, 0, 0 },
			lUA = { 10, 0, -12 },
			lLA = { 22, 0, 0 },
		},
	},
	{
		t = 1.12,
		p = {
			ltPos = { 0, -0.02, 0 },
			ut = { -5, 4, 0 },
			hd = { -14, 4, 0 },
			rUA = { 34, 16, -14 },
			rLA = { 74, 0, 0 },
			rH = { 14, 0, 0 },
			lUA = { 14, 0, -12 },
			lLA = { 24, 0, 0 },
		},
	},
	-- 2. Colocando a isca no anzol
	{
		t = 1.40,
		marker = "PegarIsca",
		p = {
			lt = { 0, 12, 0 },
			ltPos = { 0, -0.14, 0 },
			ut = { -14, 18, 8 },
			hd = { -26, 24, 0 },
			rUA = { 32, 16, -12 },
			rLA = { 76, 0, 0 },
			rH = { 14, 0, 0 },
			lUA = { 26, 12, -26 },
			lLA = { 16, 0, 0 },
			rUL = { 12, 0, 3 },
			rLL = { -20, 0, 0 },
			lUL = { 16, 0, -3 },
			lLL = { -24, 0, 0 },
		},
	},
	{
		t = 1.78,
		p = {
			lt = { 0, 4, 0 },
			ltPos = { 0, -0.04, 0 },
			ut = { -10, 6, 0 },
			hd = { -24, 2, 0 },
			rUA = { 30, 16, -16 },
			rLA = { 78, 0, 0 },
			rH = { 16, 0, 0 },
			lUA = { 44, -18, 24 },
			lLA = { 62, 0, 0 },
			lH = { 10, 0, 0 },
		},
	},
	{
		t = 2.02,
		p = {
			lt = { 0, 4, 0 },
			ltPos = { 0, -0.05, 0 },
			ut = { -12, 5, 0 },
			hd = { -27, 0, -5 },
			rUA = { 30, 16, -16 },
			rLA = { 78, 0, 0 },
			rH = { 18, 0, 0 },
			lUA = { 48, -22, 28 },
			lLA = { 68, 0, 0 },
			lH = { -12, 0, 0 },
		},
	},
	{
		t = 2.18,
		marker = "IscaNoAnzol",
		p = {
			lt = { 0, 4, 0 },
			ltPos = { 0, -0.04, 0 },
			ut = { -10, 6, 0 },
			hd = { -24, 0, 4 },
			rUA = { 31, 16, -15 },
			rLA = { 76, 0, 0 },
			rH = { 15, 0, 0 },
			lUA = { 43, -16, 22 },
			lLA = { 60, 0, 0 },
			lH = { 12, 0, 0 },
		},
	},
	{
		t = 2.66,
		p = {
			lt = { 0, -6, 0 },
			ltPos = { 0, -0.04, 0 },
			ut = { -2, -8, 0 },
			hd = { 4, 4, 0 },
			rUA = { 48, 6, 6 },
			rLA = { 54, 0, 0 },
			rH = { 6, 0, 0 },
			lUA = { 36, 4, -14 },
			lLA = { 28, 0, 0 },
			rUL = { -8, 0, 3 },
			rLL = { -10, 0, 0 },
			lUL = { 12, 0, -3 },
			lLL = { -12, 0, 0 },
		},
	},
	-- 3. Preparação / impulso para tacar longe
	{
		t = 3.35,
		p = {
			lt = { 0, -22, 0 },
			ltPos = { 0, -0.18, 0.25 },
			ut = { 16, -38, -8 },
			hd = { -6, 52, 6 },
			rUA = { 122, -12, 22 },
			rLA = { 24, 0, 0 },
			rH = { 12, 0, 0 },
			lUA = { 80, 16, -10 },
			lLA = { 16, 0, 0 },
			rUL = { -18, 0, 6 },
			rLL = { -24, 0, 0 },
			rF = { 28, 0, 0 },
			lUL = { 34, 0, -5 },
			lLL = { -22, 0, 0 },
			lF = { -12, 0, 0 },
		},
	},
	{
		t = 3.54,
		dir = Enum.PoseEasingDirection.In,
		p = {
			lt = { 0, -25, 0 },
			ltPos = { 0, -0.22, 0.30 },
			ut = { 19, -42, -9 },
			hd = { -8, 58, 7 },
			rUA = { 128, -14, 24 },
			rLA = { 28, 0, 0 },
			rH = { 16, 0, 0 },
			lUA = { 84, 18, -12 },
			lLA = { 14, 0, 0 },
			rUL = { -20, 0, 6 },
			rLL = { -28, 0, 0 },
			rF = { 32, 0, 0 },
			lUL = { 38, 0, -5 },
			lLL = { -24, 0, 0 },
			lF = { -14, 0, 0 },
		},
	},
	-- 4. Chicote e arremesso para o mar
	{
		t = 3.66,
		dir = Enum.PoseEasingDirection.In,
		p = {
			lt = { 0, 6, 0 },
			ltPos = { 0, -0.12, -0.05 },
			ut = { -2, 2, 2 },
			hd = { 4, -6, 0 },
			rUA = { 106, 4, 10 },
			rLA = { 16, 0, 0 },
			rH = { 18, 0, 0 },
			lUA = { 22, -8, -26 },
			lLA = { 48, 0, 0 },
			rUL = { -22, 0, 5 },
			rLL = { -14, 0, 0 },
			rF = { 28, 0, 0 },
			lUL = { 30, 0, -4 },
			lLL = { -22, 0, 0 },
			lF = { -8, 0, 0 },
		},
	},
	{
		t = 3.76,
		marker = "SoltarLinha",
		dir = Enum.PoseEasingDirection.Out,
		p = {
			lt = { 0, 18, 0 },
			ltPos = { 0, -0.14, -0.30 },
			ut = { -18, 24, 6 },
			hd = { 16, -34, -4 },
			rUA = { 74, 12, -4 },
			rLA = { 12, 0, 0 },
			rH = { -32, 0, 0 },
			lUA = { -24, -10, -24 },
			lLA = { 52, 0, 0 },
			rUL = { -30, 0, 5 },
			rLL = { -12, 0, 0 },
			rF = { 34, 0, 0 },
			lUL = { 32, 0, -4 },
			lLL = { -26, 0, 0 },
			lF = { -6, 0, 0 },
		},
	},
	-- 5. Follow-through e pose de pesca
	{
		t = 4.02,
		p = {
			lt = { 0, 14, 0 },
			ltPos = { 0, -0.10, -0.26 },
			ut = { -12, 18, 3 },
			hd = { 10, -26, -2 },
			rUA = { 52, 8, 2 },
			rLA = { 30, 0, 0 },
			rH = { -22, 0, 0 },
			lUA = { -8, 0, -16 },
			lLA = { 36, 0, 0 },
			rUL = { -22, 0, 4 },
			rLL = { -10, 0, 0 },
			rF = { 26, 0, 0 },
			lUL = { 24, 0, -4 },
			lLL = { -18, 0, 0 },
			lF = { -6, 0, 0 },
		},
	},
	{
		t = 4.45,
		marker = "SplashMar",
		p = {
			lt = { 0, 8, 0 },
			ltPos = { 0, -0.05, -0.14 },
			ut = { -6, 10, 0 },
			hd = { 2, -14, 0 },
			rUA = { 36, 8, 4 },
			rLA = { 46, 0, 0 },
			rH = { -18, 0, 0 },
			lUA = { 18, -10, 10 },
			lLA = { 54, 0, 0 },
			rUL = { -10, 0, 4 },
			rLL = { -8, 0, 0 },
			rF = { 16, 0, 0 },
			lUL = { 12, 0, -4 },
			lLL = { -10, 0, 0 },
			lF = { -2, 0, 0 },
		},
	},
	{
		t = 5.40,
		p = {
			lt = { 0, 6, 0 },
			ltPos = { 0, -0.04, -0.14 },
			ut = { -5, 8, 0 },
			hd = { 1, -10, 0 },
			rUA = { 34, 8, 4 },
			rLA = { 48, 0, 0 },
			rH = { -16, 0, 0 },
			lUA = { 20, -10, 12 },
			lLA = { 56, 0, 0 },
			rUL = { -10, 0, 4 },
			rLL = { -8, 0, 0 },
			rF = { 16, 0, 0 },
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
