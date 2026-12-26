--!strict
-- Configuração central do jogo. Todos os números de balanceamento ficam aqui.

return {
	DevMode = game:GetService("RunService"):IsStudio(),
	-- Painel de admin: além do dono do jogo (ou cargo 254+ no grupo dono) e de quem testa no Studio,
	-- coloque aqui os UserIds de quem também pode usar.
	AdminUserIds = {} :: { number },
	MaxPlayers = 12,

	-- Lançamento da isca (doca + medidor de força)
	ThrowCooldown = 2.5, -- s entre lançamentos (mínimo do servidor, mesmo com as animações desligadas)
	MeterMax = 20, -- o medidor vai de 0 (vermelho, embaixo) a 20 (verde, em cima)
	MeterPeriod = 1.5, -- segundos para o ponteiro ir 0 → 20 → 0
	MeterLuckPerPoint = 0.1, -- sorte do lançamento = 1 + 0.1 * valor (x3 no 20)
	MeterClickTolerance = 0.5, -- s: diferença máxima aceita entre o clique do cliente e o servidor
	MinCastDistance = 8, -- studs
	DockRadius = 10, -- distância máxima da marca de lançamento na ponta da doca
	MaxCastAngle = 35, -- graus para os lados que o jogador pode mirar

	-- Cinemática do lançamento (cliente): entrada com a vara, dados, câmera seguindo a fruta e o ovo rachando.
	-- Animação "ArremessoPesca" (shared/Animations): pega a vara, isca no anzol, impulso e arremesso.
	-- Deixe "" até publicar a animação; no Studio o cliente usa um id temporário da KeyframeSequence.
	-- Depois de publicar pelo Animation Editor, cole aqui o id ("rbxassetid://...").
	FishingAnimationId = "",
	-- Animação "PuxarPeixe" (treino de Força no lago). Vazio = id temporário no Studio; publicar e colar aqui.
	TrainingAnimationId = "",
	HatchAnnounceDelay = 7, -- s: anúncio de Lendário/Mítico para os outros jogadores espera um pouco (sem spoiler)

	-- Dados da Sorte: a sorte bruta (dados × força × upgrades × passes) entra numa curva logarítmica,
	-- para multiplicadores enormes não tornarem o Mítico comum. sorteEfetiva = 1 + fator × log10(bruta).
	LuckLogFactor = 0.5,
	-- Secreto e Divino: sorteio próprio, antes da tabela normal, só nas ilhas que já têm um.
	-- A sorte multiplica a chance até MaxLuck (o teto chega com sorte bruta de 10^SpecialLuckTop).
	SpecialOdds = {
		Divine = { Odds = 250000, MaxLuck = 2 },
		Secret = { Odds = 50000, MaxLuck = 5 },
	},
	SpecialLuckTop = 6,

	-- Economia
	IncomeTickSeconds = 1,
	SellMultiplierSeconds = 30, -- vender = renda/s * 30
	AutoSellOnFullSeconds = 60, -- inventário cheio: vende auto por renda/s * 60
	BaseTeamSlots = 5,
	BaseInventorySize = 50,
	IndexZoneBonus = 0.10, -- +10% de renda por zona com índice completo
	RebirthIncomeBonus = 0.50, -- +50% por rebirth
	RebirthBaseCost = 1000000,
	RebirthCostGrowth = 3,

	-- Dados
	DataStoreName = "TFTHA_PlayerData_v2", -- v2: remake com Dados da Sorte (dados zerados)
	LeaderboardStoreName = "TFTHA_Leaderboard_Hatches_v1",
	AutosaveSeconds = 60,
	LeaderboardRefreshSeconds = 120,

	-- Som (deixe "" para desativar; o SoundController ignora IDs vazios)
	Sounds = {
		Throw = "rbxassetid://72030649628265",
		Hit = "rbxassetid://118157289825929",
		Hatch = "rbxassetid://138643850888082",
		Legendary = "rbxassetid://82576161863867",
		Purchase = "rbxassetid://82004990042179",
		Error = "rbxassetid://79546399426805",
		Music = "rbxassetid://108148069472494",
		BaitHook = "rbxassetid://111722052536688",
		ChargeLoop = "rbxassetid://128380872502947",
		DiceRoll = "rbxassetid://78527783977446",
		DiceConverge = "rbxassetid://83339996560543",
		WaterSplash = "rbxassetid://92731431144653",
		EggSuspense = "rbxassetid://110789497675999",
		-- treino no lago (frontend, "Ilha Acústica")
		TrainStart = "rbxassetid://129658712033349",
		TrainPull = "rbxassetid://89498434483967",
		TrainGain = "rbxassetid://119291535652369",
		TrainUpgrade = "rbxassetid://100660378973827",
		TrainExit = "rbxassetid://99283849738770",
		-- captura do Leviatã Divino (arquivos em assets/sounds/leviata)
		ImpactoAnime = "rbxassetid://118937574235306",
		LeviataSombra = "rbxassetid://107057772376990",
		LeviataOlho = "rbxassetid://101178194456946",
		LeviataEmerge = "rbxassetid://78339580811928",
		LeviataInspira = "rbxassetid://136384519619748",
		LeviataMordida = "rbxassetid://107644115811531",
		LeviataLinha = "rbxassetid://75413341945086",
		LeviataPuxao = "rbxassetid://96458170114284",
		LeviataInvestida = "rbxassetid://112037378104815",
		LeviataSalto = "rbxassetid://114081138782540",
		LeviataRugido = "rbxassetid://130999804088685",
		LeviataTitulo = "rbxassetid://122934837236789",
	},
}
