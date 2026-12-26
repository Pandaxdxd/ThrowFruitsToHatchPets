--!strict
-- Personagens originais. Cada ilha está virando um conjunto de animais em pixel art 3D (voxel);
-- nenhum nome ou personagem de anime existente.

export type CharacterDef = {
	Id: string,
	Name: string,
	Rarity: string,
	Income: number,
	Zone: string,
	Primary: Color3,
	Hair: Color3,
	Accessory: { string },
	Body: string, -- "chibi" | "beast"
	Order: number,
	Height: number?, -- altura em studs do modelo 3D (sem isso, a altura padrão)
}

local function c(
	id: string,
	name: string,
	rarity: string,
	income: number,
	zone: string,
	primary: string,
	hair: string,
	accessory: { string },
	body: string?
): CharacterDef
	return {
		Id = id,
		Name = name,
		Rarity = rarity,
		Income = income,
		Zone = zone,
		Primary = Color3.fromHex(primary),
		Hair = Color3.fromHex(hair),
		Accessory = accessory,
		Body = body or "chibi",
		Order = 0,
	}
end

local List: { CharacterDef } = {
	-- Bosque das Cerejeiras: animais voxel (modelos 3D em ReplicatedStorage.CharacterModels)
	c("sakura_mochi", "Mochi, o Coelho", "Common", 1, "sakura", "#FFFFFF", "#FFB7C9", { "ears" }, "beast"),
	c("sakura_kero", "Kero, o Sapo", "Uncommon", 2, "sakura", "#7CC864", "#FFC1D9", { "none" }, "beast"),
	c("sakura_pon", "Pon, o Tanuki", "Rare", 5, "sakura", "#9C6B43", "#4A3426", { "none" }, "beast"),
	c("sakura_tsuru", "Tsuru, o Grou", "Epic", 12, "sakura", "#FFFFFF", "#E53935", { "wings" }, "beast"),
	c(
		"sakura_hachi",
		"Hachi, o Guardião",
		"Legendary",
		40,
		"sakura",
		"#E8954A",
		"#D32F2F",
		{ "ears" },
		"beast"
	),
	c(
		"sakura_hoshi",
		"Hoshi, Raposa-Espírito",
		"Mythic",
		150,
		"sakura",
		"#FFFFFF",
		"#FF7AC8",
		{ "ears", "tails" },
		"beast"
	),

	-- Floresta de Bambu
	c("bamboo_bambu", "Bambu, o Panda", "Common", 10, "bamboo", "#FAFAFA", "#26262E", { "ears" }, "beast"),
	c(
		"bamboo_lili",
		"Lili, a Panda-Vermelha",
		"Uncommon",
		20,
		"bamboo",
		"#C8502A",
		"#FFF1E0",
		{ "ears" },
		"beast"
	),
	c("bamboo_tico", "Tico, o Macaco", "Rare", 50, "bamboo", "#A1887F", "#FFC4B0", { "none" }, "beast"),
	c("bamboo_ryo", "Ryo, o Tigre", "Epic", 120, "bamboo", "#F59E2E", "#2A2025", { "ears" }, "beast"),
	c(
		"bamboo_jade",
		"Jade, o Dragão",
		"Legendary",
		400,
		"bamboo",
		"#1FB57A",
		"#FFCA28",
		{ "horns" },
		"beast"
	),
	c(
		"bamboo_shika",
		"Shika, Cervo-Espírito",
		"Mythic",
		1500,
		"bamboo",
		"#D8F3DC",
		"#7CFFB2",
		{ "horns" },
		"beast"
	),

	-- Ilha do Vulcão: animais voxel
	c(
		"volcano_brasa",
		"Brasa, a Salamandra",
		"Common",
		100,
		"volcano",
		"#FF7043",
		"#FFAB00",
		{ "none" },
		"beast"
	),
	c(
		"volcano_fagulha",
		"Fagulha, o Morcego",
		"Uncommon",
		200,
		"volcano",
		"#4E342E",
		"#FF6D00",
		{ "none" },
		"beast"
	),
	c(
		"volcano_carvao",
		"Carvão, o Texugo",
		"Rare",
		500,
		"volcano",
		"#424242",
		"#EEEEEE",
		{ "none" },
		"beast"
	),
	c(
		"volcano_rubi",
		"Rubi, o Rinoceronte",
		"Epic",
		1200,
		"volcano",
		"#8D6E63",
		"#FF3D00",
		{ "horns" },
		"beast"
	),
	c(
		"volcano_ignis",
		"Ignis, o Dragão de Lava",
		"Legendary",
		4000,
		"volcano",
		"#B71C1C",
		"#FFAB00",
		{ "horns", "wings" },
		"beast"
	),
	c(
		"volcano_fenix",
		"Fênix Carmesim",
		"Mythic",
		15000,
		"volcano",
		"#D50000",
		"#FFAB00",
		{ "wings" },
		"beast"
	),

	-- Cidade Neon: animais voxel
	c("neon_pixel", "Pixel, o Gatinho", "Common", 1000, "neon", "#263238", "#00E5FF", { "ears" }, "beast"),
	c("neon_byte", "Byte, o Ratinho", "Uncommon", 2000, "neon", "#B0BEC5", "#FF4FD8", { "ears" }, "beast"),
	c("neon_glitch", "Glitch, a Coruja", "Rare", 5000, "neon", "#4527A0", "#00E5FF", { "wings" }, "beast"),
	c("neon_holo", "Holo, o Peixe", "Epic", 12000, "neon", "#00BCD4", "#FF4FD8", { "none" }, "beast"),
	c("neon_mecha", "Mecha-Lobo", "Legendary", 40000, "neon", "#607D8B", "#FF1744", { "ears" }, "beast"),
	c(
		"neon_dragao",
		"Dragão Holográfico",
		"Mythic",
		150000,
		"neon",
		"#7C4DFF",
		"#18FFFF",
		{ "horns", "wings" },
		"beast"
	),

	-- (zonas 5 a 14 são acrescentadas logo abaixo da lista)
}

-- Zonas 5 a 14: seis animais cada (Comum → Mítico). Renda base 1/2/5/12/40/150 × 10^(zona-1).
local RARITY_ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
local BASE_INCOME = { 1, 2, 5, 12, 40, 150 }
local MORE_ZONES: { { any } } = {
	{
		"coral",
		5,
		{
			{ "bolota", "Bolota, o Baiacu", "#FFD54F", "#FF8A65" },
			{ "estrela", "Estrela, a Estrela-do-Mar", "#FF7043", "#FFCCBC" },
			{ "pinca", "Pinça, o Caranguejo", "#E53935", "#FFCDD2" },
			{ "tuga", "Tuga, a Tartaruga Marinha", "#66BB6A", "#A1887F" },
			{ "tintas", "Tintas, o Polvo", "#AB47BC", "#F8BBD0" },
			{ "leviata", "Leviatã de Coral", "#FF6F61", "#4DD0E1" },
		},
	},
	{
		"ice",
		6,
		{
			{ "pingo", "Pingo, o Pinguim", "#263238", "#FFFFFF" },
			{ "floco", "Floco, a Foca", "#ECEFF1", "#90A4AE" },
			{ "neve", "Neve, a Raposa-do-Ártico", "#FFFFFF", "#B3E5FC" },
			{ "gelida", "Gélida, a Coruja-das-Neves", "#FAFAFA", "#37474F" },
			{ "iceberg", "Iceberg, o Urso-Polar", "#F5F5F5", "#81D4FA" },
			{ "aurora", "Aurora, o Lobo Boreal", "#B2EBF2", "#69F0AE" },
		},
	},
	{
		"desert",
		7,
		{
			{ "areia", "Areia, o Feneco", "#FFCC80", "#FFF3E0" },
			{ "sol", "Sol, o Lagarto", "#FFB74D", "#E65100" },
			{ "duna", "Duna, o Camelo", "#D7A86E", "#8D6E63" },
			{ "ferrao", "Ferrão, o Escorpião", "#8D6E63", "#FFC107" },
			{ "falcao", "Falcão Dourado", "#FFD54F", "#5D4037" },
			{ "esfinge", "Esfinge Felina", "#FFE082", "#1E88E5" },
		},
	},
	{
		"swamp",
		8,
		{
			{ "lodo", "Lodo, o Sapo-Boi", "#689F38", "#C5E1A5" },
			{ "pisca", "Pisca, o Vaga-lume", "#33691E", "#EEFF41" },
			{ "cocao", "Cocão, o Jacaré", "#558B2F", "#DCEDC8" },
			{ "musgo", "Musgo, a Tartaruga", "#827717", "#AED581" },
			{ "garca", "Garça Fantasma", "#E0F2F1", "#80CBC4" },
			{ "espectro", "Espectro do Brejo", "#4DB6AC", "#B2FF59" },
		},
	},
	{
		"mushroom",
		9,
		{
			{ "cogu", "Cogu, o Caracol", "#BCAAA4", "#E53935" },
			{ "espinho", "Espinho, o Ouriço", "#8D6E63", "#FFE0B2" },
			{ "avela", "Avelã, o Esquilo", "#A1887F", "#FF7043" },
			{ "fungo", "Fungo, o Coelho", "#FFFFFF", "#E53935" },
			{ "javali", "Javali Musgoso", "#6D4C41", "#9CCC65" },
			{ "mariposa", "Mariposa Encantada", "#B39DDB", "#FFF59D" },
		},
	},
	{
		"candy",
		10,
		{
			{ "goma", "Goma, o Ursinho", "#FF5252", "#FFFFFF" },
			{ "nuvem", "Nuvem, o Coelho de Algodão", "#F8BBD0", "#B3E5FC" },
			{ "pirulito", "Pirulito, o Gato", "#FF80AB", "#FFEB3B" },
			{ "confeito", "Confeito, o Pônei", "#E1BEE7", "#FF4081" },
			{ "caramelo", "Dragão de Caramelo", "#D4883A", "#FFF8E1" },
			{ "chiclete", "Fênix de Chiclete", "#FF4081", "#80D8FF" },
		},
	},
	{
		"sky",
		11,
		{
			{ "piu", "Piu, o Passarinho", "#64B5F6", "#FFEB3B" },
			{ "la", "Lã, a Ovelha-Nuvem", "#FFFFFF", "#90CAF9" },
			{ "brisa", "Brisa, o Gato Alado", "#FFE0B2", "#FFFFFF" },
			{ "grifinho", "Grifinho", "#FFD54F", "#8D6E63" },
			{ "pegaso", "Pégaso Dourado", "#FFFFFF", "#FFC107" },
			{ "dragao_nuvem", "Dragão das Nuvens", "#E3F2FD", "#64B5F6" },
		},
	},
	{
		"abyss",
		12,
		{
			{ "lampiao", "Lampião, o Peixe-Lanterna", "#1A237E", "#FFEB3B" },
			{ "gelatina", "Gelatina, a Água-Viva", "#80DEEA", "#E040FB" },
			{ "ventosa", "Ventosa, a Lula", "#C62828", "#FFCDD2" },
			{ "martelo", "Martelo, o Tubarão", "#546E7A", "#CFD8DC" },
			{ "volt", "Volt, a Enguia Elétrica", "#283593", "#00E5FF" },
			{ "kraken", "Kraken Abissal", "#311B92", "#00E5FF" },
		},
	},
	{
		"crystal",
		13,
		{
			{ "quartzo", "Quartzo, o Morcego", "#9575CD", "#E1BEE7" },
			{ "geodo", "Geodo, o Tatu", "#8D6E63", "#CE93D8" },
			{ "ametista", "Ametista, a Toupeira", "#7E57C2", "#F3E5F5" },
			{ "prisma", "Prisma, o Lagarto", "#80DEEA", "#FF80AB" },
			{ "pavao", "Pavão de Cristal", "#4DD0E1", "#EA80FC" },
			{ "diamante", "Dragão Diamante", "#E0F7FA", "#B388FF" },
		},
	},
	{
		"cosmic",
		14,
		{
			{ "cometa", "Cometa, o Cãozinho Espacial", "#FFFFFF", "#7C4DFF" },
			{ "lua", "Lua, o Coelho Lunar", "#ECEFF1", "#FFD54F" },
			{ "orbita", "Órbita, o Polvo Astral", "#7C4DFF", "#00E5FF" },
			{ "nebulosa", "Nebulosa, a Raposa Estelar", "#311B92", "#FF4FD8" },
			{ "leao_solar", "Leão Solar", "#FFB300", "#FF6D00" },
			{ "galactica", "Baleia Galáctica", "#1A0B3D", "#FFD54F" },
		},
	},
}
for _, zoneEntry in MORE_ZONES do
	local zoneId, order, animals = zoneEntry[1], zoneEntry[2], zoneEntry[3]
	for i, animal in animals do
		table.insert(
			List,
			c(
				zoneId .. "_" .. animal[1],
				animal[2],
				RARITY_ORDER[i],
				BASE_INCOME[i] * 10 ^ (order - 1),
				zoneId,
				animal[3],
				animal[4],
				{ "none" },
				"beast"
			)
		)
	end
end

-- Secretos e Divinos: um de cada por ilha. Ficam fora de ByZone, então não mudam as chances normais nem o
-- progresso do Índice. Renda: Secreto 6× e Divino 36× o Mítico da ilha.
local SPECIALS: { CharacterDef } = {
	c(
		"divine_leviathan",
		"Leviatã",
		"Divine",
		150 * 10 ^ 11 * 36,
		"abyss",
		"#1F5FD6",
		"#FFB727",
		{ "horns", "wings" },
		"beast"
	),
	c(
		"divine_fox",
		"Raposa de Nove Caudas",
		"Divine",
		150 * 36,
		"sakura",
		"#A98CF2",
		"#FF8AC4",
		{ "ears", "tails" },
		"beast"
	),
}
SPECIALS[1].Height = 7.5
SPECIALS[2].Height = 7.5
local SpecialByZone: { [string]: { [string]: CharacterDef } } = {}
for _, def in SPECIALS do
	SpecialByZone[def.Zone] = SpecialByZone[def.Zone] or {}
	SpecialByZone[def.Zone][def.Rarity] = def
end

local ById: { [string]: CharacterDef } = {}
local ByZone: { [string]: { CharacterDef } } = {}
for index, def in SPECIALS do
	def.Order = 1000 + index
	ById[def.Id] = def
end
for index, def in List do
	def.Order = index
	ById[def.Id] = def
	ByZone[def.Zone] = ByZone[def.Zone] or {}
	table.insert(ByZone[def.Zone], def)
end

local Characters = {
	List = List,
	ById = ById,
	ByZone = ByZone,
}

function Characters.get(id: string): CharacterDef?
	return ById[id]
end

-- Secreto ("Secret") ou Divino ("Divine") de uma ilha; nil se ainda não existe.
function Characters.special(zoneId: string, rarityId: string): CharacterDef?
	local byRarity = SpecialByZone[zoneId]
	return byRarity and byRarity[rarityId]
end

-- Personagem de uma zona com determinada raridade.
function Characters.findInZone(zoneId: string, rarityId: string): CharacterDef?
	for _, def in ByZone[zoneId] or {} do
		if def.Rarity == rarityId then
			return def
		end
	end
	return nil
end

return Characters
