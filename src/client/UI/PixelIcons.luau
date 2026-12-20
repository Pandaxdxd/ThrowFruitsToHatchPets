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
	coin = {
		rows = {
			"..KKKKKK..",
			".KYYYYYYK.",
			"KYLLYYYDYK",
			"KYLYYDYDYK",
			"KYLDDDDDYK",
			"KYYDYYLDYK",
			"KYYDDDDDYK",
			"KYDYYYYDYK",
			".KDDDDDDK.",
			"..KKKKKK..",
		},
		palette = { Y = "#FFD54F", L = "#FFF59D", D = "#C68400" },
	},
	-- =====================================================================
	-- Ícones de estado (substituem os emojis da interface)
	-- =====================================================================
	lock = {
		rows = {
			"...KKKK...",
			"..KGGGGK..",
			".KG.KK.GK.",
			".KG.KK.GK.",
			"KKKKKKKKKK",
			"KYYYYYYYYK",
			"KYLYKKYYDK",
			"KYYYKKYYDK",
			"KYDDDDDDDK",
			"KKKKKKKKKK",
		},
		palette = { G = "#B0BEC5", Y = "#FFC93C", L = "#FFF59D", D = "#C68400" },
	},
	target = {
		rows = {
			".KKKKKKKK.",
			"KRRRRRRRRK",
			"KRWWWWWWRK",
			"KRWRRRRWRK",
			"KRWRYYRWRK",
			"KRWRYYRWRK",
			"KRWRRRRWRK",
			"KRWWWWWWRK",
			"KRRRRRRRRK",
			".KKKKKKKK.",
		},
		palette = { R = "#E8334A", W = "#FFFFFF", Y = "#FFC93C" },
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
	-- Força: braço flexionado (punho em cima, bíceps redondo, manga azul saindo pela borda), 14x14
	strength = {
		rows = {
			".KKKKK........",
			"KSSSSSK.......",
			"KSDSDSK..KKK..",
			"KLDSDSK.KSLLK.",
			".KSSSKKKSLLLSK",
			"..KSSK.KSLLSSK",
			"..KSSK.KSSSSSK",
			"..KSSSKKSSSSSK",
			"..KSSSSSSSSSK.",
			".KSSSSSSSSSSKB",
			"KSSSSSSSSSSSKB",
			"KDSSSSSSSSSDKB",
			".KDDDDDDDDDKBB",
			"..KKKKKKKKKK..",
		},
		palette = { S = "#FFB74D", L = "#FFE0B2", D = "#E65100", B = "#2185E8" },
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
			"..KWYYYK..",
			".KWWYYYYK.",
			".KWYSSYYK.",
			"KWYYSSYYYK",
			"KWYYYYYYYK",
			"KYYSSYYYYK",
			".KYYYYYYK.",
			"..KSSSSK..",
			"...KKKK...",
		},
		palette = { Y = "#FFD54F", W = "#FFFDE7", S = "#FF8F00" },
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
			".KYYYYYYK.",
			"KYLLLLLLYK",
			"KYYYYYYYYK",
			"KYKYYYYKYK",
			"KYKLLLLKYK",
			"KYKYYYYKYK",
			".KDDDDDDK.",
			"..KKKKKK..",
		},
		palette = { Y = "#F59E0B", L = "#FDE68A", D = "#92400E" },
	},
	up = {
		rows = {
			"....KK....",
			"...KWWK...",
			"..KWYYWK..",
			".KWYYYYWK.",
			"KWYYYYYYWK",
			"KKKWYYWKKK",
			"...KYYK...",
			"...KYYK...",
			"...KDDK...",
			"...KKKK...",
		},
		palette = { W = "#FFFFFF", Y = "#FFE066", D = "#D97706" },
	},
	book = {
		rows = {
			".KKKKKKKK.",
			"KBWWWWWWWK",
			"KBWYYYYWWK",
			"KBWYCCYWWK",
			"KBWYYYYWWK",
			"KBWWWWWWWK",
			"KBWCCCCWWK",
			"KBWWWWWWWK",
			"KBBBBBBBBK",
			".KKKKKKKK.",
		},
		palette = { W = "#FFF8EE", Y = "#FFD54F", B = "#78350F", C = "#38BDF8" },
	},
	rebirth = {
		rows = {
			"....KK....",
			"...KWWK...",
			"..KWYYWK..",
			"KKKWYYWKKK",
			"KWYYYYYYWK",
			".KYYYYYYK.",
			"..KYPPYK..",
			".KYYKKYYK.",
			".KK....KK.",
			"..........",
		},
		palette = { Y = "#FFE066", W = "#FFFFFF", P = "#F472B6" },
	},
	store = {
		rows = {
			".KKKKKKKK.",
			"KRWRWRWRWK",
			"KRWRWRWRWK",
			".KKKKKKKK.",
			".KWWYYWWK.",
			".KWWYYWWK.",
			".KWWWWWWK.",
			".KBBBBBBK.",
			".KKKKKKKK.",
			"..........",
		},
		palette = { R = "#EF4444", W = "#FFFFFF", Y = "#FDE047", B = "#94A3B8" },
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
			"..KK..KK..",
			".KSSKKSSK.",
			".KSSSSSSK.",
			"..KKSSKK..",
			"...KSSK...",
			"...KRRK...",
			"...KRRK...",
			"...KRRK...",
			"...KDDK...",
			"....KK....",
		},
		palette = { S = "#E2E8F0", R = "#EF4444", D = "#991B1B" },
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
