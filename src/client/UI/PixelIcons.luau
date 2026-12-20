--!strict
-- Ícones em pixel art (10x10 e 12x12) no estilo Dark Pixel-Voxel:
-- inclui todas as frutas, varas e ícones de interface (moeda, força, ovo, mochila, upgrades,
-- índice, rebirth, loja, configurações, admin, trevo, casa e o ícone do Mapa do Mar!).
-- Pula pixels transparentes para economizar instâncias e usa sobreposição mínima contra frestas.

local PixelIcons = {}

type Icon = { rows: { string }, palette: { [string]: string } }

local OUTLINE = "#0A0C14"

local ICONS: { [string]: Icon } = {
	-- =====================================================================
	-- Frutas (iscas) — mantidos todos os ids originais
	-- =====================================================================
	apple = {
		rows = {
			"....K.KK..",
			"....KBGGK.",
			"..KKKBKK..",
			".KRRLRRRK.",
			"KRLLRRRRRK",
			"KRLRRRRRDK",
			"KRRRRRRRDK",
			".KRRRRRDK.",
			"..KDDDDK..",
			"...KKKK...",
		},
		palette = { R = "#EF4444", L = "#FCA5A5", D = "#991B1B", G = "#4ADE80", B = "#78350F" },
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
	golden_apple = {
		rows = {
			"....GG....",
			"....B.....",
			".KKKBKKK..",
			"KYYYYYYYK.",
			"KYWYYYYYK.",
			"KYWYYYSYK.",
			"KYYYYYYOK.",
			".KYYYYOK..",
			"..KKKKK...",
			"..........",
		},
		palette = { Y = "#FFC107", O = "#FF8F00", W = "#FFF8E1", S = "#FFFFFF", G = "#43A047", B = "#6D4C41" },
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
	cosmic_fruit = {
		rows = {
			"...KKKK...",
			"..KPPPPK..",
			".KPWPPSPK.",
			"KPPPPPPPPK",
			"KPSPPPPSPK",
			"KPPPPWPPPK",
			".KPPPPPPK.",
			"..KPPSPK..",
			"...KKKK...",
			"..........",
		},
		palette = { P = "#4527A0", W = "#B388FF", S = "#FFD54F" },
	},

	-- =====================================================================
	-- Ícones de UI & Hotbar (10x10 pixel art nítido)
	-- =====================================================================
	-- Moeda (design do dono): octógono amarelo com detalhe no meio e sombra à direita
	coin = {
		rows = {
			"...KKKK...",
			"..KLLLLK..",
			".KLLLLLDK.",
			"KLLDDLLLDK",
			"KLLDLLLDDK",
			"KLLLLLLDDK",
			".KLLLLDDK.",
			"..KDDDDK..",
			"...KKKK...",
			"..........",
		},
		palette = { L = "#FFD966", D = "#E39A2D" },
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
	-- Força (design do dono): braço flexionado cor de pele, bíceps mais escuro
	strength = {
		rows = {
			"..KKK.....",
			".KLLLK....",
			".KLLLK....",
			".KLLKKKK..",
			".KLLKDDDK.",
			".KLLLKDDDK",
			".KLLLLDDDK",
			".KLLLLLDDK",
			"..KDDDDDK.",
			"...KKKKK..",
		},
		palette = { L = "#FFC18A", D = "#E0844F" },
	},
	bolt = {
		rows = {
			"....KKKK..",
			"...KLLLL..",
			"..KLCCCK..",
			".KLCCCK...",
			"KLCCCCKK..",
			"KKDCCCLCK.",
			"...KDCCK..",
			"..KDCCK...",
			".KDDK.....",
			".KKK......",
		},
		palette = { C = "#38BDF8", L = "#E0F2FE", D = "#0284C7" },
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
	rod = {
		rows = {
			"......KK..",
			".....KWWK.",
			"....KWK.L.",
			"...KWK..L.",
			"..KWK...L.",
			".KBK...KRK",
			"KBBK...KRK",
			"KBK.....K.",
			".K........",
			"..........",
		},
		palette = { B = "#8D5B3E", W = "#F5E0B7", L = "#E0F2FE", R = "#FF5252" },
	},
	bag = {
		rows = {
			"...KKKK...",
			"..K.KK.K..",
			".KTTTTTTK.",
			"KTLLLLLLTK",
			"KTTTTTTTTK",
			"KTKTTTTKTK",
			"KTKLLLLKTK",
			"KTKTTTTKTK",
			".KDDDDDDK.",
			"..KKKKKK..",
		},
		palette = { T = "#5ED2C7", L = "#B8F5EE", D = "#2F8A88" },
	},
	up = {
		rows = {
			"....KK....",
			"...KLLK...",
			"..KLGGLK..",
			".KLGGGGLK.",
			"KLGGGGGGLK",
			"KKKLGGLKKK",
			"...KGGK...",
			"...KGGK...",
			"...KDDK...",
			"...KKKK...",
		},
		palette = { L = "#C2F9C6", G = "#5CE07B", D = "#298C47" },
	},
	book = {
		rows = {
			".KKKKKKKK.",
			"KPLLLKLLPK",
			"KPLLLKLLPK",
			"KPLWKWWLPK",
			"KPLLLKLLPK",
			"KPLLLKLLPK",
			"KPLWKWWLPK",
			"KPLLLKLLPK",
			"KPPPPPPPPK",
			".KKKKKKKK.",
		},
		palette = { L = "#DCC4FF", W = "#F7F0FF", P = "#8B63CC" },
	},
	rebirth = {
		rows = {
			"..KKKKKK..",
			".KCLLCCKK.",
			"KCLKKKKLCK",
			"KCK....KCK",
			"KCK....KK.",
			".KK....KCK",
			"KCK....KCK",
			"KCLKKKKLCK",
			".KKCCLLCK.",
			"..KKKKKK..",
		},
		palette = { C = "#4CC9F0", L = "#CCF2FF" },
	},
	store = {
		rows = {
			".KKKKKKKK.",
			"KCCCCCCCCK",
			"KCWCWCWCCK",
			".KKKKKKKK.",
			".KPPDDPPK.",
			".KPPDDPPK.",
			".KPPPPPPK.",
			".KBBBBBBK.",
			".KKKKKKKK.",
			"..........",
		},
		palette = { C = "#F28E82", W = "#FFF2E2", P = "#FDE0C6", D = "#C96A5B", B = "#A3624C" },
	},
	gear = {
		rows = {
			"...KKKK...",
			".KKKGGKKK.",
			".KGWGGWGK.",
			"KKGGDDGGKK",
			"KGGDKKDGGK",
			"KGGDKKDGGK",
			"KKGGDDGGKK",
			".KGDGGDGK.",
			".KKKGGKKK.",
			"...KKKK...",
		},
		palette = { G = "#CBD5E1", W = "#FFFFFF", D = "#475569" },
	},
	clover = {
		rows = {
			"..KK..KK..",
			".KLGKKGLK.",
			".KGGKKGGK.",
			"..KKGGKK..",
			".KGGDDGGK.",
			".KGGDDGGK.",
			"..KKGGKK..",
			"....KDK...",
			"...KDK....",
			"...KK.....",
		},
		palette = { G = "#4ADE80", L = "#BBF7D0", D = "#15803D" },
	},
	home = {
		rows = {
			"....KK....",
			"...KRRK...",
			"..KRRRRK..",
			".KRRRRRRK.",
			"KRRRRRRRRK",
			".KWWYYWWK.",
			".KWWBBWWK.",
			".KWWBBWWK.",
			".KKKKKKKK.",
			"..........",
		},
		palette = { R = "#EF4444", W = "#FFF8EE", Y = "#FFD54F", B = "#78350F" },
	},
	admin = {
		rows = {
			"..........",
			"...KKKK...",
			"..KLLLLK..",
			".KLPPPPPK.",
			".KPPPPPPK.",
			"KKDDDDDDKK",
			"KLLLLLLLLK",
			".KDDDDDDK.",
			"..KKKKKK..",
			"..........",
		},
		palette = { L = "#EAD9FF", P = "#B58CEB", D = "#7450A8" },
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

	-- grade quadrada de qualquer tamanho (10x10, 12x12, 14x14...)
	local n = math.max(#icon.rows, #icon.rows[1])
	for r, row in icon.rows do
		for c = 1, #row do
			local char = string.sub(row, c, c)
			if char ~= "." and char ~= "" then
				local pixel = Instance.new("Frame")
				pixel.BorderSizePixel = 0
				pixel.Position = UDim2.fromScale((c - 1) / n, (r - 1) / n)
				pixel.Size = UDim2.fromScale(1.04 / n, 1.04 / n)
				pixel.BackgroundColor3 =
					Color3.fromHex(if char == "K" then OUTLINE else icon.palette[char] or "#FF00FF")
				pixel.Parent = frame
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
