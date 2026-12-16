# Throw Fruits to Hatch Pets 🍎🥚🐾

> **Nota (2026-12):** o jogo mudou bastante desde esta especificação. Agora se chama *Throw Fruits to Hatch Pets*: pesca com vara e isca nas docas de um mar gigante, e os personagens são animais originais em pixel art 3D (voxel). O código em `src/` é a referência atual; o texto abaixo é a especificação original.

Jogo para Roblox em que os jogadores **arremessam frutas em ovos gigantes** espalhados pelo mapa. Cada acerto alimenta o ovo; quando ele enche, **choca um personagem original estilo anime**, que segue o jogador e gera moedas. Com as moedas o jogador compra frutas melhores, melhora o braço, libera novas zonas e faz rebirth.

> **🎣 Mudança de design (substitui o "arremesso que alimenta o ovo"):** o jogo agora é de **pesca**.
> Cada zona tem um **lago** com ovos boiando, e o Ovo Celestial aparece na **fonte** da praça. O jogador usa uma
> **vara de pescar** e lança a fruta como **isca** perto de um ovo. Depois de 1,2–3 s o ovo **morde** e começa o
> **minigame de puxar**: segurar o clique/R2/botão 🎣 faz a zona verde subir e soltar faz ela descer; é preciso manter
> o ovo dentro da zona até a barra de captura encher. Ao capturar, o ovo **choca na hora**.
> A isca define a **sorte** (raridade, como antes) e a **facilidade** (`Fruits.Ease`: zona maior e ovo mais calmo).
> Cada zona tem uma **dificuldade** (`Zones.Difficulty`). Um ovo fisgado fica reservado para quem o fisgou.
> O Ovo Celestial aceita vários pescadores: cada captura vale 1 ponto, e ele precisa de
> `EventCatchesPerPlayer × jogadores` pontos; o top 3 e a regra de 1% continuam valendo.
> O servidor valida tudo: isca, alcance, ovo perto da isca, reserva, e o tempo mínimo do minigame (anticheat).
> Código: `FishingService` (servidor), `FishingController` (input + minigame) e `BaitController` (linha/isca visuais).
> Upgrades renomeados: Força do Braço → **Linha Longa** (alcance), Arremesso Rápido → **Molinete Rápido** (recarga);
> o passe Arremesso Automático → **Pesca Automática** (lança e puxa sozinho).
> Nas seções abaixo, onde falam em "arremessar/alimentar", leia "pescar/capturar".

> Este README é a **especificação completa** do jogo. Ele foi escrito para que o Claude Code consiga construir o jogo inteiro, funcional, a partir de um único prompt. Tudo o que não estiver especificado aqui deve ser decidido de forma simples, robusta e consistente com o resto do documento.

---

## 0. Prompt para colar no Claude Code

Abra o terminal numa pasta vazia com este README dentro e cole:

```
Leia o README.md inteiro antes de começar. Construa o jogo "Throw Fruits to Hatch Anime"
exatamente como especificado, usando Rojo e Luau, sem pacotes externos.
Siga a ordem da seção "Ordem de implementação". Crie TODOS os arquivos listados na
seção "Estrutura do projeto", com código completo (sem TODOs, sem placeholders de lógica).
O mapa, os ovos, os personagens e toda a UI devem ser gerados por código, sem depender
de assets ou modelos feitos à mão no Studio.
Ao terminar cada etapa, rode `rojo build default.project.json -o build.rbxlx` e
`selene src` e corrija qualquer erro antes de seguir.
No final, confira cada item da seção "Critérios de aceitação" e me diga como testar.
```

---

## 1. Visão geral

| Item | Valor |
|---|---|
| Gênero | Simulator / incremental / coleção (hatch) com co-op casual |
| Público | 8–16 anos, foco em mobile (≥ 60% dos jogadores), também PC e console |
| Sessão típica | 10–30 minutos |
| Idiomas | Português (BR) e Inglês, detectado automaticamente |
| Jogadores por servidor | 12 |
| Loop principal | Arremessar fruta → ovo enche → choca personagem → personagem gera moedas → comprar frutas/upgrades → zona nova → ovos melhores → rebirth |

### Pilares de design
1. **Entendível em 10 segundos**: clicou/tocou, a fruta voa, o ovo enche. Sem tutorial de texto.
2. **Co-op caótico**: vários jogadores alimentam o mesmo ovo e todos que contribuíram têm chance de chocar.
3. **Raridade visível**: cada raridade tem cor, brilho e som próprios; chocar um Lendário é um momento.
4. **Tudo original**: personagens com *estilo* anime, mas **nenhum personagem, nome ou marca de anime existente**.

---

## 2. Stack e ferramentas

- **Rojo 7** (sincroniza arquivos do disco com o Roblox Studio). O Claude Code escreve arquivos; o Rojo leva pro Studio.
- **Luau** com `--!strict` no topo de todos os módulos onde for viável (use `--!nonstrict` só se o strict atrapalhar algo de API do Roblox).
- **Selene** para lint (`std = "roblox"`), **StyLua** para formatação.
- **Sem pacotes externos** (sem Wally, sem Knit, sem ProfileService). Tudo implementado aqui.
- Toolchain via **Rokit** (ou Aftman):

`rokit.toml`
```toml
[tools]
rojo = "rojo-rbx/rojo@7.4.4"
selene = "Kampfkarren/selene@0.27.1"
stylua = "JohnnyMorganz/StyLua@0.20.0"
```
> Se alguma versão não existir, use a mais recente estável da mesma ferramenta.

`selene.toml`
```toml
std = "roblox"

[lints]
shadowing = "allow"
```

`stylua.toml`
```toml
indent_type = "Tabs"
column_width = 110
```

---

## 3. Estrutura do projeto

```
throw-fruits-to-hatch-anime/
├── README.md
├── rokit.toml
├── selene.toml
├── stylua.toml
├── default.project.json
└── src/
    ├── shared/                          → ReplicatedStorage.Shared
    │   ├── Config.luau
    │   ├── Rarities.luau
    │   ├── Fruits.luau
    │   ├── Zones.luau
    │   ├── Characters.luau
    │   ├── Upgrades.luau
    │   ├── Monetization.luau
    │   ├── Localization.luau
    │   ├── Remotes.luau
    │   ├── Formulas.luau
    │   └── Util/
    │       ├── Format.luau
    │       ├── WeightedRandom.luau
    │       └── Signal.luau
    │   └── Factories/
    │       ├── CharacterFactory.luau
    │       └── EggFactory.luau
    ├── server/                          → ServerScriptService.Server
    │   ├── Main.server.luau
    │   └── Services/
    │       ├── DataService.luau
    │       ├── MapService.luau
    │       ├── EggService.luau
    │       ├── ThrowService.luau
    │       ├── HatchService.luau
    │       ├── InventoryService.luau
    │       ├── IncomeService.luau
    │       ├── ShopService.luau
    │       ├── ZoneService.luau
    │       ├── RebirthService.luau
    │       ├── EventEggService.luau
    │       ├── MonetizationService.luau
    │       ├── LeaderboardService.luau
    │       ├── RateLimiter.luau
    │       └── DevCommands.luau
    └── client/                          → StarterPlayer.StarterPlayerScripts.Client
        ├── Main.client.luau
        ├── Controllers/
        │   ├── DataController.luau
        │   ├── ThrowController.luau
        │   ├── ProjectileController.luau
        │   ├── FollowerController.luau
        │   ├── ZoneGateController.luau
        │   ├── HatchAnimationController.luau
        │   ├── SoundController.luau
        │   └── NotificationController.luau
        └── UI/
            ├── Theme.luau
            ├── Components.luau
            ├── HUD.luau
            ├── FruitHotbar.luau
            ├── ShopWindow.luau
            ├── UpgradesWindow.luau
            ├── InventoryWindow.luau
            ├── IndexWindow.luau
            ├── RebirthWindow.luau
            ├── SettingsWindow.luau
            └── StoreWindow.luau
```

`default.project.json`
```json
{
  "name": "ThrowFruitsToHatchAnime",
  "tree": {
    "$className": "DataModel",
    "ReplicatedStorage": {
      "Shared": { "$path": "src/shared" }
    },
    "ServerScriptService": {
      "Server": { "$path": "src/server" }
    },
    "StarterPlayer": {
      "StarterPlayerScripts": {
        "Client": { "$path": "src/client" }
      }
    },
    "Workspace": {
      "$properties": { "FilteredStreamingEnabled": null }
    },
    "SoundService": {
      "$properties": { "RespectFilteringEnabled": true }
    }
  }
}
```
> Se alguma propriedade em `$properties` der erro no `rojo build`, remova-a. O objetivo é só mapear as pastas.

### Arquitetura
- **Services (servidor)** e **Controllers (cliente)** são ModuleScripts que exportam uma tabela com `Init()` e `Start()`.
- `Main.server.luau` e `Main.client.luau` fazem `require` de todos, chamam `Init()` em todos e depois `Start()` em todos.
- Comunicação entre services: `require` direto (sem framework).
- **O servidor é a autoridade de tudo**: moedas, frutas, acertos, chocagem, inventário. O cliente só pede e desenha.

---

## 4. Configuração central (`Config.luau`)

```lua
return {
	DevMode = game:GetService("RunService"):IsStudio(),
	MaxPlayers = 12,

	-- Arremesso
	BaseThrowRange = 60,          -- studs
	BaseThrowCooldown = 0.6,      -- segundos
	MinThrowCooldown = 0.15,
	ProjectileSpeed = 90,         -- studs/s (usado para calcular tempo de voo)
	HitTolerance = 4,             -- studs extras além do raio do ovo

	-- Ovos
	EggsPerZone = 6,
	EggRespawnSeconds = 5,
	MinContributionShare = 0.10,  -- 10% da comida total para ganhar uma rolagem

	-- Ovo de evento
	EventEggIntervalSeconds = 600,
	EventEggWarningSeconds = 30,
	EventEggBaseFeedPerPlayer = 4000,
	EventEggDurationSeconds = 180,
	EventEggLuckMultiplier = 3,
	EventEggTopGuaranteedCount = 3, -- top 3 garantem Épico ou melhor

	-- Economia
	IncomeTickSeconds = 1,
	SellMultiplierSeconds = 30,   -- vender = renda/s * 30
	AutoSellOnFullSeconds = 60,   -- inventário cheio: vende auto por renda/s * 60
	BaseTeamSlots = 3,
	BaseInventorySize = 50,
	IndexZoneBonus = 0.10,        -- +10% de renda por zona com índice completo
	RebirthIncomeBonus = 0.50,    -- +50% por rebirth

	-- Dados
	DataStoreName = "TFTHA_PlayerData_v1",
	LeaderboardStoreName = "TFTHA_Leaderboard_Hatches_v1",
	AutosaveSeconds = 60,

	-- Som (deixe "" para desativar; o SoundController ignora IDs vazios)
	Sounds = {
		Throw = "",
		Hit = "",
		Hatch = "",
		Legendary = "",
		Purchase = "",
		Error = "",
		Music = "",
	},
}
```

---

## 5. Raridades (`Rarities.luau`)

| Ordem | Id | PT-BR | EN | Peso base | Cor | Efeito |
|---|---|---|---|---|---|---|
| 1 | Common | Comum | Common | 60 | `#B0B0B0` | nenhum |
| 2 | Uncommon | Incomum | Uncommon | 25 | `#5CD65C` | nenhum |
| 3 | Rare | Raro | Rare | 10 | `#3FA9F5` | brilho leve |
| 4 | Epic | Épico | Epic | 4 | `#A64DFF` | partículas roxas |
| 5 | Legendary | Lendário | Legendary | 0.9 | `#FFB300` | aura dourada + anúncio no servidor |
| 6 | Mythic | Mítico | Mythic | 0.1 | `#FF3B6B` | aura arco-íris + anúncio + tremor de câmera |

**Fórmula de sorte** (`Formulas.rollWeights`):
- Para raridades de ordem ≥ 3: `peso = pesoBase * luck ^ (ordem - 2)`
- Para ordem 1 e 2: `peso = pesoBase`
- Depois normalizar. `luck` é o multiplicador total do jogador (ver seção 9).

---

## 6. Frutas (`Fruits.luau`)

A Maçã é infinita e gratuita. As outras são compradas na barraca (unidades) e **consumidas a cada arremesso**.

| Id | PT-BR | EN | Preço (moedas/unid.) | Comida por acerto | Sorte | Cor | Tamanho |
|---|---|---|---|---|---|---|---|
| apple | Maçã | Apple | 0 (infinita) | 1 | 1.0 | `#E53935` | 1.0 |
| banana | Banana | Banana | 2 | 3 | 1.0 | `#FDD835` | 1.0 |
| grape | Uva | Grape | 8 | 8 | 1.1 | `#7B1FA2` | 0.8 |
| watermelon | Melancia | Watermelon | 30 | 25 | 1.2 | `#43A047` | 1.6 |
| dragonfruit | Pitaia | Dragon Fruit | 120 | 80 | 1.4 | `#EC407A` | 1.2 |
| golden_apple | Maçã Dourada | Golden Apple | 500 | 250 | 2.0 | `#FFC107` | 1.1 |
| star_fruit | Carambola Estelar | Star Fruit | 2.500 | 1.000 | 3.0 | `#FFF176` | 1.2 |
| cosmic_fruit | Fruta Cósmica | Cosmic Fruit | 15.000 | 5.000 | 5.0 | `#311B92` (com partículas) | 1.4 |

- Compras em pacotes de **1, 10 e 100** unidades.
- Fruta visual: `Part` esférica (`Shape = Ball`), cor e tamanho da tabela, `Material = SmoothPlastic` (Cósmica e Dourada com `Neon` e `ParticleEmitter`).
- Se o jogador ficar sem unidades da fruta selecionada, o jogo volta automaticamente para a Maçã e mostra uma notificação.

---

## 7. Zonas e ovos (`Zones.luau`)

Zonas em linha reta a partir da praça central (spawn). Cada zona é separada da anterior por um **portão** com preço.

| Ordem | Id | PT-BR | EN | Custo para liberar | Comida para chocar | Tema de cor | Ovo |
|---|---|---|---|---|---|---|---|
| 1 | sakura | Vila Sakura | Sakura Village | 0 | 20 | rosa / madeira | Ovo Sakura (rosa, manchas brancas) |
| 2 | bamboo | Floresta de Bambu | Bamboo Forest | 1.000 | 150 | verde | Ovo de Jade (verde, listras) |
| 3 | volcano | Vulcão Ninja | Ninja Volcano | 25.000 | 1.500 | vermelho / preto | Ovo de Brasa (vermelho, rachaduras neon laranja) |
| 4 | neon | Cidade Neon | Neon City | 500.000 | 15.000 | roxo / ciano | Ovo Holográfico (ciano neon) |

Ovo de evento (praça central): **Ovo Celestial** (branco + dourado, enorme).

### Comportamento dos ovos
- Cada zona tem `EggsPerZone` ovos em pontos de spawn aleatórios dentro da zona.
- Ovo = `Model` gerado por `EggFactory`: uma `Part` com `SpecialMesh` tipo `Sphere` esticada no eixo Y (escala 1 : 1.3 : 1, tamanho ~8 studs), cor da zona, manchas decorativas (pequenas partes soldadas), `BillboardGui` com nome e **barra de progresso** (`FeedCurrent / FeedRequired`).
- Atributos no modelo: `EggId`, `ZoneId`, `FeedRequired`, `FeedCurrent`, `IsEvent`.
- O servidor guarda as contribuições: `contributions[player] = { feed: number, luckWeighted: number }` (`luckWeighted += feed * fruitLuck`).
- Quando `FeedCurrent >= FeedRequired`:
  1. O ovo treme (tween), explode em partículas e some.
  2. Cada jogador com `feed / FeedRequired >= MinContributionShare` **ganha uma rolagem**. O maior contribuidor sempre ganha, mesmo abaixo de 10%.
  3. A sorte da fruta usada na rolagem é a média ponderada: `luckWeighted / feed`.
  4. Novo ovo nasce após `EggRespawnSeconds` em um ponto livre da mesma zona.
- Jogadores só podem alimentar ovos de zonas que **já liberaram** (checagem no servidor).

---

## 8. Personagens (`Characters.luau`)

Todos originais. Renda em moedas por segundo quando equipado.

### Vila Sakura (zona 1)
| Id | Nome | Raridade | Renda/s | Cores (primária / cabelo) |
|---|---|---|---|---|
| sakura_hana | Hana Aprendiz | Comum | 1 | rosa claro / castanho |
| sakura_taro | Taro Corredor | Incomum | 2 | azul / preto |
| sakura_yumi | Yumi Arqueira | Raro | 5 | verde / ruivo |
| sakura_riku | Riku Lâmina-Vento | Épico | 12 | branco / prata |
| sakura_sora | Sora, Guardiã do Templo | Lendário | 40 | vermelho / branco |
| sakura_kitsune | Kitsune Ancestral | Mítico | 150 | laranja / dourado (orelhas e 3 caudas) |

### Floresta de Bambu (zona 2) — renda ×10
| Id | Nome | Raridade | Renda/s |
|---|---|---|---|
| bamboo_panda | Panda Monge | Comum | 10 |
| bamboo_kaito | Kaito Ninja Verde | Incomum | 20 |
| bamboo_mei | Mei, Mestra do Bastão | Raro | 50 |
| bamboo_ren | Ren Sombra Silenciosa | Épico | 120 |
| bamboo_dragon | Dragão de Jade | Lendário | 400 |
| bamboo_spirit | Espírito da Floresta | Mítico | 1.500 |

### Vulcão Ninja (zona 3) — renda ×100
| Id | Nome | Raridade | Renda/s |
|---|---|---|---|
| volcano_goro | Goro Ferreiro | Comum | 100 |
| volcano_akane | Akane Punho de Brasa | Incomum | 200 |
| volcano_daichi | Daichi, Samurai de Obsidiana | Raro | 500 |
| volcano_hikari | Hikari Feiticeira de Lava | Épico | 1.200 |
| volcano_oni | Oni, Rei das Cinzas | Lendário | 4.000 |
| volcano_phoenix | Fênix Carmesim | Mítico | 15.000 |

### Cidade Neon (zona 4) — renda ×1000
| Id | Nome | Raridade | Renda/s |
|---|---|---|---|
| neon_jun | Jun Hacker | Comum | 1.000 |
| neon_nova | Nova Patinadora | Incomum | 2.000 |
| neon_zero | Zero Ciborgue | Raro | 5.000 |
| neon_aiko | Aiko, Idol Holográfica | Épico | 12.000 |
| neon_mecha | Mecha Kaiju | Lendário | 40.000 |
| neon_goddess | Deusa Digital | Mítico | 150.000 |

### Ovo Celestial (evento) — só raridades altas
| Id | Nome | Raridade | Renda/s |
|---|---|---|---|
| event_tenshi | Tenshi do Festival | Raro | 3.000 |
| event_lantern | Guardião das Lanternas | Épico | 8.000 |
| event_thunder | Senhor do Trovão | Lendário | 30.000 |
| event_moon | Imperador Lunar | Mítico | 200.000 |

> Pool do evento: só Raro, Épico, Lendário e Mítico, com os mesmos pesos base renormalizados. A renda do evento escala com a maior zona liberada pelo jogador: `renda * 10^(maiorZona - 1) / 1000`, mínimo da tabela ÷ 100. (Implementar em `Formulas.eventIncome`.)

### Visual (`CharacterFactory.luau`)
Gerado por código, estilo "chibi":
- Cabeça grande (`Ball` 2.2), corpo pequeno (bloco 1.4×1.6×0.8), braços e pernas (blocos finos), olhos (duas partes pretas pequenas `Neon` com brilho branco), **cabelo espetado** (3–5 cunhas `WedgePart` na cor do cabelo).
- Detalhes por personagem via campo `accessory` na tabela: `"ears"`, `"tails"`, `"horns"`, `"wings"`, `"visor"`, `"staff"`, `"sword"`, `"bow"`, `"none"`. Cada um é um conjunto simples de partes.
- Animais (Panda, Dragão, Fênix, Kitsune, Mecha) usam o campo `body = "beast"`: corpo horizontal, 4 patas, focinho.
- Raridade ≥ Raro: `PointLight` na cor da raridade. ≥ Épico: `ParticleEmitter`. ≥ Lendário: `Highlight` com contorno na cor da raridade.
- `BillboardGui` acima com nome (cor da raridade).
- Tudo soldado com `WeldConstraint` a uma `PrimaryPart` invisível, `Anchored = false`, `CanCollide = false`, `Massless = true`.
- Retorna um `Model` pronto. Usado no **cliente** (seguidores, animação de chocagem, índice com `ViewportFrame`).

---

## 9. Upgrades (`Upgrades.luau`)

Custo: `floor(custoBase * crescimento ^ nível)`.

| Id | PT-BR | Efeito por nível | Nível máx. | Custo base | Crescimento |
|---|---|---|---|---|---|
| ArmStrength | Força do Braço | +10 studs de alcance | 20 | 50 | 1.6 |
| ThrowSpeed | Arremesso Rápido | −0,025 s de recarga (mín. 0,15) | 18 | 75 | 1.65 |
| Luck | Sorte | +5% de sorte | 30 | 200 | 1.7 |
| TeamSlots | Vagas na Equipe | +1 vaga (base 3) | 3 | 1.000 | 4 |
| Backpack | Mochila | +25 de inventário (base 50) | 10 | 500 | 2 |

### Multiplicador total de sorte
`luck = sorteFrutaMédia * (1 + 0.05 * nívelLuck) * (passe 2x Sorte ? 2 : 1) * (ovo de evento ? 3 : 1)`

### Multiplicador total de renda
`renda = somaRendaEquipados * (1 + 0.5 * rebirths) * (1 + 0.10 * zonasComÍndiceCompleto) * (passe 2x Moedas ? 2 : 1)`

---

## 10. Rebirth

- Custo: `1.000.000 * 3 ^ rebirths`.
- Reseta: moedas, frutas compradas, upgrades `ArmStrength`, `ThrowSpeed`, `Luck`, e zonas (volta só Sakura).
- **Mantém**: personagens, equipe, índice, `TeamSlots`, `Backpack`, passes, contadores.
- Bônus: +50% de renda permanente por rebirth.
- Janela de rebirth mostra custo, o que reseta, o que mantém e o bônus atual → novo.

---

## 11. Ovo de evento (Ovo Celestial)

- A cada `EventEggIntervalSeconds`, anúncio global 30 s antes: “🌟 Ovo Celestial aparecendo na praça em 30s!”.
- Nasce na praça central, tamanho 3× o normal. Comida necessária: `EventEggBaseFeedPerPlayer * max(1, jogadoresNoServidor)`.
- Qualquer jogador alimenta (não precisa de zona liberada).
- Ao chocar:
  - Top 3 contribuidores: rolagem **garantida Épico ou melhor** (pool do evento sem Raro).
  - Todos com ≥ 1% de contribuição: 1 rolagem normal no pool do evento com sorte ×3.
- Se não chocar em `EventEggDurationSeconds`, ele “voa embora” (tween para cima) e ninguém ganha.
- Ranking ao vivo de contribuição na `BillboardGui` do ovo (top 3).

---

## 12. Arremesso (o coração do jogo)

### Cliente (`ThrowController`)
- **PC**: clique esquerdo arremessa na direção do mouse (`Mouse.Hit` / raycast da câmera).
- **Mobile**: botão grande de arremesso (`ContextActionService` com `createTouchButton = true`, ou botão próprio no canto inferior direito). Mira = centro da tela; se houver ovo dentro do alcance num cone de 25° da direção da câmera, **mira automaticamente** nele.
- **Console**: `ButtonR2` arremessa, mesma mira assistida do mobile.
- Respeita a recarga localmente (feedback imediato) e envia `ThrowFruit:FireServer(fruitId, targetPosition, eggId?)`.
- Desenha o projétil **localmente na hora** (arco parabólico com tween/`RunService.RenderStepped`, sem física) para zero atraso.
- Passe **Arremesso Automático**: liga/desliga no HUD; quando ligado, arremessa sozinho no ovo mais próximo dentro do alcance a cada recarga.

### Servidor (`ThrowService`)
Validações em ordem (se falhar, ignora em silêncio, exceto “sem fruta”):
1. Rate limit (máx. 1 arremesso por `cooldown * 0.8`).
2. Fruta existe e o jogador tem unidades (ou é `apple`).
3. Personagem vivo, `HumanoidRootPart` existe.
4. Distância do jogador até o alvo ≤ alcance + 10 (tolerância de lag).
5. Se `eggId` foi enviado: ovo existe, está ativo, zona liberada (ou é evento), e `targetPosition` está dentro de `raioDoOvo + HitTolerance` do centro.
6. Consome 1 unidade da fruta.
7. Dispara `FruitThrown:FireAllClients(player, fruitId, origem, alvo)` para os **outros** clientes desenharem o projétil (o próprio cliente ignora o seu).
8. Após `tempoDeVoo = distância / ProjectileSpeed`, aplica a comida no ovo via `EggService:Feed(egg, player, feed, luck)` (se o ovo ainda existir).

Se não acertou ovo nenhum, a fruta cai no chão (só visual, some em 2 s).

---

## 13. Equipe e seguidores

- Jogador equipa até `vagas` personagens. Equipados geram renda e **seguem o jogador**.
- O servidor guarda a equipe e publica no atributo do jogador `EquippedIds` (string JSON com os ids dos personagens).
- `FollowerController` (cliente) desenha os seguidores de **todos** os jogadores: cria os modelos via `CharacterFactory`, posiciona em semicírculo atrás do dono, com leve flutuação (seno) e `CFrame:Lerp` a cada frame. Escuta `GetAttributeChangedSignal("EquippedIds")`.
- Botão **“Equipar melhores”** no inventário: equipa automaticamente os de maior renda.

---

## 14. Inventário, venda e índice

- Cada personagem chocado vira uma entrada `{ uid = HttpService:GenerateGUID(false), id = "sakura_hana", locked = false }`.
- Inventário cheio: o personagem chocado é **vendido automaticamente** (`renda * AutoSellOnFullSeconds`) com notificação.
- Ações: Equipar, Desequipar, Vender (`renda * SellMultiplierSeconds`), Travar (impede vender), **Vender todos os Comuns/Incomuns não travados** (com confirmação).
- Ordenação: raridade → renda.
- **Índice**: grade por zona com todos os personagens; os não descobertos aparecem como silhueta preta e “???”. Barra de progresso por zona. Zona completa = +10% renda (mostrar o bônus).

---

## 15. Dados (`DataService`)

### Esquema
```lua
{
	Version = 1,
	Coins = 0,
	TotalHatches = 0,
	Rebirths = 0,
	Fruits = { banana = 0, grape = 0, watermelon = 0, dragonfruit = 0, golden_apple = 0, star_fruit = 0, cosmic_fruit = 0 },
	SelectedFruit = "apple",
	Upgrades = { ArmStrength = 0, ThrowSpeed = 0, Luck = 0, TeamSlots = 0, Backpack = 0 },
	UnlockedZones = { sakura = true },
	Inventory = {},          -- lista de { uid, id, locked }
	Equipped = {},           -- lista de uids
	Index = {},              -- { [characterId] = true }
	Settings = { Music = true, SFX = true, Language = "auto", AutoThrow = false },
	ProcessedReceipts = {},  -- { [purchaseId] = true }, manter só os últimos 50
	FirstJoin = 0,
}
```

### Regras
- `DataStoreService:GetDataStore(Config.DataStoreName)`, chave `"Player_" .. userId`.
- Carregar com até 5 tentativas (`pcall`, espera exponencial 1, 2, 4, 8 s). Se falhar tudo: **kick** com mensagem amigável (nunca deixar jogar com dados vazios que sobrescreveriam os reais).
- **Reconciliar** com o template (preencher campos faltando) e migrar por `Version`.
- **Trava de sessão simples**: salvar `SessionLock = { jobId, time }` no próprio registro via `UpdateAsync`; se outra sessão ativa tiver travado há menos de 5 min, tentar de novo até 3 vezes e então assumir.
- Autosave a cada `AutosaveSeconds`, ao sair (`PlayerRemoving`) e em `game:BindToClose` (salvar todos em paralelo com `task.spawn` e esperar).
- Sempre `UpdateAsync`, nunca `SetAsync`.
- **Studio sem API Services**: se a primeira chamada der erro de acesso, usar armazenamento em memória e avisar no Output: `[DataService] DataStore indisponível no Studio — usando dados temporários`.
- `leaderstats`: `Moedas` (formatado curto), `Chocados`, `Rebirths`.
- Toda mudança de dado envia ao cliente `DataUpdated:FireClient(player, caminho, valor)`; no join envia o objeto inteiro. O `DataController` mantém uma cópia local e expõe `Get(caminho)` e `OnChanged(caminho, callback)`.

---

## 16. Remotes (`Remotes.luau`)

O módulo cria (servidor) ou espera (cliente) a pasta `ReplicatedStorage.Remotes` e retorna as referências.

**RemoteEvents**
| Nome | Direção | Payload |
|---|---|---|
| ThrowFruit | C→S | fruitId, targetPosition, eggId? |
| FruitThrown | S→C (todos) | player, fruitId, origin, target |
| HatchResult | S→C | { characterId, uid, rarity, isNew, autoSold, eggZoneId } |
| DataUpdated | S→C | path, value (ou dados completos no join) |
| Notify | S→C | { key, args, kind = "info"/"success"/"error"/"rare" } |
| ServerAnnounce | S→C (todos) | { key, args, rarity? } |

**RemoteFunctions** (todas retornam `{ ok: boolean, err: string? }`)
| Nome | Args |
|---|---|
| BuyFruit | fruitId, amount (1/10/100) |
| SelectFruit | fruitId |
| BuyUpgrade | upgradeId |
| UnlockZone | zoneId |
| Equip | uid |
| Unequip | uid |
| EquipBest | — |
| Sell | uid |
| SellBulk | maxRarityOrder (2 = Comum+Incomum) |
| ToggleLock | uid |
| Rebirth | — |
| SetSetting | key, value |

- Todas passam pelo `RateLimiter` (por jogador, por remote: máx. 10 chamadas/s; `ThrowFruit` tem regra própria).
- **Validar tipo de todo argumento** (`typeof`) no servidor. Nunca confiar em números vindos do cliente.

---

## 17. Monetização (`Monetization.luau`)

IDs ficam em `0` até o jogo ser publicado. **Com ID 0**: o botão aparece no Studio (DevMode) e simula a compra; fora do Studio, o item é escondido.

### Game Passes
| Id interno | PT-BR | Preço sugerido (R$) | Efeito |
|---|---|---|---|
| DoubleLuck | 2x Sorte | 199 | sorte ×2 |
| DoubleCoins | 2x Moedas | 249 | renda ×2 |
| AutoThrow | Arremesso Automático | 149 | libera o botão de auto-arremesso |
| ExtraSlots | +3 Vagas na Equipe | 299 | +3 vagas |
| BigBackpack | Mochila Gigante | 99 | +100 de inventário |

### Developer Products
| Id interno | PT-BR | Preço sugerido (R$) | Efeito |
|---|---|---|---|
| CoinsSmall | Saco de Moedas | 25 | moedas = maior renda/s atual × 600 (mín. 500) |
| CoinsBig | Baú de Moedas | 99 | moedas = maior renda/s atual × 3.600 (mín. 5.000) |
| GoldenApples10 | 10 Maçãs Douradas | 49 | +10 golden_apple |
| CosmicFruits5 | 5 Frutas Cósmicas | 199 | +5 cosmic_fruit |

- `MarketplaceService.ProcessReceipt`: idempotente via `ProcessedReceipts`; só retornar `PurchaseGranted` **depois** de salvar o dado com sucesso.
- Passes checados no join (`UserOwnsGamePassAsync` com `pcall`) e em `PromptGamePassPurchaseFinished`.

---

## 18. Mapa (`MapService`)

Gerado por código no `Start()` se `Workspace.Map` não existir. Estilo cartoon, cores vivas, `Material = SmoothPlastic` / `Grass` / `Neon` para detalhes.

- **Praça central** (spawn): plataforma circular 80 studs, `SpawnLocation` no meio, barraca de frutas (balcão + toldo listrado + placa “🍎 FRUTAS”), com `ProximityPrompt` “Comprar frutas” que abre a `ShopWindow`. Pedestal do Ovo Celestial. Placar global (seção 19).
- **Zonas**: retângulos de 160 × 160 studs enfileirados no eixo +Z a partir da praça, com caminho de 20 studs entre eles.
  - Sakura: chão rosa claro, árvores de cerejeira (tronco + copa de bolas rosas), torii vermelho na entrada, lanternas.
  - Bambu: chão verde, aglomerados de cilindros verdes finos e altos, pedras.
  - Vulcão: chão preto/cinza, rios de `Neon` laranja, cone de vulcão ao fundo com partículas de fumaça.
  - Neon: chão escuro, prédios (blocos) com faixas `Neon` ciano e rosa, postes.
- **Portões**: parede `Neon` semitransparente bloqueando a entrada de cada zona (exceto Sakura), placa com nome da zona e preço, `ProximityPrompt` “Liberar por X moedas”. `CanCollide = true` no servidor; o `ZoneGateController` no cliente deixa `CanCollide = false` e `Transparency = 1` localmente nos portões já liberados (o personagem tem posse de rede no cliente, então funciona).
- Pontos de spawn de ovos: 10 `Attachment`s ou partes invisíveis por zona, espalhados.
- Iluminação: `Lighting.ClockTime = 14`, `Atmosphere` leve, `Bloom` e `ColorCorrection` leves para dar “cara de anime”.
- Paredes invisíveis nas bordas do mapa.

---

## 19. Placar global (`LeaderboardService`)

- `OrderedDataStore` com total de ovos chocados.
- Atualiza a cada 120 s: grava o valor de cada jogador presente e lê o top 10.
- Exibe num painel (`SurfaceGui`) na praça: posição, foto (`Players:GetUserThumbnailAsync` no cliente ou nome apenas), nome e valor formatado.
- Tudo com `pcall`; se falhar, mostra “Carregando…”.

---

## 20. Interface

Toda criada por código em `PlayerGui`. Use **escala** (`UDim2.fromScale`), `UIAspectRatioConstraint`, `UICorner`, `UIStroke`, `UIPadding`, `UIListLayout`/`UIGridLayout`. Testar mentalmente em 16:9 e em celular (tela estreita).

### `Theme.luau`
- Fonte: `Enum.Font.FredokaOne` (títulos) e `Enum.Font.GothamBold` (texto).
- Cores: fundo de janela `#1E1B2E` com 10% de transparência, destaque `#FF6FB5` (rosa), secundário `#6FD3FF` (ciano), sucesso `#5CD65C`, erro `#FF4D4D`, moedas `#FFD54F`.
- Botões grandes e arredondados, com contorno grosso escuro (`UIStroke` 3 px) — estilo de simulator do Roblox.
- Animação de clique: tween de escala 1 → 0.92 → 1.

### `Components.luau`
Funções: `Window(title)`, `Button(text, color, onClick)`, `IconButton(emoji, label)`, `ProgressBar()`, `Card()`, `ConfirmDialog(text, onYes)`, `Tooltip`.

### Telas
- **HUD**
  - Topo esquerdo: moedas (ícone 🪙 + número curto animado ao mudar), renda/s abaixo.
  - Esquerda (coluna de botões grandes): 🎒 Inventário, ⬆️ Upgrades, 📖 Índice, 🔄 Rebirth, 🛒 Loja (Robux), ⚙️ Config.
  - Embaixo: `FruitHotbar`.
  - Direita inferior: botão de arremesso (mobile/console) e botão Auto (se tiver o passe).
  - Topo central: banner de evento (contagem regressiva do Ovo Celestial).
- **FruitHotbar**: um slot por fruta com cor, nome curto e quantidade (∞ na maçã); frutas com 0 ficam acinzentadas; slot selecionado com contorno destacado. Teclas 1–8 no PC.
- **ShopWindow** (barraca): lista de frutas com preço, comida, sorte e botões ×1, ×10, ×100.
- **UpgradesWindow**: cada upgrade com nível atual/máx., efeito atual → próximo, custo, botão Comprar.
- **InventoryWindow**: grade de cards (cor da raridade, nome, renda/s, ícone de cadeado, marca de equipado); topo com contador `x/capacidade`, equipe `x/vagas`, botões “Equipar melhores” e “Vender Comuns/Incomuns”. Clicar no card abre painel lateral com `ViewportFrame` girando o modelo e as ações.
- **IndexWindow**: abas por zona + evento, grade com `ViewportFrame` (ou silhueta), progresso e bônus.
- **RebirthWindow**: conforme seção 10.
- **SettingsWindow**: música on/off, efeitos on/off, idioma (Auto / Português / English).
- **StoreWindow**: passes e produtos com preço em Robux (via `GetProductInfo` com `pcall`).
- Apenas uma janela aberta por vez; `Esc`/botão X fecha. Abrir/fechar com tween de escala + fade.

### Animação de chocagem (`HatchAnimationController`)
1. Escurece a tela (frame preto 50%).
2. Ovo da zona aparece no centro num `ViewportFrame`, treme 3 vezes cada vez mais forte (1,5 s total).
3. Flash branco, o ovo some.
4. O personagem aparece girando, com raios de luz atrás na cor da raridade, nome, raridade e renda/s; selo **“NOVO!”** se `isNew`; selo “Vendido automaticamente (+X)” se `autoSold`.
5. Lendário/Mítico: tremor de câmera e confete.
6. Some sozinho em 2,5 s ou ao tocar. Vários resultados em sequência entram numa fila.
- Opção nas configurações futuramente: “pular animação” (não obrigatório na v1).

### Notificações (`NotificationController`)
- Toasts empilhados no canto superior direito, 3 s, cor por `kind`.
- `ServerAnnounce` de Lendário/Mítico: banner grande no topo para todos: “✨ Thiago chocou **Kitsune Ancestral** (Mítico)!”.

---

## 21. Localização (`Localization.luau`)

- Tabela `{ ["pt-br"] = {...}, ["en-us"] = {...} }` com chaves para **todos** os textos visíveis (UI, notificações, nomes de zonas, frutas, raridades, upgrades). Nomes de personagens podem ser iguais nos dois idiomas.
- Função `T(key, args?)` com interpolação `{1}`, `{2}`.
- Idioma: `Settings.Language`; se `"auto"`, usar `LocalizationService.RobloxLocaleId` (começa com `"pt"` → pt-br, senão en-us).
- Trocar o idioma nas configurações atualiza a UI sem precisar reentrar (reconstruir as janelas).

---

## 22. Formatação (`Util/Format.luau`)

- `short(n)`: 950 → `950`, 1.500 → `1.5K`, 2.300.000 → `2.3M`, depois `B`, `T`, `Qa`, `Qi`.
- `time(s)`: `1:05`, `10:00`.
- `percent(x)`: `12.5%`.

---

## 23. Comandos de desenvolvedor (`DevCommands`)

Só ativos quando `Config.DevMode` é `true`. Implementar com `TextChatService` (`TextChatCommand`):
- `/coins <n>` — define moedas.
- `/fruit <id> <n>` — dá frutas.
- `/unlockall` — libera todas as zonas.
- `/hatch <characterId>` — choca um personagem direto (testa a animação).
- `/event` — força o Ovo Celestial agora.
- `/reset` — reseta os dados do jogador.

---

## 24. Ordem de implementação

1. Toolchain e `default.project.json`; `rojo build` funcionando com scripts vazios.
2. `shared/`: Config, Rarities, Fruits, Zones, Characters, Upgrades, Monetization, Formulas, Util, Localization, Remotes.
3. `DataService` + `leaderstats` + `DataController`.
4. `MapService` (praça, zonas, portões, barraca, pontos de spawn).
5. `EggFactory` + `EggService` (spawn, barra de progresso, feed, chocagem, respawn).
6. `ThrowService` + `ThrowController` + `ProjectileController`.
7. `HatchService` + `InventoryService` + `HatchAnimationController`.
8. `CharacterFactory` + `FollowerController`.
9. `IncomeService`.
10. `ShopService`, `ZoneService`, `ZoneGateController`, upgrades.
11. UI completa (Theme, Components, HUD, Hotbar, janelas).
12. `RebirthService`, Índice e bônus.
13. `EventEggService` + anúncios.
14. `MonetizationService` + `StoreWindow`.
15. `LeaderboardService`.
16. `SoundController`, `NotificationController`, `DevCommands`, localização final.
17. Revisão: `selene src`, `stylua src`, `rojo build`, conferir critérios de aceitação.

---

## 25. Critérios de aceitação

- [ ] `rojo build default.project.json -o build.rbxlx` roda sem erro e `selene src` sem erros.
- [ ] Ao dar Play no Studio, o mapa é gerado, o jogador nasce na praça e o HUD aparece.
- [ ] Clicar (PC) ou tocar no botão (emulador mobile do Studio) arremessa uma maçã com arco visível.
- [ ] Acertar um ovo da Vila Sakura enche a barra; com 20 de comida ele choca e mostra a animação.
- [ ] O personagem entra no inventário, aparece no Índice e pode ser equipado; equipado, segue o jogador e as moedas sobem a cada segundo.
- [ ] Comprar Bananas na barraca debita moedas, a hotbar mostra a quantidade e cada arremesso consome uma.
- [ ] Não é possível alimentar ovos de zona bloqueada; liberar a zona pelo portão funciona e o portão some só para quem liberou.
- [ ] Upgrades mudam alcance, recarga e sorte de fato.
- [ ] Com dois jogadores (Studio → Test → 2 Players), ambos alimentam o mesmo ovo e cada um com ≥ 10% recebe uma rolagem; cada um vê os projéteis e seguidores do outro.
- [ ] `/event` cria o Ovo Celestial; ao chocar, top 3 recebem Épico ou melhor.
- [ ] Rebirth reseta o que deve, mantém o que deve e aumenta a renda.
- [ ] Sair e voltar mantém os dados (com API Services ativado) ou mostra o aviso de dados temporários (sem API).
- [ ] Inventário cheio vende automaticamente com notificação.
- [ ] Trocar idioma nas configurações muda todos os textos.
- [ ] Nenhum erro vermelho no Output durante 5 minutos de jogo normal.
- [ ] Nenhum valor de moeda, comida ou raridade é decidido pelo cliente.

---

## 26. Como rodar

1. Instale o **Roblox Studio** e o **plugin do Rojo** (Studio → Plugins → procurar “Rojo”, ou `rojo plugin install`).
2. Instale o Rokit e as ferramentas:
   ```bash
   rokit install
   ```
3. Na pasta do projeto:
   ```bash
   rojo serve
   ```
4. No Studio, abra um **Baseplate** novo → aba Plugins → Rojo → **Connect**.
5. Apague a `Baseplate` padrão do Workspace (o mapa é gerado por código).
6. Para salvar dados de verdade no Studio: publique o jogo (File → Publish to Roblox) e ative **Game Settings → Security → Enable Studio Access to API Services**.
7. Dê **Play**. Use os comandos da seção 23 para testar rápido.

---

## 27. Ideias para versões futuras (não implementar na v1)

- Fruta podre: arremessar em outros jogadores derruba a fruta da mão deles por 2 s.
- Roubar ovo quase chocado de outro jogador.
- Fusão: 5 personagens iguais viram uma versão “Dourada” com renda ×5.
- Trocas entre jogadores.
- Missões diárias e recompensa por login.
- Novas zonas a cada atualização semanal (Ilha das Nuvens, Castelo Shogun, Estação Espacial).
