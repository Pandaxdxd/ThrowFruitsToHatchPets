--!strict
-- Dados da Sorte: cada fruta traz uma fileira de dados. No lançamento o servidor rola todos e multiplica
-- os valores (ex.: 3 × 3 × 4 × 3 = x108). Dados melhores têm faces maiores.

export type Tier = {
	Id: string,
	Order: number,
	NameKey: string,
	Faces: { number },
	Weights: { number },
	Color: Color3, -- cor do dado
	Pip: Color3, -- cor das bolinhas
	Shine: boolean,
}

local List: { Tier } = {
	{
		Id = "common",
		Order = 1,
		NameKey = "Dice_common",
		Faces = { 1, 2, 3, 4, 5, 6 },
		Weights = { 30, 25, 20, 12, 8, 5 },
		Color = Color3.fromHex("#3A3F55"),
		Pip = Color3.fromHex("#FFFFFF"),
		Shine = false,
	},
	{
		Id = "golden",
		Order = 2,
		NameKey = "Dice_golden",
		Faces = { 2, 3, 4, 5, 6 },
		Weights = { 10, 30, 30, 20, 10 },
		Color = Color3.fromHex("#FFC83D"),
		Pip = Color3.fromHex("#5D3A00"),
		Shine = true,
	},
	{
		Id = "diamond",
		Order = 3,
		NameKey = "Dice_diamond",
		Faces = { 3, 4, 5, 6, 7, 8, 9, 10 },
		Weights = { 10, 15, 20, 20, 15, 10, 6, 4 },
		Color = Color3.fromHex("#6FD3FF"),
		Pip = Color3.fromHex("#0D3B66"),
		Shine = true,
	},
	{
		Id = "cosmic",
		Order = 4,
		NameKey = "Dice_cosmic",
		Faces = { 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 },
		Weights = { 4, 6, 8, 10, 11, 12, 12, 11, 10, 9, 7 },
		Color = Color3.fromHex("#7B4DFF"),
		Pip = Color3.fromHex("#FFF59D"),
		Shine = true,
	},
}

local ById: { [string]: Tier } = {}
for _, tier in List do
	ById[tier.Id] = tier
end

local Dice = {
	List = List,
	ById = ById,
}

function Dice.get(id: string): Tier?
	return ById[id]
end

-- Rola um dado: devolve o valor da face sorteada pelo peso.
function Dice.roll(id: string, rng: Random): number
	local tier = ById[id] or List[1]
	local total = 0
	for _, weight in tier.Weights do
		total += weight
	end
	local pick = rng:NextNumber() * total
	for i, weight in tier.Weights do
		pick -= weight
		if pick <= 0 then
			return tier.Faces[i]
		end
	end
	return tier.Faces[#tier.Faces]
end

return Dice
