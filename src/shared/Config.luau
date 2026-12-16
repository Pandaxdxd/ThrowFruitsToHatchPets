--!strict
-- Configuração central do jogo. Todos os números de balanceamento ficam aqui.

return {
	DevMode = game:GetService("RunService"):IsStudio(),
	-- Painel de admin: além do dono do jogo (ou cargo 254+ no grupo dono) e de quem testa no Studio,
	-- coloque aqui os UserIds de quem também pode usar.
	AdminUserIds = {} :: { number },
	MaxPlayers = 12,

	-- Lançamento da isca (doca + medidor de força)
	ThrowCooldown = 1.0, -- segundos entre lançamentos
	MeterMax = 20, -- o medidor vai de 0 (vermelho, embaixo) a 20 (verde, em cima)
	MeterPeriod = 1.5, -- segundos para o ponteiro ir 0 → 20 → 0
	MeterLuckPerPoint = 0.1, -- sorte do lançamento = 1 + 0.1 * valor (x3 no 20)
	MeterClickTolerance = 0.5, -- s: diferença máxima aceita entre o clique do cliente e o servidor
	MinCastDistance = 8, -- studs
	DockRadius = 10, -- distância máxima da marca de lançamento na ponta da doca
	MaxCastAngle = 35, -- graus para os lados que o jogador pode mirar
	EventHookRadius = 30, -- isca a esta distância do Ovo Celestial fisga o evento

	-- Pescaria (mordida e minigame de puxar)
	BiteDelayMin = 1.2, -- segundos até o ovo morder
	BiteDelayMax = 3.0,
	ReelTimeoutSeconds = 30, -- tempo máximo do minigame
	ReelStartProgress = 0.3, -- progresso inicial (0..1)
	ReelFillPerSecond = 0.26, -- progresso/s com o ovo dentro da zona
	ReelDrainPerSecond = 0.16, -- progresso/s perdido fora da zona
	ReelMinTimeFactor = 0.8, -- servidor exige pelo menos 80% do tempo mínimo possível
	BaseCatchZone = 0.24, -- altura da zona de captura (fração da barra)
	BaseMarkerSpeed = 0.32, -- velocidade do ovo no minigame (dificuldade 1)

	-- Ovos
	MinContributionShare = 0.10, -- (ovo de evento) parte mínima para rolagens extras

	-- Ovo de evento
	EventEggIntervalSeconds = 600,
	EventEggWarningSeconds = 30,
	EventCatchesPerPlayer = 6, -- capturas necessárias por jogador no servidor
	EventEggDurationSeconds = 180,
	EventEggLuckMultiplier = 3,
	EventEggTopGuaranteedCount = 3, -- top 3 garantem Épico ou melhor
	EventEggMinShare = 0.01, -- 1% para ganhar a rolagem normal do evento

	-- Economia
	IncomeTickSeconds = 1,
	SellMultiplierSeconds = 30, -- vender = renda/s * 30
	AutoSellOnFullSeconds = 60, -- inventário cheio: vende auto por renda/s * 60
	BaseTeamSlots = 3,
	BaseInventorySize = 50,
	IndexZoneBonus = 0.10, -- +10% de renda por zona com índice completo
	RebirthIncomeBonus = 0.50, -- +50% por rebirth
	RebirthBaseCost = 1000000,
	RebirthCostGrowth = 3,

	-- Dados
	DataStoreName = "TFTHA_PlayerData_v1",
	LeaderboardStoreName = "TFTHA_Leaderboard_Hatches_v1",
	AutosaveSeconds = 60,
	LeaderboardRefreshSeconds = 120,

	-- Som (deixe "" para desativar; o SoundController ignora IDs vazios)
	Sounds = {
		Throw = "",
		Hit = "",
		Hatch = "",
		Legendary = "",
		Purchase = "",
		Error = "",
		Music = "",
	},
}
