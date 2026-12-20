--!nonstrict
-- Layout completo da ilha inicial compacta e parâmetros do canal reto.
-- Coordenadas em espaço do mundo (chão da ilha y = 0.2; nível da água y = 0.9; ponta da doca Z = -92).
-- Os 12 cercados ficam nas posições fixas do backend (X = ±33, ±99, ±165; Z = 92, 140) e NÃO entram aqui.
-- As margens, marcos, portais, doca e fim do canal também são posicionados pelo backend.

local CanalHalfWidth = 60 -- canal de 120 studs (aconchegante, proporcional às referências do dono)

local Island = {
	-- Chão da ilha + praia + montanhas coladas aos 12 cercados e emendadas sem frestas na margem Sakura
	{
		Model = "IslandGround",
		Params = { CanalHalfWidth = CanalHalfWidth },
		Position = Vector3.new(0, 0.2, 0),
		Yaw = 0,
	},

	-- Praça em mosaico + SpawnPad + avenidas até a doca e os 12 cercados
	{ Model = "Plaza", Position = Vector3.new(0, 0.2, 0), Yaw = 0 },

	-- Fonte escultural do Ovo Dourado no centro da praça
	{ Model = "Fountain", Position = Vector3.new(0, 0.5, 34), Yaw = 0 },

	-- Barracas de loja voltadas para o centro da praça
	{
		Model = "Stand",
		Params = { Stripe = Color3.fromHex("#E53935") },
		Position = Vector3.new(48, 0.2, 8),
		Yaw = 90,
		Role = "FruitStand",
	},
	{
		Model = "Stand",
		Params = { Stripe = Color3.fromHex("#1E88E5") },
		Position = Vector3.new(-48, 0.2, 8),
		Yaw = -90,
		Role = "RodStand",
	},

	-- Placar Troféu virado para a praça/SpawnPad + canteiro florido simétrico do outro lado
	{ Model = "Leaderboard", Position = Vector3.new(-30, 0.2, -25), Yaw = -160 },
	{ Model = "FlowerBed", Position = Vector3.new(30, 0.2, -25), Yaw = 160 },

	-- Bancos acolhedores na praça
	{ Model = "Bench", Position = Vector3.new(-22, 0.5, 34), Yaw = -90 },
	{ Model = "Bench", Position = Vector3.new(22, 0.5, 34), Yaw = 90 },
	{ Model = "Bench", Position = Vector3.new(-26, 0.5, -10), Yaw = 180 },
	{ Model = "Bench", Position = Vector3.new(26, 0.5, -10), Yaw = 180 },

	-- Coqueiros praianos na areia flanqueando a doca
	{ Model = "PalmTree", Params = { Scale = 1.2 }, Position = Vector3.new(-38, 0.2, -38), Yaw = 25 },
	{ Model = "PalmTree", Params = { Scale = 1.2 }, Position = Vector3.new(38, 0.2, -38), Yaw = -35 },
	{ Model = "PalmTree", Params = { Scale = 1.05 }, Position = Vector3.new(-54, 0.2, -46), Yaw = 15 },
	{ Model = "PalmTree", Params = { Scale = 1.05 }, Position = Vector3.new(54, 0.2, -46), Yaw = -20 },

	-- Postes com lanternas ao longo do eixo central (doca -> praça -> cercados)
	{ Model = "LampPost", Position = Vector3.new(-11.5, 0.2, -44), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(11.5, 0.2, -44), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(-11.5, 0.5, -18), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(11.5, 0.5, -18), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(-11.5, 0.5, 22), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(11.5, 0.5, 22), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(-11.5, 0.5, 54), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(11.5, 0.5, 54), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(-11.5, 0.2, 86), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(11.5, 0.2, 86), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(-11.5, 0.2, 116), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(11.5, 0.2, 116), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(-11.5, 0.2, 144), Yaw = 0 },
	{ Model = "LampPost", Position = Vector3.new(11.5, 0.2, 144), Yaw = 0 },

	-- Árvores nos patamares costeiros abraçando a praça e ligando à margem Sakura (y = 5.9)
	{ Model = "SakuraTree", Params = { Scale = 1.2 }, Position = Vector3.new(-92, 5.9, -70), Yaw = 20 },
	{ Model = "OakTree", Params = { Scale = 1.25 }, Position = Vector3.new(-98, 5.9, -24), Yaw = 65 },
	{ Model = "SakuraTree", Params = { Scale = 1.2 }, Position = Vector3.new(-92, 5.9, 28), Yaw = 110 },
	{ Model = "OakTree", Params = { Scale = 1.3 }, Position = Vector3.new(-142, 5.9, -48), Yaw = 140 },
	{ Model = "SakuraTree", Params = { Scale = 1.3 }, Position = Vector3.new(-144, 5.9, 14), Yaw = 45 },

	{ Model = "SakuraTree", Params = { Scale = 1.2 }, Position = Vector3.new(92, 5.9, -70), Yaw = -25 },
	{ Model = "OakTree", Params = { Scale = 1.25 }, Position = Vector3.new(98, 5.9, -24), Yaw = -70 },
	{ Model = "SakuraTree", Params = { Scale = 1.2 }, Position = Vector3.new(92, 5.9, 28), Yaw = -105 },
	{ Model = "OakTree", Params = { Scale = 1.3 }, Position = Vector3.new(142, 5.9, -48), Yaw = -135 },
	{ Model = "SakuraTree", Params = { Scale = 1.3 }, Position = Vector3.new(144, 5.9, 14), Yaw = -40 },

	-- Árvores nos degraus altos laterais da praça (y = 22.9 e y = 39.9)
	{ Model = "OakTree", Params = { Scale = 1.35 }, Position = Vector3.new(-182, 22.9, -62), Yaw = 30 },
	{ Model = "SakuraTree", Params = { Scale = 1.35 }, Position = Vector3.new(-182, 22.9, -8), Yaw = 80 },
	{ Model = "OakTree", Params = { Scale = 1.4 }, Position = Vector3.new(-202, 39.9, -36), Yaw = 120 },
	{ Model = "SakuraTree", Params = { Scale = 1.4 }, Position = Vector3.new(-202, 39.9, 24), Yaw = 15 },

	{ Model = "OakTree", Params = { Scale = 1.35 }, Position = Vector3.new(182, 22.9, -62), Yaw = -30 },
	{ Model = "SakuraTree", Params = { Scale = 1.35 }, Position = Vector3.new(182, 22.9, -8), Yaw = -80 },
	{ Model = "OakTree", Params = { Scale = 1.4 }, Position = Vector3.new(202, 39.9, -36), Yaw = -120 },
	{ Model = "SakuraTree", Params = { Scale = 1.4 }, Position = Vector3.new(202, 39.9, 24), Yaw = -15 },

	-- Árvores nas montanhas laterais coladas aos 12 cercados (y = 16.6 e y = 39.9)
	{ Model = "OakTree", Params = { Scale = 1.25 }, Position = Vector3.new(-202, 16.6, 74), Yaw = 40 },
	{ Model = "SakuraTree", Params = { Scale = 1.3 }, Position = Vector3.new(-202, 16.6, 114), Yaw = 95 },
	{ Model = "OakTree", Params = { Scale = 1.25 }, Position = Vector3.new(-202, 16.6, 152), Yaw = 150 },
	{ Model = "OakTree", Params = { Scale = 1.4 }, Position = Vector3.new(-224, 39.9, 94), Yaw = 20 },
	{ Model = "SakuraTree", Params = { Scale = 1.4 }, Position = Vector3.new(-224, 39.9, 146), Yaw = 70 },

	{ Model = "OakTree", Params = { Scale = 1.25 }, Position = Vector3.new(202, 16.6, 74), Yaw = -40 },
	{ Model = "SakuraTree", Params = { Scale = 1.3 }, Position = Vector3.new(202, 16.6, 114), Yaw = -95 },
	{ Model = "OakTree", Params = { Scale = 1.25 }, Position = Vector3.new(202, 16.6, 152), Yaw = -150 },
	{ Model = "OakTree", Params = { Scale = 1.4 }, Position = Vector3.new(224, 39.9, 94), Yaw = -20 },
	{ Model = "SakuraTree", Params = { Scale = 1.4 }, Position = Vector3.new(224, 39.9, 146), Yaw = -70 },

	-- Árvores na montanha traseira colada atrás dos cercados (y = 15.8 e y = 32.7, deixando a cachoeira livre!)
	{ Model = "SakuraTree", Params = { Scale = 1.3 }, Position = Vector3.new(-164, 15.8, 173), Yaw = 15 },
	{ Model = "OakTree", Params = { Scale = 1.35 }, Position = Vector3.new(-118, 15.8, 173), Yaw = 60 },
	{ Model = "SakuraTree", Params = { Scale = 1.3 }, Position = Vector3.new(-68, 15.8, 173), Yaw = 110 },
	{ Model = "OakTree", Params = { Scale = 1.25 }, Position = Vector3.new(-28, 15.8, 173), Yaw = 160 },
	{ Model = "OakTree", Params = { Scale = 1.25 }, Position = Vector3.new(28, 15.8, 173), Yaw = -160 },
	{ Model = "SakuraTree", Params = { Scale = 1.3 }, Position = Vector3.new(68, 15.8, 173), Yaw = -110 },
	{ Model = "OakTree", Params = { Scale = 1.35 }, Position = Vector3.new(118, 15.8, 173), Yaw = -60 },
	{ Model = "SakuraTree", Params = { Scale = 1.3 }, Position = Vector3.new(164, 15.8, 173), Yaw = -15 },

	{ Model = "OakTree", Params = { Scale = 1.45 }, Position = Vector3.new(-142, 32.7, 195), Yaw = 45 },
	{ Model = "SakuraTree", Params = { Scale = 1.45 }, Position = Vector3.new(-88, 32.7, 195), Yaw = 90 },
	{ Model = "OakTree", Params = { Scale = 1.45 }, Position = Vector3.new(-36, 32.7, 195), Yaw = 135 },
	{ Model = "OakTree", Params = { Scale = 1.45 }, Position = Vector3.new(36, 32.7, 195), Yaw = -135 },
	{ Model = "SakuraTree", Params = { Scale = 1.45 }, Position = Vector3.new(88, 32.7, 195), Yaw = -90 },
	{ Model = "OakTree", Params = { Scale = 1.45 }, Position = Vector3.new(142, 32.7, 195), Yaw = -45 },
}

return {
	CanalHalfWidth = CanalHalfWidth,
	BankSegmentLength = 100,
	LandmarkGap = 150,
	Island = Island,
}
