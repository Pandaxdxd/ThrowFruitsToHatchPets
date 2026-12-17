--!strict
-- Upgrades compráveis com moedas. Custo: floor(custoBase * crescimento ^ nível).

export type Upgrade = {
	Id: string,
	Order: number,
	NameKey: string,
	EffectKey: string,
	MaxLevel: number,
	BaseCost: number,
	Growth: number,
	ResetOnRebirth: boolean,
}

local List: { Upgrade } = {
	{
		Id = "Luck",
		Order = 3,
		NameKey = "Upgrade_Luck",
		EffectKey = "UpgradeEffect_Luck",
		MaxLevel = 30,
		BaseCost = 200,
		Growth = 1.7,
		ResetOnRebirth = true,
	},
	{
		-- Vagas no cercado (personagens que geram dinheiro). Preço sobe a cada expansão.
		Id = "TeamSlots",
		Order = 1,
		NameKey = "Upgrade_TeamSlots",
		EffectKey = "UpgradeEffect_TeamSlots",
		MaxLevel = 45, -- 5 vagas iniciais + 45 = 50
		BaseCost = 250,
		Growth = 1.45,
		ResetOnRebirth = false,
	},
	{
		-- Pesca mais rápida: a barra de captura enche mais depressa no minigame.
		Id = "ReelSpeed",
		Order = 2,
		NameKey = "Upgrade_ReelSpeed",
		EffectKey = "UpgradeEffect_ReelSpeed",
		MaxLevel = 50,
		BaseCost = 300,
		Growth = 1.4,
		ResetOnRebirth = false,
	},
	{
		-- Hitbox maior: a zona verde do minigame fica mais alta.
		Id = "CatchZone",
		Order = 4,
		NameKey = "Upgrade_CatchZone",
		EffectKey = "UpgradeEffect_CatchZone",
		MaxLevel = 50,
		BaseCost = 300,
		Growth = 1.4,
		ResetOnRebirth = false,
	},
	{
		Id = "Backpack",
		Order = 5,
		NameKey = "Upgrade_Backpack",
		EffectKey = "UpgradeEffect_Backpack",
		MaxLevel = 10,
		BaseCost = 500,
		Growth = 2,
		ResetOnRebirth = false,
	},
}

local ById: { [string]: Upgrade } = {}
for _, upgrade in List do
	ById[upgrade.Id] = upgrade
end

local Upgrades = {
	List = List,
	ById = ById,

	-- Efeito por nível
	LuckPerLevel = 0.05,
	SlotsPerLevel = 1,
	BackpackPerLevel = 25,
	ReelSpeedPerLevel = 0.04, -- +4% de velocidade de captura por nível (x3 no 50)
	CatchZonePerLevel = 0.02, -- +2% de zona verde por nível (x2 no 50)
}

function Upgrades.get(id: string): Upgrade?
	return ById[id]
end

function Upgrades.cost(id: string, level: number): number
	local upgrade = ById[id]
	if not upgrade then
		return math.huge
	end
	return math.floor(upgrade.BaseCost * upgrade.Growth ^ level)
end

return Upgrades
