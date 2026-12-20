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
		Id = "Backpack",
		Order = 5,
		NameKey = "Upgrade_Backpack",
		EffectKey = "UpgradeEffect_Backpack",
		MaxLevel = 10,
		BaseCost = 500,
		Growth = 2,
		ResetOnRebirth = false,
	},
	{
		-- Multiplicador do treino de Força (Shared.Training.boost): x1,5 → x30. Não zera no Rebirth.
		Id = "TrainBoost",
		Order = 2,
		NameKey = "Upgrade_TrainBoost",
		EffectKey = "UpgradeEffect_TrainBoost",
		MaxLevel = 13,
		BaseCost = 500,
		Growth = 25,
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
