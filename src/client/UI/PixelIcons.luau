--!strict
-- Ícones em pixel art (10x10) das iscas, no mesmo estilo de blocos dos animais.
-- Cada letra do desenho é uma cor da paleta; "." é transparente.

local PixelIcons = {}

type Icon = { rows: { string }, palette: { [string]: string } }

local OUTLINE = "#2B2233"

local ICONS: { [string]: Icon } = {
	apple = {
		rows = {
			"....GG....",
			"....B.....",
			".KKKBKKK..",
			"KRRRRRRRK.",
			"KRWRRRRRK.",
			"KRWRRRRRK.",
			"KRRRRRRDK.",
			".KRRRRDK..",
			"..KKKKK...",
			"..........",
		},
		palette = { R = "#E53935", D = "#B71C1C", W = "#FFCDD2", G = "#43A047", B = "#6D4C41" },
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
}

-- Cria o ícone (Frame quadrado com 100 "pixels"); retorna nil se não houver desenho para o id.
function PixelIcons.Create(id: string): Frame?
	local icon = ICONS[id]
	if not icon then
		return nil
	end
	local frame = Instance.new("Frame")
	frame.Name = "PixelIcon"
	frame.BackgroundTransparency = 1
	frame.SizeConstraint = Enum.SizeConstraint.RelativeYY
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(0.1, 0.1)
	grid.CellPadding = UDim2.new()
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = frame
	local order = 0
	for _, row in icon.rows do
		for i = 1, 10 do
			order += 1
			local char = string.sub(row, i, i)
			local pixel = Instance.new("Frame")
			pixel.LayoutOrder = order
			pixel.BorderSizePixel = 0
			if char == "." or char == "" then
				pixel.BackgroundTransparency = 1
			else
				pixel.BackgroundColor3 =
					Color3.fromHex(if char == "K" then OUTLINE else icon.palette[char] or "#FF00FF")
			end
			pixel.Parent = frame
		end
	end
	return frame
end

-- Ícone de vara (12x12) montado a partir das cores da vara: cabo e molinete embaixo à esquerda, vara em
-- diagonal até o canto de cima, linha caindo e uma joia na ponta (brilha nas varas neon).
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
	-- vara: diagonal de (3,10) até (11,2), com sombra embaixo
	for i = 0, 8 do
		put(3 + i, 10 - i, if i % 3 == 0 then color:Lerp(Color3.new(1, 1, 1), 0.25) else color)
		put(3 + i, 11 - i, dark)
	end
	-- cabo com faixas e molinete
	for i = 0, 2 do
		put(1 + i, 12 - i, if i % 2 == 0 then accent else accent:Lerp(Color3.new(0, 0, 0), 0.3))
		put(1 + i, 11 - i, accent)
	end
	put(5, 10, Color3.fromHex("#B0BEC5"))
	put(6, 10, Color3.fromHex("#B0BEC5"))
	put(5, 11, Color3.fromHex("#78909C"))
	put(6, 11, outline)
	-- linha caindo da ponta e joia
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
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(1 / SIZE, 1 / SIZE)
	grid.CellPadding = UDim2.new()
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = frame
	for index = 1, SIZE * SIZE do
		local pixel = Instance.new("Frame")
		pixel.LayoutOrder = index
		pixel.BorderSizePixel = 0
		local c = cells[index]
		if c then
			pixel.BackgroundColor3 = c
		else
			pixel.BackgroundTransparency = 1
		end
		pixel.Parent = frame
	end
	if neon then
		local glow = Instance.new("UIStroke")
		glow.Color = accent
		glow.Thickness = 2
		glow.Transparency = 0.4
		glow.Parent = frame
	end
	return frame
end

return PixelIcons
