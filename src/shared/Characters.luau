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

	-- Ilha do Vulcão
	c("volcano_goro", "Goro Ferreiro", "Common", 100, "volcano", "#795548", "#212121", { "none" }),
	c("volcano_akane", "Akane Punho de Brasa", "Uncommon", 200, "volcano", "#E64A19", "#B71C1C", { "none" }),
	c(
		"volcano_daichi",
		"Daichi, Samurai de Obsidiana",
		"Rare",
		500,
		"volcano",
		"#263238",
		"#000000",
		{ "sword" }
	),
	c(
		"volcano_hikari",
		"Hikari Feiticeira de Lava",
		"Epic",
		1200,
		"volcano",
		"#FF6F00",
		"#FFAB00",
		{ "staff" }
	),
	c("volcano_oni", "Oni, Rei das Cinzas", "Legendary", 4000, "volcano", "#4A148C", "#9E9E9E", { "horns" }),
	c(
		"volcano_phoenix",
		"Fênix Carmesim",
		"Mythic",
		15000,
		"volcano",
		"#D50000",
		"#FFAB00",
		{ "wings" },
		"beast"
	),

	-- Cidade Neon
	c("neon_jun", "Jun Hacker", "Common", 1000, "neon", "#455A64", "#00E5FF", { "visor" }),
	c("neon_nova", "Nova Patinadora", "Uncommon", 2000, "neon", "#EC407A", "#F8BBD0", { "none" }),
	c("neon_zero", "Zero Ciborgue", "Rare", 5000, "neon", "#B0BEC5", "#00E5FF", { "visor" }),
	c("neon_aiko", "Aiko, Idol Holográfica", "Epic", 12000, "neon", "#E040FB", "#18FFFF", { "ears" }),
	c(
		"neon_mecha",
		"Mecha Kaiju",
		"Legendary",
		40000,
		"neon",
		"#607D8B",
		"#FF1744",
		{ "horns", "visor" },
		"beast"
	),
	c("neon_goddess", "Deusa Digital", "Mythic", 150000, "neon", "#FFFFFF", "#00E5FF", { "wings", "visor" }),

	-- Ovo Celestial (evento)
	c("event_tenshi", "Tenshi do Festival", "Rare", 3000, "event", "#FFF59D", "#FFFFFF", { "wings" }),
	c("event_lantern", "Guardião das Lanternas", "Epic", 8000, "event", "#FF7043", "#212121", { "staff" }),
	c(
		"event_thunder",
		"Senhor do Trovão",
		"Legendary",
		30000,
		"event",
		"#3949AB",
		"#FFEB3B",
		{ "horns", "sword" }
	),
	c("event_moon", "Imperador Lunar", "Mythic", 200000, "event", "#1A237E", "#E0E0E0", { "wings", "staff" }),
}

local ById: { [string]: CharacterDef } = {}
local ByZone: { [string]: { CharacterDef } } = {}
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
