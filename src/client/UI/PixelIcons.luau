--!strict
-- Ícones em pixel art (10x10 e 12x12) no estilo Dark Pixel-Voxel:
-- inclui todas as frutas, varas e ícones de interface (moeda, força, ovo, mochila, upgrades,
-- índice, rebirth, loja, configurações, admin, trevo, casa e o ícone do Mapa do Mar!).
-- Pula pixels transparentes para economizar instâncias e usa sobreposição mínima contra frestas.

local PixelIcons = {}

type Icon = { rows: { string }, palette: { [string]: string } }

local OUTLINE = "#0E202B"

local ICONS: { [string]: Icon } = {
	-- =====================================================================
	-- Frutas (iscas) — mantidos todos os ids originais
	-- =====================================================================
	-- Maçã (Iscas) em 16x16 detalhada com brilho especular, cabinho e folha esmeralda
	apple = {
		rows = {
			".......KK.KKK...",
			"......KBBKGEGK..",
			".......KBKGGGFK.",
			"...KKKKKBKKGGK..",
			"..KRRRRKKBKRKK..",
			".KRRLLRRRRRRRRK.",
			".KRLWWWRRRRRRDK.",
			".KRLWWRRRRRRRDK.",
			".KRRRRRRRRRRRDK.",
			".KRRRRRRRRRRDDK.",
			".KRRRRRRRRRRDDK.",
			"..KRRRRRRRRDDK..",
			"..KRRRRRRRDDDK..",
			"...KRRDDDDDDK...",
			"....KKKKKKKK....",
			"................",
		},
		palette = {
			R = "#E52B2B",
			L = "#FF6B6B",
			W = "#FFF2F2",
			D = "#9C1414",
			B = "#6E3B1D",
			G = "#2EAD52",
			E = "#7BF096",
			F = "#1A6E33",
		},
	},
	banana = {
		rows = {
			"........BK",
			".......KYK",
			"......KYYK",
			".....KYYK.",
			"...KKYYYK.",
			".KKYYYYK..",
			"KYYYYYKK..",
			"KDYYKK....",
			".KKK......",
			"..........",
		},
		palette = { Y = "#FDD835", D = "#F9A825", B = "#6D4C41" },
	},
	grape = {
		rows = {
			"....GB....",
			".....B....",
			"..KKKKKK..",
			".KPPKPPK..",
			"KPWPPPPPK.",
			"KPPKPPKPK.",
			".KPPPPPK..",
			"..KPPPK...",
			"...KPK....",
			"....K.....",
		},
		palette = { P = "#8E24AA", W = "#E1BEE7", G = "#43A047", B = "#6D4C41" },
	},
	watermelon = {
		rows = {
			"..........",
			"KKKKKKKKKK",
			"KRRRRRRRRK",
			"KRSRRSRRRK",
			".KRRRRSRK.",
			".KWWWWWWK.",
			"..KGGGGK..",
			"...KKKK...",
			"..........",
			"..........",
		},
		palette = { R = "#EF5350", S = "#212121", W = "#F1F8E9", G = "#43A047" },
	},
	dragonfruit = {
		rows = {
			"....GG....",
			"...GKKG...",
			"..KPPPPK..",
			".KPGPPGPK.",
			".KPPWPPPK.",
			".KGPPPGPK.",
			".KPPPPPPK.",
			"..KPGPPK..",
			"...KKKK...",
			"..........",
		},
		palette = { P = "#EC407A", W = "#F8BBD0", G = "#7CB342" },
	},
	-- Maçã Dourada 16x16 com brilho encantado e folha esmeralda
	golden_apple = {
		rows = {
			".......KK.KKK...",
			"......KBBKGEGK..",
			".K.....KBKGGGFK.",
			"KWKKKKKKBKKGGK..",
			".KKYYYYKKBKYKK..",
			".KYYLLYYYYYYYYK.",
			".KYLWWWYYYYYYOK.",
			".KYLWWYYYYYYYOK.",
			".KYYYYYYYYYYYOK.",
			".KYYYYYYYYYYOOK.",
			".KYYYYYYYYYYOOK.",
			"..KYYYYYYYYOOK..",
			"..KYYYYYYYOOOK..",
			"...KYYOOOOOOK...",
			"....KKKKKKKK....",
			"................",
		},
		palette = {
			Y = "#F5A600",
			L = "#FFE566",
			W = "#FFFFFF",
			O = "#A65B00",
			B = "#5C3116",
			G = "#2EAD52",
			E = "#7BF096",
			F = "#1A6E33",
		},
	},
	star_fruit = {
		rows = {
			"....KK....",
			"...KYYK...",
			"KKKYYYYKKK",
			"KYYYWYYYYK",
			".KYYYYYYK.",
			"..KYYYYK..",
			".KYYKKYYK.",
			".KYK..KYK.",
			".KK....KK.",
			"..........",
		},
		palette = { Y = "#FFEB3B", W = "#FFFDE7" },
	},
	-- Fruta Cósmica 16x16 com esfera galáctica, nebulosa ciano, estrelas e anel dourado
	cosmic_fruit = {
		rows = {
			".....KKKKKK.....",
			"...KKPPVVPPKK...",
			"..KPPVCCCCVPPK..",
			".KPPCCVVPPYPPDK.",
			".KPCVVPPPYYPPDK.",
			"KPPVVPPPPPPDKGGK",
			"KPPYPPPPPPKGGWGK",
			"KPPPPPGGGGGWWKDK",
			"KPPGGGGGWWKKPDDK",
			"KGWWGGGGKKPPPDDK",
			"KGGKKPPPPCCPPDDK",
			".KKPPYPPPPCPDDK.",
			".KPPPPPDDDDDDDK.",
			"..KPPDDDDDDDDK..",
			"...KKDDDDDDKK...",
			".....KKKKKK.....",
		},
		palette = {
			P = "#361882",
			V = "#683BD6",
			D = "#1B0B4D",
			C = "#38F2FF",
			Y = "#FFD54F",
			G = "#FFD54F",
			W = "#FFF9C4",
		},
	},

	-- =====================================================================
	-- Ícones de UI & Hotbar (pixel art 16x16 detalhado)
	-- =====================================================================
	-- Moeda 16x16 dourada octogonal com relevo interno, brilho especular e borda âmbar
	coin = {
		rows = {
			"....KKKKKKKK....",
			"..KKLLLLYYYYKK..",
			".KLLYYYYYYYYDDK.",
			".KLYYDDDDDDYYDK.",
			"KLYYDWWYYYYDDYDK",
			"KLYYDWYWWYYDDYDK",
			"KLYYDYYWLYYDDYDK",
			"KLYYDYYWLYYDDYDK",
			"KLYYDYYWLYYDDYDK",
			"KLYYDYYLLYYDDYDK",
			"KLYYDDYYYYDDDYDK",
			"KLYYDDDDDDDDDYDK",
			".KYYYYDDDDDDYDK.",
			".KDDYYYYYYYYDDK.",
			"..KKDDDDDDDDKK..",
			"....KKKKKKKK....",
		},
		palette = {
			Y = "#FFD23F",
			L = "#FFF7B2",
			W = "#FFFFFF",
			D = "#C47A00",
		},
	},
	-- Saco de Moedas 16x16 de couro com laço vermelho e medalhão dourado (Loja)
	coin_bag = {
		rows = {
			"....KKK..KKK....",
			"...KLLBKKBLLK...",
			"....KLBBBBBK....",
			"....KKRRRRKK....",
			"...KRRRRRRRRK...",
			"..KLLBBBBBBDDK..",
			".KLLBBBBBBBBDDK.",
			"KLLBBBKGGKBBBDDK",
			"KLBBBKGYGGKBBDDK",
			"KBBBBKGWWGKBBDDK",
			"KBBBBKGYGGKBBDDK",
			"KBBBBBKGGKBBBDDK",
			".KBBBBBBBBBBDDK.",
			".KBBDDDDDDDDDDK.",
			"..KKKKKKKKKKKK..",
			"................",
		},
		palette = {
			L = "#E5B278",
			B = "#B5743A",
			D = "#6E401A",
			R = "#E53935",
			G = "#FFD54F",
			Y = "#D98A00",
			W = "#FFF9C4",
		},
	},
	-- Baú de Moedas 16x16 aberto transbordando ouro e rubi (Loja)
	coin_chest = {
		rows = {
			"..KKKKKKKKKKKK..",
			".KSSBBBBBBBBSSK.",
			"KSSBBLLLLLLBBSSK",
			"KSSBBBBBBBBBBSSK",
			"KSSKKKYYYYKKKSSK",
			".KKYYWYYRRYYWKK.",
			"KYYYYYYYYYYYYYYK",
			"KKKKKKKKKKKKKKKK",
			"KSSBBBBKKBBBBSSK",
			"KSSBBBBGGDBBBSSK",
			"KSSDDDDGGDDDDSSK",
			"KSSBBBBKKBBBBSSK",
			"KSSBBBBBBBBBBSSK",
			"KSSDDDDDDDDDDSSK",
			".KKKKKKKKKKKKKK.",
			"................",
		},
		palette = {
			S = "#B0C4D1",
			B = "#9C5525",
			L = "#D48848",
			D = "#5E3012",
			Y = "#FFD54F",
			W = "#FFFFFF",
			R = "#FF3B6B",
			G = "#FFE066",
		},
	},
	-- =====================================================================
	-- Ícones de estado (substituem os emojis da interface)
	-- =====================================================================
	lock = {
		rows = {
			"...KKKK...",
			"..KLLLLK..",
			".KL.KK.LK.",
			".KL.KK.LK.",
			"KKKKKKKKKK",
			"KLLLLGGGGK",
			"KLGGKKGGDK",
			"KGGGKKGGDK",
			"KGDDDDDDDK",
			"KKKKKKKKKK",
		},
		palette = { G = "#B8CCD6", L = "#EBF5FA", D = "#6D8594" },
	},
	target = {
		rows = {
			"..KKKKKK..",
			".KCCCCCCK.",
			"KCWWWWWWCK",
			"KCWCCCCWCK",
			"KCWCYYCWCK",
			"KCWCYYCWCK",
			"KCWCCCCWCK",
			"KCWWWWWWCK",
			".KCCCCCCK.",
			"..KKKKKK..",
		},
		palette = { C = "#F28E82", W = "#FDECC4", Y = "#0E202B" },
	},
	check = {
		rows = {
			".........K",
			"........KG",
			".......KGK",
			"K.....KGGK",
			"GK...KGGK.",
			"KGK.KGGK..",
			".KGKGGK...",
			"..KGGGK...",
			"...KGK....",
			"....K.....",
		},
		palette = { G = "#4ADE80" },
	},
	trophy = {
		rows = {
			"KKKKKKKKKK",
			"KYLYYYYYDK",
			"YKYLYYYDKY",
			"YKYYYYYDKY",
			".KKYYYYDK.",
			"...KYYDK..",
			"....KDK...",
			"...KYYDK..",
			"..KBBBBBK.",
			"..KKKKKKK.",
		},
		palette = { Y = "#FFC93C", L = "#FFF59D", D = "#C68400", B = "#8D5A2B" },
	},
	fish = {
		rows = {
			"..........",
			"..KKKK...K",
			".KBBBBK.KB",
			"KBWKBBBKBK",
			"KBBBBBBBBK",
			"KBBLLLBKBK",
			".KBBBBK.KB",
			"..KKKK...K",
			"..........",
			"..........",
		},
		palette = { B = "#1E9BF0", L = "#BDE6FF", W = "#FFFFFF" },
	},
	star = {
		rows = {
			"....KK....",
			"....KYK...",
			"...KYYK...",
			"KKKKYLYKKK",
			"KYYYYLYYYK",
			".KYYYYYYK.",
			"..KYYYYK..",
			".KYYKKYYK.",
			".KYK..KYK.",
			".KK....KK.",
		},
		palette = { Y = "#FFC93C", L = "#FFF59D" },
	},
	-- Força: braço flexionado 16x16 detalhado com punho, bíceps e manga azul
	strength = {
		rows = {
			"................",
			"...KKKKK........",
			"..KLLSSSK.......",
			".KLSDSDSK.......",
			".KLLSSSK.KKKK...",
			"..KSSSK.KLLLLK..",
			"..KLSSKKLLSSSSK.",
			".KLLSSKLLSSSSSK.",
			".KLSSSSKLSSSSSKK",
			".KLSSSSSSSSSSKBK",
			".KLSSSSSSSSSKBCK",
			".KSDSSSSSSSKBBCK",
			"..KDDDDDDDDKBBBK",
			"...KKKKKKKKKKKK.",
			"................",
			"................",
		},
		palette = {
			L = "#FFE2BD",
			S = "#FFA754",
			D = "#C9661E",
			B = "#1E78D9",
			C = "#73C6FF",
		},
	},
	-- Raio elétrico dourado 16x16 com núcleo branco brilhante (Auto Pesca)
	bolt = {
		rows = {
			".......KKKKKK...",
			"......KWWYYYYK..",
			".....KWWYYYYK...",
			"....KWWYYYYK....",
			"...KWWYYYYK.....",
			"..KWWYYYYKKKKK..",
			".KWWYYYYYYYYYYK.",
			".KKKKKKKYYYYOK..",
			".......KYYYOOK..",
			"......KWWYOOK...",
			".....KWWYOOK....",
			"....KWWYOOK.....",
			"...KWWYOOK......",
			"...KYYOOK.......",
			"...KYOK.........",
			"...KKK..........",
		},
		palette = {
			W = "#FFFCE0",
			Y = "#FFD53D",
			O = "#E8820C",
		},
	},
	egg = {
		rows = {
			"...KKKK...",
			"..KWWWWK..",
			".KWWPPWWK.",
			".KWWPPWWK.",
			"KWWWWWWWWK",
			"KPPWWWWPPK",
			"KPPWWDDWWK",
			".KWWDDDDK.",
			"..KDDDDK..",
			"...KKKK...",
		},
		palette = { W = "#FFF7FA", P = "#FF99C2", D = "#E8B7CC" },
	},
	-- Vara de pesca 16x16 detalhada com molinete metálico, linha e boia vermelho/branca
	rod = {
		rows = {
			"................",
			".........KKKK...",
			"........KGGWWK..",
			".......KWWK.KLK.",
			"......KWMMK..KLK",
			".....KWMMK...KLK",
			"....KWGMMK...KLK",
			"...KWMMK.....KLK",
			"..KBBMK.KK..KRRK",
			".KBBBK.KSSK.KPRK",
			".KBDKKKCSDK.KWWK",
			".KDDK.KSSK..KWWK",
			"..KK...KK....KK.",
			"............K.SK",
			"............KSSK",
			".............KK.",
		},
		palette = {
			W = "#F2B872",
			M = "#B56A36",
			B = "#6E3B1D",
			D = "#4A2510",
			G = "#FFD54F",
			S = "#CBD9E2",
			C = "#4FC3F7",
			L = "#FFFFFF",
			R = "#E53935",
			P = "#FF8A80",
		},
	},
	-- Mochila exploradora 16x16 com bolsos laterais, aba, zíper e fivela dourada
	bag = {
		rows = {
			".....KKKKKK.....",
			"....KTTKKTTK....",
			"...KTTKKKKTTK...",
			"..KTTTTTTTTTTK..",
			".KTLLTTTTTTLLTK.",
			".KTLLTTTTTTLLTK.",
			"KDTKKKKKKKKKKTDK",
			"KDTKTTKGGKTTKTDK",
			"KDTKTTKGGKTTKTDK",
			"KDTKTTKKKKTTKTDK",
			"KDDKLLLLLLLLKDDK",
			"KDDKTDDDDDDTKDDK",
			"KDDKTTTTTTTTKDDK",
			".KDKDDDDDDDDKDK.",
			"..KKKKKKKKKKKK..",
			"................",
		},
		palette = {
			T = "#298C99",
			L = "#85EDE4",
			D = "#165561",
			G = "#FFD54F",
		},
	},
	-- Seta de Upgrade 16x16 esmeralda com chanfro brilhante e faísca dourada
	up = {
		rows = {
			".......KK.......",
			"......KLLK...K..",
			".....KLLGGK.KYK.",
			"....KLLGGGGK.K..",
			"...KLLGGGGGDK...",
			"..KLLGGGGGGDDK..",
			".KLLGGGGGGGGDDK.",
			".KGGGGGGGGGGDDK.",
			".KKKKKLGGDKKKKK.",
			".....KLGGDK.....",
			".....KLGGDK.....",
			".....KLGGDK.....",
			".....KLGDDK.....",
			".....KDDDDK.....",
			".....KKKKKK.....",
			"................",
		},
		palette = {
			L = "#C8FFCF",
			G = "#27B353",
			D = "#156E33",
			Y = "#FFD54F",
		},
	},
	-- Livro aberto de Índice 16x16 com páginas ilustradas, capa roxa e marcador dourado
	book = {
		rows = {
			"................",
			"..KKKKK..KKKKK..",
			".KWWWWKKKKWWWWK.",
			"KPWWWWKPPKWWWWPK",
			"KPWTTWKPPKWCWWPK",
			"KPWWWWKPPKWWCWPK",
			"KPWTTWKPPKWCCWPK",
			"KPWWWWKPPKWWWWPK",
			"KPWTTWKPPKWCCWPK",
			"KPWDDWKPPKWDDWPK",
			"KPDDDDKPPKDDDDPK",
			"KPPPPPKGGKPPPPPK",
			".KKKKKKGGKKKKKK.",
			"......KYYK......",
			"......KKKK......",
			"................",
		},
		palette = {
			W = "#FFF9EB",
			D = "#DEC8A0",
			P = "#6A3FB8",
			T = "#9478C4",
			C = "#38B6E8",
			G = "#FFD54F",
			Y = "#E09619",
		},
	},
	-- Rebirth 16x16 com duas setas circulares azul-safira e estrela dourada no centro
	rebirth = {
		rows = {
			"....KKKKKK......",
			"..KKLLCCCCKK..K.",
			".KLLCCKKKKCCKKCK",
			".KLCKK....KCCCCK",
			".KCK..KK...KCCCK",
			".KK..KYYK..KKKKK",
			"....KYWWYK......",
			"....KYYYYK......",
			".....KYYK...KK..",
			"KKKKK.KK...KDDK.",
			"KDDDK.....KKDDK.",
			"KDDDDK...KKDDDK.",
			".KDKDDKKKDDDLLK.",
			"..K.KKDDDDLLKK..",
			"......KKKKKK....",
			"................",
		},
		palette = {
			C = "#1E88E5",
			D = "#1565C0",
			L = "#B3E5FC",
			Y = "#FFD54F",
			W = "#FFFFFF",
		},
	},
	-- Loja 16x16 com toldo listrado vermelho/branco, vitrine de vidro e porta com maçaneta dourada
	store = {
		rows = {
			"..KKKKKKKKKKKK..",
			".KRRWWRRWWRRWWK.",
			"KRRWWRRWWRRWWRRK",
			"KRRWWRRWWRRWWRRK",
			"KDDSSDDSSDDSSDDK",
			".KKKKKKKKKKKKKK.",
			".KPPPPPPPPPPPPK.",
			".KPKKKKKPKKKKPK.",
			".KPKCLCKPKBBKPK.",
			".KPKCCCKPKBGKPK.",
			".KPKKKKKPKBBKPK.",
			".KPPPPPPPKBBKPK.",
			".KMMMMMMMKMMKMK.",
			"KKKKKKKKKKKKKKKK",
			".KBBBBBBBBBBBBK.",
			"..KKKKKKKKKKKK..",
		},
		palette = {
			R = "#E53935",
			W = "#FFF8EC",
			D = "#A82424",
			S = "#DFD2BE",
			P = "#FBE5C0",
			M = "#C9A574",
			C = "#3AAFD9",
			L = "#C7F4FF",
			B = "#8A5028",
			G = "#FFD54F",
		},
	},
	-- Engrenagem 16x16 de aço escovado com 8 dentes simétricos e anel central metálico
	gear = {
		rows = {
			"......KKKK......",
			"..KK..KLLK..KK..",
			".KLLKKLSSSKKSSK.",
			".KLLSLSSSSSSDDK.",
			"..KKLSSSSSSDKK..",
			".KKLSSKKKKSSDKK.",
			"KLSSSKKAAKKSSDDK",
			"KLSSSKA..AKSSDDK",
			"KSSSSKA..AKSDDDK",
			"KSSSSKKAAKKSDDDK",
			".KKSSSKKKKSDDKK.",
			"..KKSSSSSSDDKK..",
			".KSSSDDDDDDDDDK.",
			".KSSKKDDDDKKDDK.",
			"..KK..KDDK..KK..",
			"......KKKK......",
		},
		palette = {
			L = "#FFFFFF",
			S = "#CFE0EA",
			D = "#678091",
			A = "#364A57",
		},
	},
	-- Trevo de 4 folhas 16x16 esmeralda com núcleo dourado brilhante (Sorte)
	clover = {
		rows = {
			"..KKKK....KKKK..",
			".KLLGGK..KGGLLK.",
			"KLGGGGK..KGGGGLK",
			"KLGGGGKKKGGGGGDK",
			"KGGGGGGKKGGGGDDK",
			".KGGGGKYYKGGDDK.",
			"..KKKKYWWYKKKK..",
			"..KKKKYYYYKKKK..",
			".KGGGGKYYKGGDDK.",
			"KLGGGGGKKGGGGDDK",
			"KLGGGGKDKGGGGDDK",
			".KGGDDKDKGGDDDK.",
			"..KKKKKDKKKKKK..",
			"......KDK.......",
			".....KGDK.......",
			".....KKKK.......",
		},
		palette = {
			L = "#85F59A",
			G = "#209E46",
			D = "#14662D",
			Y = "#FFD54F",
			W = "#FFFFFF",
		},
	},
	-- Casinha do Cercado 16x16 com telhado vermelho, chaminé, janela dourada e porta de madeira
	home = {
		rows = {
			".......KK..KKK..",
			"......KRRK.KCK..",
			".....KLLRRKKCK..",
			"....KLLRRRRKCK..",
			"...KLLRRRRRRDK..",
			"..KLLRRRRRRRRDK.",
			".KLLRRRRRRRRRRDK",
			"KDDDDDDDDDDDDDDK",
			".KWWWWWWWWWWWWK.",
			".KWKKKKWWKKKKWK.",
			".KWKYYKWWKBBKWK.",
			".KWKYYKWWKBGKWK.",
			".KWKKKKWWKBBKWK.",
			".KMMMMMWWKBBKMK.",
			"KCCCCCCCCCCCCCCK",
			".KKKKKKKKKKKKKK.",
		},
		palette = {
			L = "#FF7A70",
			R = "#D93636",
			D = "#8F1D1D",
			C = "#9FB2BF",
			W = "#FFF4DC",
			M = "#D6B78A",
			Y = "#FFD54F",
			B = "#8A4F26",
			G = "#FFD54F",
		},
	},
	-- Chapéu real de Admin 16x16 roxo com estrela brilhante e faixa dourada
	admin = {
		rows = {
			"................",
			".......KK.......",
			"......KLLK......",
			".....KLLPPK.....",
			".....KLPPPK.....",
			"....KLPPPPDK....",
			"....KLPYYPDK....",
			"...KLPGWWGPDK...",
			"...KLPPYYPPDK...",
			"...KGGGGGGGGK...",
			"..KKYYYYYYYYKK..",
			".KLLPPPPPPPPDDK.",
			"KLLLPPPPPPPPDDDK",
			"KDDDDDDDDDDDDDDK",
			".KKKKKKKKKKKKKK.",
			"................",
		},
		palette = {
			L = "#C9A5FF",
			P = "#7C45D6",
			D = "#48228A",
			G = "#FFF29C",
			Y = "#FFB300",
			W = "#FFFFFF",
		},
	},
	-- Ícone exclusivo do Mapa do Mar (Hotbar [2] + Cabeçalho do Mapa!)
	map = {
		rows = {
			".KKKKKKKK.",
			"KPPGGBBPSK",
			"KPGGBBBPSK",
			"KPGBBRBPSK",
			"KPGBBBBPSK",
			"KPGGBBGPSK",
			"KPGGGBGPSK",
			"KPSSSSSSSK",
			"KWWWWWWWWK",
			".KKKKKKKK.",
		},
		palette = {
			P = "#F5E0B7",
			S = "#D4B483",
			G = "#4ADE80",
			B = "#38BDF8",
			R = "#EF4444",
			W = "#8D5B3E",
		},
	},
}

-- Cria o ícone quadrado 10x10 pulando pixels vazios (mais leve e zero frestas)
function PixelIcons.Create(id: string): Frame?
	local icon = ICONS[id]
	if not icon then
		return nil
	end
	local frame = Instance.new("Frame")
	frame.Name = "PixelIcon_" .. id
	frame.BackgroundTransparency = 1
	frame.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = frame

	-- Grade quadrada de qualquer tamanho (10x10, 14x14, 16x16...) com fusão horizontal (RLE)
	-- para reduzir ~65% das instâncias de UI e eliminar frestas entre pixels vizinhos.
	local n = math.max(#icon.rows, #icon.rows[1])
	for r, row in icon.rows do
		local c = 1
		local len = #row
		while c <= len do
			local char = string.sub(row, c, c)
			if char ~= "." and char ~= "" then
				local runEnd = c
				while runEnd < len and string.sub(row, runEnd + 1, runEnd + 1) == char do
					runEnd += 1
				end
				local runLen = runEnd - c + 1
				local pixel = Instance.new("Frame")
				pixel.BorderSizePixel = 0
				pixel.Position = UDim2.fromScale((c - 1) / n, (r - 1) / n)
				pixel.Size = UDim2.fromScale((runLen + 0.04) / n, 1.04 / n)
				pixel.BackgroundColor3 =
					Color3.fromHex(if char == "K" then OUTLINE else icon.palette[char] or "#FF00FF")
				pixel.Parent = frame
				c = runEnd + 1
			else
				c += 1
			end
		end
	end
	return frame
end

-- Ícone de vara (12x12) montado a partir das cores da vara (reserva para onde não há ViewportFrame)
function PixelIcons.Rod(color: Color3, accent: Color3, neon: boolean): Frame
	local SIZE = 12
	local cells: { [number]: Color3 } = {}
	local function put(x: number, y: number, c: Color3)
		if x >= 1 and x <= SIZE and y >= 1 and y <= SIZE then
			cells[(y - 1) * SIZE + x] = c
		end
	end
	local outline = Color3.fromHex(OUTLINE)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.35)
	for i = 0, 8 do
		put(3 + i, 10 - i, if i % 3 == 0 then color:Lerp(Color3.new(1, 1, 1), 0.25) else color)
		put(3 + i, 11 - i, dark)
	end
	for i = 0, 2 do
		put(1 + i, 12 - i, if i % 2 == 0 then accent else accent:Lerp(Color3.new(0, 0, 0), 0.3))
		put(1 + i, 11 - i, accent)
	end
	put(5, 10, Color3.fromHex("#B0BEC5"))
	put(6, 10, Color3.fromHex("#B0BEC5"))
	put(5, 11, Color3.fromHex("#78909C"))
	put(6, 11, outline)
	for y = 3, 8 do
		put(12, y, Color3.fromHex("#ECEFF1"))
	end
	local gem = if neon then accent:Lerp(Color3.new(1, 1, 1), 0.2) else accent
	put(11, 1, gem)
	put(12, 1, gem)
	put(12, 2, gem)
	put(12, 9, Color3.fromHex("#E53935"))

	local frame = Instance.new("Frame")
	frame.Name = "RodIcon"
	frame.BackgroundTransparency = 1
	frame.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = frame
	local step = 1 / SIZE
	for y = 1, SIZE do
		for x = 1, SIZE do
			local c = cells[(y - 1) * SIZE + x]
			if c then
				local pixel = Instance.new("Frame")
				pixel.BorderSizePixel = 0
				pixel.Position = UDim2.fromScale((x - 1) * step, (y - 1) * step)
				pixel.Size = UDim2.fromScale(step + 0.004, step + 0.004)
				pixel.BackgroundColor3 = c
				pixel.Parent = frame
			end
		end
	end
	if neon then
		local glow = Instance.new("UIStroke")
		glow.Color = accent
		glow.Thickness = 2
		glow.Transparency = 0.35
		glow.Parent = frame
	end
	return frame
end

return PixelIcons
