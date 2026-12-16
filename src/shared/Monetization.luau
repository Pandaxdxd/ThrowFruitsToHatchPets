--!strict
-- Game Passes e Developer Products. IDs ficam em 0 até o jogo ser publicado.
-- Com ID 0: no Studio (DevMode) o botão aparece e simula a compra; fora do Studio o item é escondido.

export type Pass = {
	Id: string,
	GamePassId: number,
	NameKey: string,
	DescKey: string,
	Emoji: string,
	SuggestedRobux: number,
}

export type Product = {
	Id: string,
	ProductId: number,
	NameKey: string,
	DescKey: string,
	Emoji: string,
	SuggestedRobux: number,
}

local Passes: { Pass } = {
	{
		Id = "DoubleLuck",
		GamePassId = 0,
		NameKey = "Pass_DoubleLuck",
		DescKey = "PassDesc_DoubleLuck",
		Emoji = "🍀",
		SuggestedRobux = 199,
	},
	{
		Id = "DoubleCoins",
		GamePassId = 0,
		NameKey = "Pass_DoubleCoins",
		DescKey = "PassDesc_DoubleCoins",
		Emoji = "💰",
		SuggestedRobux = 249,
	},
	{
		Id = "AutoThrow",
		GamePassId = 0,
		NameKey = "Pass_AutoThrow",
		DescKey = "PassDesc_AutoThrow",
		Emoji = "🤖",
		SuggestedRobux = 149,
	},
	{
		Id = "ExtraSlots",
		GamePassId = 0,
		NameKey = "Pass_ExtraSlots",
		DescKey = "PassDesc_ExtraSlots",
		Emoji = "👥",
		SuggestedRobux = 299,
	},
	{
		Id = "BigBackpack",
		GamePassId = 0,
		NameKey = "Pass_BigBackpack",
		DescKey = "PassDesc_BigBackpack",
		Emoji = "🎒",
		SuggestedRobux = 99,
	},
}

local Products: { Product } = {
	{
		Id = "CoinsSmall",
		ProductId = 0,
		NameKey = "Product_CoinsSmall",
		DescKey = "ProductDesc_CoinsSmall",
		Emoji = "💰",
		SuggestedRobux = 25,
	},
	{
		Id = "CoinsBig",
		ProductId = 0,
		NameKey = "Product_CoinsBig",
		DescKey = "ProductDesc_CoinsBig",
		Emoji = "💎",
		SuggestedRobux = 99,
	},
	{
		Id = "GoldenApples10",
		ProductId = 0,
		NameKey = "Product_GoldenApples10",
		DescKey = "ProductDesc_GoldenApples10",
		Emoji = "🍏",
		SuggestedRobux = 49,
	},
	{
		Id = "CosmicFruits5",
		ProductId = 0,
		NameKey = "Product_CosmicFruits5",
		DescKey = "ProductDesc_CosmicFruits5",
		Emoji = "🌌",
		SuggestedRobux = 199,
	},
}

local PassById: { [string]: Pass } = {}
for _, pass in Passes do
	PassById[pass.Id] = pass
end
local ProductById: { [string]: Product } = {}
for _, product in Products do
	ProductById[product.Id] = product
end

return {
	Passes = Passes,
	Products = Products,
	PassById = PassById,
	ProductById = ProductById,

	ExtraSlotsAmount = 3,
	BigBackpackAmount = 100,
}
