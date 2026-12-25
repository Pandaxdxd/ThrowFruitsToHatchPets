--!strict
-- Raridades em ordem crescente. A ordem é usada na fórmula de sorte.

export type Rarity = {
	Id: string,
	Order: number,
	Weight: number,
	Color: Color3,
	NameKey: string,
}

local List: { Rarity } = {
	{ Id = "Common", Order = 1, Weight = 60, Color = Color3.fromHex("#B0B0B0"), NameKey = "Rarity_Common" },
	{
		Id = "Uncommon",
		Order = 2,
		Weight = 25,
		Color = Color3.fromHex("#5CD65C"),
		NameKey = "Rarity_Uncommon",
	},
	{ Id = "Rare", Order = 3, Weight = 10, Color = Color3.fromHex("#3FA9F5"), NameKey = "Rarity_Rare" },
	{ Id = "Epic", Order = 4, Weight = 4, Color = Color3.fromHex("#A64DFF"), NameKey = "Rarity_Epic" },
	{
		Id = "Legendary",
		Order = 5,
		Weight = 0.9,
		Color = Color3.fromHex("#FFB300"),
		NameKey = "Rarity_Legendary",
	},
	{ Id = "Mythic", Order = 6, Weight = 0.1, Color = Color3.fromHex("#FF3B6B"), NameKey = "Rarity_Mythic" },
	-- Secreto e Divino: peso 0, fora da tabela normal (terão sorteio próprio, antes desta tabela)
	{ Id = "Secret", Order = 7, Weight = 0, Color = Color3.fromHex("#9B3DFF"), NameKey = "Rarity_Secret" },
	{ Id = "Divine", Order = 8, Weight = 0, Color = Color3.fromHex("#35E4FF"), NameKey = "Rarity_Divine" },
}

local ById: { [string]: Rarity } = {}
for _, rarity in List do
	ById[rarity.Id] = rarity
end

local Rarities = {
	List = List,
	ById = ById,
}

function Rarities.get(id: string): Rarity
	return ById[id] or List[1]
end

function Rarities.order(id: string): number
	local rarity = ById[id]
	return if rarity then rarity.Order else 1
end

return Rarities
