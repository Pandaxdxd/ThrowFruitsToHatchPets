--!strict
-- Todos os textos visíveis em Português (BR) e Inglês. T(key, args) com interpolação {1}, {2}.

local Strings: { [string]: { [string]: string } } = {}

Strings["pt-br"] = {
	-- Raridades
	Rarity_Common = "Comum",
	Rarity_Uncommon = "Incomum",
	Rarity_Rare = "Raro",
	Rarity_Epic = "Épico",
	Rarity_Legendary = "Lendário",
	Rarity_Mythic = "Mítico",

	-- Frutas
	Fruit_apple = "Maçã",
	Fruit_banana = "Banana",
	Fruit_grape = "Uva",
	Fruit_watermelon = "Melancia",
	Fruit_dragonfruit = "Pitaia",
	Fruit_golden_apple = "Maçã Dourada",
	Fruit_star_fruit = "Carambola Estelar",
	Fruit_cosmic_fruit = "Fruta Cósmica",
	FruitShort_apple = "Maçã",
	FruitShort_banana = "Banana",
	FruitShort_grape = "Uva",
	FruitShort_watermelon = "Melancia",
	FruitShort_dragonfruit = "Pitaia",
	FruitShort_golden_apple = "Dourada",
	FruitShort_star_fruit = "Estelar",
	FruitShort_cosmic_fruit = "Cósmica",

	-- Zonas e ovos
	Zone_sakura = "Bosque das Cerejeiras",
	Zone_bamboo = "Floresta de Bambu",
	Zone_volcano = "Ilha do Vulcão",
	Zone_neon = "Cidade Neon",
	Zone_event = "Evento",
	Egg_sakura = "Ovo de Cerejeira",
	Egg_bamboo = "Ovo de Jade",
	Egg_volcano = "Ovo de Brasa",
	Egg_neon = "Ovo Holográfico",
	Egg_event = "Ovo Celestial",

	-- Upgrades
	Upgrade_Luck = "Sorte",
	Upgrade_TeamSlots = "Vagas no Cercado",
	Upgrade_Backpack = "Mochila",
	UpgradeEffect_Luck = "Sorte: +{1} → +{2}",
	UpgradeEffect_TeamSlots = "Vagas: {1} → {2}",
	UpgradeEffect_Backpack = "Capacidade: {1} → {2}",
	UpgradeEffectMax_Luck = "Sorte: +{1}",
	UpgradeEffectMax_TeamSlots = "Vagas: {1}",
	UpgradeEffectMax_Backpack = "Capacidade: {1}",

	-- Passes e produtos
	Pass_DoubleLuck = "2x Sorte",
	Pass_DoubleCoins = "2x Moedas",
	Pass_AutoThrow = "Pesca Automática",
	Pass_ExtraSlots = "+3 Vagas no Cercado",
	Pass_BigBackpack = "Mochila Gigante",
	PassDesc_DoubleLuck = "Dobra sua sorte para sempre",
	PassDesc_DoubleCoins = "Dobra sua renda para sempre",
	PassDesc_AutoThrow = "Na doca, lança e puxa sozinho",
	PassDesc_ExtraSlots = "+3 personagens no cercado",
	PassDesc_BigBackpack = "+100 de espaço no inventário",
	Product_CoinsSmall = "Saco de Moedas",
	Product_CoinsBig = "Baú de Moedas",
	Product_GoldenApples10 = "Isca Maçã Dourada",
	Product_CosmicFruits5 = "Isca Fruta Cósmica",
	ProductDesc_CoinsSmall = "10 minutos de renda (mín. 500)",
	ProductDesc_CoinsBig = "1 hora de renda (mín. 5.000)",
	ProductDesc_GoldenApples10 = "Libera a isca Maçã Dourada para sempre",
	ProductDesc_CosmicFruits5 = "Libera a isca Fruta Cósmica para sempre",

	-- Varas
	Rod_wooden = "Vara de Bambu",
	Rod_fiberglass = "Vara de Fibra",
	Rod_carbon = "Vara de Carbono",
	Rod_golden = "Vara Dourada",
	Rod_neon = "Vara Neon",
	Rod_celestial = "Vara Celestial",
	Rods_Title = "🎣 Loja de Varas",
	Rods_Power = "💪 Força {1}",
	Rods_PowerUp = "💪 Força {1} → {2}",
	Rods_Level = "Nível {1}/{2}",
	Rods_Upgrade = "Melhorar {1} 💰",
	Rods_Max = "MÁX",
	Rods_Buy = "Comprar {1} 💰",
	Rods_Equip = "Equipar",
	Rods_Equipped = "✅ Equipada",
	Rods_Current = "Sua vara: {1}",
	Rods_Reach = "Alcança: {1}",
	Rods_Free = "Grátis",

	-- Doca e medidor
	Fish_GoToDock = "Vá até a ponta de uma doca para pescar! 🎣",
	Meter_Title = "FORÇA",
	Meter_HintMouse = "Clique na hora certa!",
	Meter_HintTouch = "Toque 🎣 na hora certa!",
	Meter_HintPad = "Aperte R2 na hora certa!",
	Meter_Result = "{1} studs • Sorte x{2}",
	Meter_Perfect = "PERFEITO!",
	Meter_Great = "ÓTIMO!",
	Meter_Good = "BOM",
	Meter_Weak = "FRACO...",
	Meter_Reach = "Alcance máx: {1}",
	HUD_GoToDock = "🎣 Vá até uma doca para pescar",
	HUD_Power = "💪 {1}",
	HUD_Rods = "Varas",
	HUD_Baits = "Iscas",

	-- Cercado
	Pen_Prompt = "+1 vaga ({1} 💰)",
	Pen_Object = "Cercado",
	Sea_Sign = "{1}\n💪 Força {2}+",

	-- HUD
	HUD_Inventory = "Inventário",
	HUD_Upgrades = "Upgrades",
	HUD_Index = "Índice",
	HUD_Rebirth = "Rebirth",
	HUD_Store = "Loja",
	HUD_Settings = "Config",
	HUD_PerSecond = "+{1}/s",
	Fish_Bite = "🎣 FISGOU!",
	Fish_Caught = "✨ CAPTURADO!",
	Fish_Lost = "💨 O ovo escapou!",
	Fish_Escaped = "O ovo escapou...",
	Fish_Busy = "Outro jogador já está pescando esse ovo",
	Fish_NoEgg = "Nenhum ovo veio... tente de novo",
	Fish_EventCatch = "🌟 +1 captura no Ovo Celestial!",
	Fish_HoldMouse = "Segure o clique para subir",
	Fish_HoldTouch = "Segure 🎣 para subir",
	Fish_HoldPad = "Segure R2 para subir",
	Fish_Auto = "🤖 Pesca automática",
	HUD_Throw = "Pescar",
	HUD_AutoOn = "Auto: ON",
	HUD_AutoOff = "Auto: OFF",

	-- Evento
	Event_Banner = "🌟 Ovo Celestial em {1}",
	Event_Active = "🌟 Ovo Celestial no mar! {1}",
	Event_Incoming = "🌟 Ovo Celestial aparecendo no mar em {1}s!",
	Event_Spawned = "🌟 O Ovo Celestial chegou! Lance a isca perto dele, na frente das docas!",
	Event_FlewAway = "O Ovo Celestial voou embora...",
	Event_Hatched = "🌟 O Ovo Celestial chocou!",
	Event_Top = "🏆 Top contribuidores",

	-- Loja de frutas
	Shop_Title = "🍎 Barraca de Iscas",
	Shop_Price = "{1} 💰",
	Shop_Feed = "Isca fácil: +{1}%",
	Shop_Luck = "Sorte: x{1}",
	Shop_Hint = "Compre uma vez, use para sempre ∞",
	Shop_Free = "Grátis ∞",
	Shop_Buy = "Comprar {1} 💰",
	Shop_Equip = "Equipar",
	Shop_Equipped = "✅ Equipada",

	-- Upgrades
	Upgrades_Title = "⬆️ Upgrades",
	Upgrades_Level = "Nível {1}/{2}",
	Upgrades_Max = "MÁX",
	Upgrades_Buy = "{1} 💰",

	-- Inventário
	Inventory_Title = "🎒 Inventário",
	Inventory_Count = "🎒 {1}/{2}",
	Inventory_Team = "🏡 Cercado {1}/{2}",
	Inventory_EquipBest = "Melhores no cercado",
	Inventory_SellLow = "Vender Comuns/Incomuns",
	Inventory_ConfirmSellLow = "Vender todos os Comuns e Incomuns não travados e fora do cercado?",
	Inventory_Empty = "Pesque ovos para conseguir personagens!",
	Inventory_Equip = "Pôr no cercado",
	Inventory_Unequip = "Tirar do cercado",
	Inventory_Sell = "Vender (+{1})",
	Inventory_Lock = "🔒 Travar",
	Inventory_Unlock = "🔓 Destravar",
	Inventory_Income = "{1}/s",
	Inventory_SelectHint = "Toque em um personagem",

	-- Índice
	Index_Title = "📖 Índice",
	Index_Progress = "{1}/{2} descobertos",
	Index_Bonus = "Complete a zona: +10% de renda",
	Index_BonusActive = "✅ Zona completa: +10% de renda",
	Index_Unknown = "???",
	Index_TotalBonus = "Bônus total do índice: +{1}",

	-- Rebirth
	Rebirth_Title = "🔄 Rebirth",
	Rebirth_Cost = "Custo: {1} 💰",
	Rebirth_Resets = "❌ Reseta: moedas, iscas, varas, Sorte e áreas descobertas",
	Rebirth_Keeps = "✅ Mantém: personagens, cercado, índice, mochila, passes e contadores",
	Rebirth_Bonus = "Bônus de renda: +{1} → +{2}",
	Rebirth_Button = "Renascer!",
	Rebirth_Confirm = "Tem certeza? Moedas, iscas, varas e Sorte serão resetados.",
	Rebirth_Count = "Rebirths: {1}",

	-- Configurações
	Settings_Title = "⚙️ Configurações",
	Settings_Music = "🎵 Música",
	Settings_SFX = "🔊 Efeitos",
	Settings_Language = "🌐 Idioma",
	Settings_On = "Ligado",
	Settings_Off = "Desligado",
	Lang_auto = "Auto",
	Lang_pt = "Português",
	Lang_en = "English",

	-- Loja Robux
	Store_Title = "🛒 Loja",
	Store_Passes = "Game Passes",
	Store_Products = "Itens",
	Store_Owned = "✅ Comprado",
	Store_Test = "Testar (Studio)",
	Store_Robux = " {1}",

	-- Genérico
	Confirm_Yes = "Sim",
	Confirm_No = "Não",

	-- Chocagem
	Hatch_New = "NOVO!",
	Hatch_AutoSold = "Vendido automaticamente (+{1} 💰)",
	Hatch_Tap = "Toque para continuar",

	-- Erros
	Err_NotEnoughCoins = "Moedas insuficientes!",
	Err_AlreadyOwned = "Você já tem isso!",
	Err_NotOwned = "Compre primeiro!",
	Err_NotYourPen = "Este cercado não é seu!",
	Err_MaxLevel = "Nível máximo!",
	Err_Locked = "Personagem travado!",
	Err_TeamFull = "Equipe cheia!",
	Err_NotFound = "Não encontrado.",
	Err_Generic = "Algo deu errado. Tente de novo.",
	Err_RateLimit = "Calma! Muito rápido.",
	Err_NotLoaded = "Carregando seus dados...",
	Err_NothingToSell = "Nada para vender.",
	Err_Unavailable = "Indisponível.",

	-- Sucesso
	Ok_Bought = "Compra feita! +{1} {2}",
	Ok_ZoneDiscovered = "🌊 Nova área descoberta: {1}!",
	Ok_BaitBought = "🍎 {1} comprada e equipada! Infinita para sempre.",
	Ok_RodBought = "🎣 {1} comprada e equipada!",
	Ok_RodUpgrade = "🎣 {1} nível {2}! Força {3}",
	Ok_Upgrade = "⬆️ {1} nível {2}!",
	Ok_Sold = "Vendido por {1} 💰",
	Ok_SoldBulk = "{1} personagens vendidos por {2} 💰",
	Ok_AutoSold = "Inventário cheio! {1} vendido por {2} 💰",
	Ok_Rebirth = "🔄 Rebirth! Renda agora +{1}",
	Ok_EquippedBest = "Melhores personagens equipados!",
	Ok_Purchase = "Obrigado pela compra! {1}",
	Ok_DevCommand = "Comando executado: {1}",
	HUD_Admin = "Admin",
	Admin_Title = "🛠️ Painel de Admin",
	Admin_UnlockAll = "🔓 Desbloquear tudo",
	Admin_AllBaits = "🍎 Todas as iscas",
	Admin_MaxRods = "🎣 Varas no máximo",
	Admin_MaxUpgrades = "⬆️ Upgrades no máximo",
	Admin_AllPets = "🐾 Todos os animais",
	Admin_Event = "🌟 Chamar Ovo Celestial",
	Admin_Reset = "🗑️ Zerar meus dados",
	Admin_ResetConfirm = "Apagar todo o seu progresso?",
	Admin_GiveCoins = "💰 Dar moedas",
	Admin_CoinsPlaceholder = "Quantidade",
	Admin_Done = "✅ Feito!",
	Err_NoPermission = "Você não tem permissão.",

	-- Anúncios
	Announce_Hatch = "✨ {1} chocou {2} ({3})!",

	-- Mundo
	Stand_Prompt = "Comprar iscas",
	Stand_Object = "Barraca",
	Stand_Sign = "🍎 ISCAS",
	RodStand_Prompt = "Comprar varas",
	RodStand_Object = "Loja de Varas",
	RodStand_Sign = "🎣 VARAS",
	Leaderboard_Title = "🏆 Top Chocadores",
	Leaderboard_Loading = "Carregando…",
}

Strings["en-us"] = {
	Rarity_Common = "Common",
	Rarity_Uncommon = "Uncommon",
	Rarity_Rare = "Rare",
	Rarity_Epic = "Epic",
	Rarity_Legendary = "Legendary",
	Rarity_Mythic = "Mythic",

	Fruit_apple = "Apple",
	Fruit_banana = "Banana",
	Fruit_grape = "Grape",
	Fruit_watermelon = "Watermelon",
	Fruit_dragonfruit = "Dragon Fruit",
	Fruit_golden_apple = "Golden Apple",
	Fruit_star_fruit = "Star Fruit",
	Fruit_cosmic_fruit = "Cosmic Fruit",
	FruitShort_apple = "Apple",
	FruitShort_banana = "Banana",
	FruitShort_grape = "Grape",
	FruitShort_watermelon = "Melon",
	FruitShort_dragonfruit = "Dragon",
	FruitShort_golden_apple = "Golden",
	FruitShort_star_fruit = "Star",
	FruitShort_cosmic_fruit = "Cosmic",

	Zone_sakura = "Cherry Blossom Grove",
	Zone_bamboo = "Bamboo Forest",
	Zone_volcano = "Volcano Island",
	Zone_neon = "Neon City",
	Zone_event = "Event",
	Egg_sakura = "Cherry Blossom Egg",
	Egg_bamboo = "Jade Egg",
	Egg_volcano = "Ember Egg",
	Egg_neon = "Holo Egg",
	Egg_event = "Celestial Egg",

	Upgrade_Luck = "Luck",
	Upgrade_TeamSlots = "Pen Slots",
	Upgrade_Backpack = "Backpack",
	UpgradeEffect_Luck = "Luck: +{1} → +{2}",
	UpgradeEffect_TeamSlots = "Slots: {1} → {2}",
	UpgradeEffect_Backpack = "Capacity: {1} → {2}",
	UpgradeEffectMax_Luck = "Luck: +{1}",
	UpgradeEffectMax_TeamSlots = "Slots: {1}",
	UpgradeEffectMax_Backpack = "Capacity: {1}",

	Pass_DoubleLuck = "2x Luck",
	Pass_DoubleCoins = "2x Coins",
	Pass_AutoThrow = "Auto Fishing",
	Pass_ExtraSlots = "+3 Pen Slots",
	Pass_BigBackpack = "Giant Backpack",
	PassDesc_DoubleLuck = "Doubles your luck forever",
	PassDesc_DoubleCoins = "Doubles your income forever",
	PassDesc_AutoThrow = "On a dock, casts and reels for you",
	PassDesc_ExtraSlots = "+3 characters in your pen",
	PassDesc_BigBackpack = "+100 inventory space",
	Product_CoinsSmall = "Coin Bag",
	Product_CoinsBig = "Coin Chest",
	Product_GoldenApples10 = "Golden Apple Bait",
	Product_CosmicFruits5 = "Cosmic Fruit Bait",
	ProductDesc_CoinsSmall = "10 minutes of income (min. 500)",
	ProductDesc_CoinsBig = "1 hour of income (min. 5,000)",
	ProductDesc_GoldenApples10 = "Unlocks the Golden Apple bait forever",
	ProductDesc_CosmicFruits5 = "Unlocks the Cosmic Fruit bait forever",

	Rod_wooden = "Bamboo Rod",
	Rod_fiberglass = "Fiberglass Rod",
	Rod_carbon = "Carbon Rod",
	Rod_golden = "Golden Rod",
	Rod_neon = "Neon Rod",
	Rod_celestial = "Celestial Rod",
	Rods_Title = "🎣 Rod Shop",
	Rods_Power = "💪 Power {1}",
	Rods_PowerUp = "💪 Power {1} → {2}",
	Rods_Level = "Level {1}/{2}",
	Rods_Upgrade = "Upgrade {1} 💰",
	Rods_Max = "MAX",
	Rods_Buy = "Buy {1} 💰",
	Rods_Equip = "Equip",
	Rods_Equipped = "✅ Equipped",
	Rods_Current = "Your rod: {1}",
	Rods_Reach = "Reaches: {1}",
	Rods_Free = "Free",

	Fish_GoToDock = "Go to the end of a dock to fish! 🎣",
	Meter_Title = "POWER",
	Meter_HintMouse = "Click at the right time!",
	Meter_HintTouch = "Tap 🎣 at the right time!",
	Meter_HintPad = "Press R2 at the right time!",
	Meter_Result = "{1} studs • Luck x{2}",
	Meter_Perfect = "PERFECT!",
	Meter_Great = "GREAT!",
	Meter_Good = "GOOD",
	Meter_Weak = "WEAK...",
	Meter_Reach = "Max reach: {1}",
	HUD_GoToDock = "🎣 Go to a dock to fish",
	HUD_Power = "💪 {1}",
	HUD_Rods = "Rods",
	HUD_Baits = "Baits",

	Pen_Prompt = "+1 slot ({1} 💰)",
	Pen_Object = "Pen",
	Sea_Sign = "{1}\n💪 Power {2}+",

	HUD_Inventory = "Inventory",
	HUD_Upgrades = "Upgrades",
	HUD_Index = "Index",
	HUD_Rebirth = "Rebirth",
	HUD_Store = "Store",
	HUD_Settings = "Settings",
	HUD_PerSecond = "+{1}/s",
	Fish_Bite = "🎣 HOOKED!",
	Fish_Caught = "✨ CAUGHT!",
	Fish_Lost = "💨 The egg got away!",
	Fish_Escaped = "The egg got away...",
	Fish_Busy = "Another player is already fishing that egg",
	Fish_NoEgg = "No egg came... try again",
	Fish_EventCatch = "🌟 +1 catch on the Celestial Egg!",
	Fish_HoldMouse = "Hold click to go up",
	Fish_HoldTouch = "Hold 🎣 to go up",
	Fish_HoldPad = "Hold R2 to go up",
	Fish_Auto = "🤖 Auto fishing",
	HUD_Throw = "Fish",
	HUD_AutoOn = "Auto: ON",
	HUD_AutoOff = "Auto: OFF",

	Event_Banner = "🌟 Celestial Egg in {1}",
	Event_Active = "🌟 Celestial Egg at sea! {1}",
	Event_Incoming = "🌟 Celestial Egg appearing at sea in {1}s!",
	Event_Spawned = "🌟 The Celestial Egg has arrived! Cast near it, in front of the docks!",
	Event_FlewAway = "The Celestial Egg flew away...",
	Event_Hatched = "🌟 The Celestial Egg hatched!",
	Event_Top = "🏆 Top contributors",

	Shop_Title = "🍎 Bait Stand",
	Shop_Price = "{1} 💰",
	Shop_Feed = "Easy bait: +{1}%",
	Shop_Luck = "Luck: x{1}",
	Shop_Hint = "Buy once, use forever ∞",
	Shop_Free = "Free ∞",
	Shop_Buy = "Buy {1} 💰",
	Shop_Equip = "Equip",
	Shop_Equipped = "✅ Equipped",

	Upgrades_Title = "⬆️ Upgrades",
	Upgrades_Level = "Level {1}/{2}",
	Upgrades_Max = "MAX",
	Upgrades_Buy = "{1} 💰",

	Inventory_Title = "🎒 Inventory",
	Inventory_Count = "🎒 {1}/{2}",
	Inventory_Team = "🏡 Pen {1}/{2}",
	Inventory_EquipBest = "Best in pen",
	Inventory_SellLow = "Sell Common/Uncommon",
	Inventory_ConfirmSellLow = "Sell every unlocked Common and Uncommon that isn't in your pen?",
	Inventory_Empty = "Fish eggs to get characters!",
	Inventory_Equip = "Put in pen",
	Inventory_Unequip = "Take out",
	Inventory_Sell = "Sell (+{1})",
	Inventory_Lock = "🔒 Lock",
	Inventory_Unlock = "🔓 Unlock",
	Inventory_Income = "{1}/s",
	Inventory_SelectHint = "Tap a character",

	Index_Title = "📖 Index",
	Index_Progress = "{1}/{2} discovered",
	Index_Bonus = "Complete the zone: +10% income",
	Index_BonusActive = "✅ Zone complete: +10% income",
	Index_Unknown = "???",
	Index_TotalBonus = "Total index bonus: +{1}",

	Rebirth_Title = "🔄 Rebirth",
	Rebirth_Cost = "Cost: {1} 💰",
	Rebirth_Resets = "❌ Resets: coins, baits, rods, Luck and discovered areas",
	Rebirth_Keeps = "✅ Keeps: characters, pen, index, backpack, passes and counters",
	Rebirth_Bonus = "Income bonus: +{1} → +{2}",
	Rebirth_Button = "Rebirth!",
	Rebirth_Confirm = "Are you sure? Coins, baits, rods and Luck will be reset.",
	Rebirth_Count = "Rebirths: {1}",

	Settings_Title = "⚙️ Settings",
	Settings_Music = "🎵 Music",
	Settings_SFX = "🔊 Sound effects",
	Settings_Language = "🌐 Language",
	Settings_On = "On",
	Settings_Off = "Off",
	Lang_auto = "Auto",
	Lang_pt = "Português",
	Lang_en = "English",

	Store_Title = "🛒 Store",
	Store_Passes = "Game Passes",
	Store_Products = "Items",
	Store_Owned = "✅ Owned",
	Store_Test = "Test (Studio)",
	Store_Robux = " {1}",

	Confirm_Yes = "Yes",
	Confirm_No = "No",

	Hatch_New = "NEW!",
	Hatch_AutoSold = "Auto-sold (+{1} 💰)",
	Hatch_Tap = "Tap to continue",

	Err_NotEnoughCoins = "Not enough coins!",
	Err_AlreadyOwned = "You already own that!",
	Err_NotOwned = "Buy it first!",
	Err_NotYourPen = "This isn't your pen!",
	Err_MaxLevel = "Max level!",
	Err_Locked = "Character is locked!",
	Err_TeamFull = "Team is full!",
	Err_NotFound = "Not found.",
	Err_Generic = "Something went wrong. Try again.",
	Err_RateLimit = "Slow down!",
	Err_NotLoaded = "Loading your data...",
	Err_NothingToSell = "Nothing to sell.",
	Err_Unavailable = "Unavailable.",

	Ok_Bought = "Purchased! +{1} {2}",
	Ok_ZoneDiscovered = "🌊 New area discovered: {1}!",
	Ok_BaitBought = "🍎 {1} bought and equipped! Infinite forever.",
	Ok_RodBought = "🎣 {1} bought and equipped!",
	Ok_RodUpgrade = "🎣 {1} level {2}! Power {3}",
	Ok_Upgrade = "⬆️ {1} level {2}!",
	Ok_Sold = "Sold for {1} 💰",
	Ok_SoldBulk = "{1} characters sold for {2} 💰",
	Ok_AutoSold = "Inventory full! {1} sold for {2} 💰",
	Ok_Rebirth = "🔄 Rebirth! Income now +{1}",
	Ok_EquippedBest = "Best characters equipped!",
	Ok_Purchase = "Thanks for your purchase! {1}",
	Ok_DevCommand = "Command executed: {1}",
	HUD_Admin = "Admin",
	Admin_Title = "🛠️ Admin Panel",
	Admin_UnlockAll = "🔓 Unlock everything",
	Admin_AllBaits = "🍎 All baits",
	Admin_MaxRods = "🎣 Max rods",
	Admin_MaxUpgrades = "⬆️ Max upgrades",
	Admin_AllPets = "🐾 All pets",
	Admin_Event = "🌟 Spawn Celestial Egg",
	Admin_Reset = "🗑️ Reset my data",
	Admin_ResetConfirm = "Erase all your progress?",
	Admin_GiveCoins = "💰 Give coins",
	Admin_CoinsPlaceholder = "Amount",
	Admin_Done = "✅ Done!",
	Err_NoPermission = "You don't have permission.",

	Announce_Hatch = "✨ {1} hatched {2} ({3})!",

	Stand_Prompt = "Buy baits",
	Stand_Object = "Stand",
	Stand_Sign = "🍎 BAITS",
	RodStand_Prompt = "Buy rods",
	RodStand_Object = "Rod Shop",
	RodStand_Sign = "🎣 RODS",
	Leaderboard_Title = "🏆 Top Hatchers",
	Leaderboard_Loading = "Loading…",
}

local Localization = {
	Strings = Strings,
	Languages = { "pt-br", "en-us" },
	Current = "en-us",
}

-- "auto" usa o idioma do Roblox: começa com "pt" → pt-br, senão en-us.
function Localization.resolve(setting: string?): string
	if setting == "pt-br" or setting == "en-us" then
		return setting
	end
	local ok, locale = pcall(function()
		return game:GetService("LocalizationService").RobloxLocaleId
	end)
	if ok and type(locale) == "string" and string.sub(string.lower(locale), 1, 2) == "pt" then
		return "pt-br"
	end
	return "en-us"
end

function Localization.setLanguage(setting: string?)
	Localization.Current = Localization.resolve(setting)
end

-- Argumentos podem ser strings/números ou { key = "..." } para traduzir uma chave.
function Localization.T(key: string, args: { any }?): string
	local lang = Strings[Localization.Current] or Strings["en-us"]
	local text = lang[key] or Strings["en-us"][key] or key
	if args then
		text = string.gsub(text, "{(%d+)}", function(index: string)
			local value = args[tonumber(index) :: number]
			if value == nil then
				return ""
			end
			if type(value) == "table" and value.key then
				return Localization.T(value.key, value.args)
			end
			return tostring(value)
		end)
	end
	return text
end

return Localization
