--!strict
-- Iscas (frutas). Cada isca é comprada UMA vez na barraca e fica infinita para sempre; comprar uma isca
-- nova já a equipa. A Maçã é gratuita. Price = preço único. A sorte vem dos Dados da Sorte (Dice).

export type Fruit = {
	Id: string,
	Order: number,
	NameKey: string,
	ShortKey: string,
	Price: number,
	Dice: { string }, -- Dados da Sorte (ids de Dice.luau), rolados e multiplicados a cada lançamento
	Color: Color3,
	Size: number,
	Neon: boolean,
	Particles: boolean,
	Infinite: boolean, -- true só na isca inicial (já vem comprada)
}

local List: { Fruit } = {
	{
		Id = "apple",
		Order = 1,
		NameKey = "Fruit_apple",
		ShortKey = "FruitShort_apple",
		Price = 0,
		Dice = { "common" },
		Color = Color3.fromHex("#E53935"),
		Size = 1.0,
		Neon = false,
		Particles = false,
		Infinite = true,
	},
	{
		Id = "banana",
		Order = 2,
		NameKey = "Fruit_banana",
		ShortKey = "FruitShort_banana",
		Price = 150,
		Dice = { "golden" },
		Color = Color3.fromHex("#FDD835"),
		Size = 1.0,
		Neon = false,
		Particles = false,
		Infinite = false,
	},
	{
		Id = "grape",
		Order = 3,
		NameKey = "Fruit_grape",
		ShortKey = "FruitShort_grape",
		Price = 1200,
		Dice = { "golden", "common" },
		Color = Color3.fromHex("#7B1FA2"),
		Size = 0.8,
		Neon = false,
		Particles = false,
		Infinite = false,
	},
	{
		Id = "watermelon",
		Order = 4,
		NameKey = "Fruit_watermelon",
		ShortKey = "FruitShort_watermelon",
		Price = 8000,
		Dice = { "golden", "golden" },
		Color = Color3.fromHex("#43A047"),
		Size = 1.6,
		Neon = false,
		Particles = false,
		Infinite = false,
	},
	{
		Id = "dragonfruit",
		Order = 5,
		NameKey = "Fruit_dragonfruit",
		ShortKey = "FruitShort_dragonfruit",
		Price = 50000,
		Dice = { "golden", "golden", "common" },
		Color = Color3.fromHex("#EC407A"),
		Size = 1.2,
		Neon = false,
		Particles = false,
		Infinite = false,
	},
	{
		Id = "golden_apple",
		Order = 6,
		NameKey = "Fruit_golden_apple",
		ShortKey = "FruitShort_golden_apple",
		Price = 300000,
		Dice = { "golden", "golden", "golden" },
		Color = Color3.fromHex("#FFC107"),
		Size = 1.1,
		Neon = true,
		Particles = true,
		Infinite = false,
	},
	{
		Id = "star_fruit",
		Order = 7,
		NameKey = "Fruit_star_fruit",
		ShortKey = "FruitShort_star_fruit",
		Price = 2000000,
		Dice = { "golden", "golden", "golden", "common" },
		Color = Color3.fromHex("#FFF176"),
		Size = 1.2,
		Neon = false,
		Particles = false,
		Infinite = false,
	},
	{
		Id = "cosmic_fruit",
		Order = 8,
		NameKey = "Fruit_cosmic_fruit",
		ShortKey = "FruitShort_cosmic_fruit",
		Price = 15000000,
		Dice = { "golden", "golden", "golden", "golden" },
		Color = Color3.fromHex("#311B92"),
		Size = 1.4,
		Neon = true,
		Particles = true,
		Infinite = false,
	},
}

local ById: { [string]: Fruit } = {}
for _, fruit in List do
	ById[fruit.Id] = fruit
end

local Fruits = {
	List = List,
	ById = ById,
	DefaultId = "apple",
}

function Fruits.get(id: string): Fruit?
	return ById[id]
end

-- Cria a parte visual de uma fruta (usada no projétil e na UI 3D).
function Fruits.makePart(id: string): Part
	local fruit = ById[id] or ById.apple
	local part = Instance.new("Part")
	part.Name = "Fruit_" .. fruit.Id
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * fruit.Size
	part.Color = fruit.Color
	part.Material = if fruit.Neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false

	-- Cabinho verde para parecer fruta
	local stem = Instance.new("Part")
	stem.Name = "Stem"
	stem.Size = Vector3.new(0.12, 0.35, 0.12) * fruit.Size
	stem.Color = Color3.fromHex("#5D4037")
	stem.Material = Enum.Material.SmoothPlastic
	stem.Anchored = false
	stem.Massless = true
	stem.CanCollide = false
	stem.CanQuery = false
	stem.CanTouch = false
	stem.CFrame = part.CFrame * CFrame.new(0, fruit.Size * 0.55, 0)
	stem.Parent = part
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part
	weld.Part1 = stem
	weld.Parent = stem

	if fruit.Particles then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(fruit.Color, Color3.new(1, 1, 1))
		emitter.LightEmission = 1
		emitter.Size = NumberSequence.new(0.3, 0)
		emitter.Lifetime = NumberRange.new(0.3, 0.6)
		emitter.Rate = 25
		emitter.Speed = NumberRange.new(1, 2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Parent = part
	end
	return part
end

return Fruits
