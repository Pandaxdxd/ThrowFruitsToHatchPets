# Throw Fruits to Hatch Pets 🎣🥚🐾

Jogo para Roblox de **pesca de ovos**. O jogador vai até uma doca, lança uma fruta como isca num mar
gigante e fisga ovos que boiam na água. Cada ovo capturado choca um **animal original em pixel art 3D
(voxel)**, que vai para o cercado do jogador e gera moedas. Com as moedas ele compra varas mais fortes
para lançar mais longe, iscas melhores para ter mais sorte e upgrades. Quanto mais longe a isca cai, mais
raros e rendosos são os animais.

Todo o mapa, os ovos e a interface são gerados por código (Rojo + Luau, sem pacotes externos). Os
animais são modelos voxel feitos no Blender.

---

## Como se joga

1. **Vá até uma doca** na praia (há 6 docas numeradas).
2. **Lance a isca**: um medidor de força sobe e desce de 0 a 20. Clique (ou toque no botão 🎣) para
   lançar. Quanto mais alto o medidor, mais longe a isca vai e mais sorte o lançamento tem (até 3× no 20).
   Dá para mirar até 35° para cada lado.
3. **Espere a mordida**: depois de 1,2 a 3 segundos um ovo morde a isca.
4. **Puxe**: no minigame, segure para a zona verde subir e solte para ela descer. Mantenha o ovo dentro da
   zona até a barra de captura encher.
5. **O ovo choca na hora**: o animal entra no inventário e, se houver vaga, vai para o seu cercado gerar
   moedas por segundo.

### Fases do mar

Não há portões: o mar é dividido em faixas de distância a partir das docas. Para pescar numa fase, a
**força** da sua vara precisa alcançar o começo dela. Cada fase tem um portal de tijolos com o nome e a
força necessária, e o HUD mostra quanto falta para a próxima.

| # | Fase | Força necessária | Renda dos animais |
|---|---|---|---|
| 1 | Bosque das Cerejeiras | 0 | ×1 |
| 2 | Floresta de Bambu | 110 | ×10 |
| 3 | Ilha do Vulcão | 230 | ×100 |
| 4 | Cidade Neon | 380 | ×1.000 |
| 5 | Recife de Coral | 560 | ×10⁴ |
| 6 | Geleira Ártica | 760 | ×10⁵ |
| 7 | Oásis do Deserto | 980 | ×10⁶ |
| 8 | Pântano Assombrado | 1.220 | ×10⁷ |
| 9 | Floresta de Cogumelos | 1.480 | ×10⁸ |
| 10 | Ilha dos Doces | 1.760 | ×10⁹ |
| 11 | Reino das Nuvens | 2.060 | ×10¹⁰ |
| 12 | Abismo Profundo | 2.380 | ×10¹¹ |
| 13 | Caverna de Cristal | 2.720 | ×10¹² |
| 14 | Mar Galáctico | 3.080 | ×10¹³ |

Cada fase tem seu próprio ovo, um conjunto de animais (do Comum ao Mítico), duas ilhas temáticas com
vilinha e um minigame um pouco mais difícil que a anterior.

### Varas (força)

A força é a distância máxima, em studs, que a isca alcança com o medidor no 20. Cada vara também pode
ser melhorada (+5% de força por nível).

| Vara | Força | Preço |
|---|---|---|
| Vara de Bambu | 100 | grátis |
| Vara de Fibra | 165 | 2.500 |
| Vara de Carbono | 260 | 35 mil |
| Vara Dourada | 370 | 450 mil |
| Vara Neon | 480 | 6 milhões |
| Vara Celestial | 600 | 80 milhões |
| Vara de Coral | 900 | 1 bilhão |
| Vara Glacial | 1.150 | 15 bilhões |
| Vara Solar | 1.450 | 200 bilhões |
| Vara Fantasma | 1.750 | 3 trilhões |
| Vara de Esporos | 2.100 | 40 trilhões |
| Vara Açucarada | 2.450 | 600 trilhões |
| Vara da Tempestade | 2.800 | 9 quatrilhões |
| Vara Abissal | 3.150 | 130 quatrilhões |
| Vara Prisma | 3.450 | 2 quintilhões |
| Vara Galáctica | 3.700 | 30 quintilhões |

### Iscas (frutas)

Cada isca é comprada **uma vez** na barraca e fica para sempre. A sorte aumenta a chance de raridades
altas; a facilidade deixa a zona verde maior e o ovo mais calmo no minigame.

| Isca | Preço | Sorte | Facilidade |
|---|---|---|---|
| Maçã | grátis | 1,0 | 0 |
| Banana | 150 | 1,0 | 0,05 |
| Uva | 1.200 | 1,1 | 0,10 |
| Melancia | 8.000 | 1,2 | 0,15 |
| Pitaia | 50 mil | 1,4 | 0,20 |
| Maçã Dourada | 300 mil | 2,0 | 0,30 |
| Carambola Estelar | 2 milhões | 3,0 | 0,40 |
| Fruta Cósmica | 15 milhões | 5,0 | 0,55 |

### Upgrades

| Upgrade | Efeito por nível | Nível máx. | Reseta no rebirth |
|---|---|---|---|
| Sorte | +5% de sorte | 30 | sim |
| Vagas no Cercado | +1 vaga (começa com 5) | 45 | não |
| Pesca Rápida | +4% na velocidade da barra de captura | 50 | não |
| Zona de Captura | +2% no tamanho da zona verde | 50 | não |
| Mochila | +25 de inventário (começa com 50) | 10 | não |

Custo de cada nível: `custoBase × crescimento ^ nível` (valores em `src/shared/Upgrades.luau`).

### Animais, raridades e cercado

- Raridades: **Comum, Incomum, Raro, Épico, Lendário e Mítico**. Lendário e Mítico são anunciados para o
  servidor inteiro.
- Os animais equipados ficam passeando no **cercado** do jogador (12 cercados na ilha inicial) e geram
  moedas por segundo.
- Inventário cheio: o animal chocado é vendido automaticamente.
- **Índice**: completar todos os animais de uma fase dá +10% de renda.

### Rebirth

Custa `1.000.000 × 3 ^ rebirths`. Reseta moedas, iscas, varas e o upgrade de Sorte; mantém animais,
índice e os outros upgrades. Cada rebirth dá +50% de renda permanente.

### Monetização

IDs ficam em `0` até o jogo ser publicado (no Studio a compra é simulada).

- **Passes**: 2x Sorte, 2x Moedas, Pesca Automática, +3 Vagas no Cercado, Mochila Gigante.
- **Produtos**: Saco de Moedas, Baú de Moedas, Isca Maçã Dourada, Isca Fruta Cósmica.

---

## O mapa

Gerado por `MapService` em estilo **LEGO / voxel**: peças com pinos, cores fortes.

- **Ilha inicial**: praça com a barraca de iscas, a loja de varas e o placar global; 12 cercados; bosques
  de pinheiros, árvores e arbustos voxel; muralha de tijolos creme com torres e bandeiras.
- **Praia e docas**: 6 docas para pescar.
- **Mar**: água do Terrain com o fundo mudando de material em cada fase, boias marcando o começo de cada
  fase, portais de tijolo com nome e força necessária, ilhas temáticas com vilinhas e enfeites no mar.
- **Muralha do mar**: cerca o mar inteiro até depois da última ilha, para esconder a borda do mundo.

---

### Vila inicial (praça, santuários dos pets e doca)

- A cena é `tools/blender/map_vila.py` (peças em `map_pieces.py`). `-- exporta` grava `assets/map/vila.glb` e
  `vila.json`; `tools/studio/gen_vila.py` gera `src/server/Map/VilaData.luau`, e o `VilaBuilder` monta no jogo.
- As malhas ficam **no lugar do Studio**, em `ServerStorage.MapModels` (não vão para o git): suba o `.glb`, insira
  como `vila_import` e rode `tools/studio/ImportVila.lua` na Command Bar. Sem elas, o jogo usa o mapa anterior.
- **Modo desempenho** (Config): esconde o que tem a tag `MapDetail`, tira as sombras, simplifica o mar e só mantém as
  margens próximas (`PerformanceController`).

## Estrutura do projeto

```
├── default.project.json        Rojo: mapeia src/ para o Roblox
├── rokit.toml                  ferramentas (Rojo, Selene, StyLua)
├── assets/characters/          modelos voxel dos animais (.glb) e cores
├── tools/blender/              scripts Python que geram os animais no Blender
└── src/
    ├── shared/                 → ReplicatedStorage.Shared
    │   ├── Config.luau         números de balanceamento
    │   ├── Zones.luau          fases do mar e geometria do litoral
    │   ├── Rods.luau           varas
    │   ├── Fruits.luau         iscas
    │   ├── Characters.luau     animais
    │   ├── Rarities.luau, Upgrades.luau, Monetization.luau, Formulas.luau
    │   ├── Localization.luau   textos em português e inglês
    │   ├── Remotes.luau
    │   ├── Factories/          CharacterFactory, EggFactory
    │   └── Util/               Format, Signal, WeightedRandom
    ├── server/                 → ServerScriptService.Server
    │   └── Services/           Data, Map, Fishing, Hatch, Inventory, Income, Pen, Shop,
    │                           Zone, Rebirth, Monetization, Leaderboard, Admin,
    │                           RateLimiter, DevCommands
    └── client/                 → StarterPlayer.StarterPlayerScripts.Client
        ├── Controllers/        Fishing, Bait, Pen, World, HatchAnimation, Data, Sound, Notification
        └── UI/                 HUD e janelas (Iscas, Varas, Inventário, Upgrades, Índice, Rebirth,
                                Loja, Config, Admin)
```

**Arquitetura**: Services (servidor) e Controllers (cliente) são ModuleScripts com `Init()` e `Start()`.
O **servidor é a autoridade**: valida lançamento, alcance, mordida, tempo mínimo do minigame (anticheat),
compras e moedas. O cliente só pede e desenha.

---

## Como rodar

1. Instale o **Roblox Studio** e o **plugin do Rojo**.
2. Instale as ferramentas: `rokit install`
3. Na pasta do projeto: `rojo serve`
4. No Studio: Plugins → Rojo → **Connect**.
5. Dê **Play**. O mapa é gerado ao iniciar.
6. Para salvar dados de verdade no Studio: publique o jogo e ative **Game Settings → Security → Enable
   Studio Access to API Services** (sem isso o jogo usa dados temporários e avisa no Output).

Antes de commitar: `stylua src` e `selene src`.

### Comandos de teste (só no Studio)

| Comando | O que faz |
|---|---|
| `/coins <n>` | define as moedas |
| `/fruit <id>` | dá uma isca |
| `/rod <id>` | dá uma vara |
| `/unlockall` | libera tudo |
| `/hatch <id>` | choca um animal direto (testa a animação) |
| `/next divine` ou `/divino` | a próxima pesca traz o Divino do mar onde a isca cair |
| `/next secret` ou `/secret` | o mesmo com o Secreto |
| `/divino <mar>`, `/secret <mar>` | traz na hora, sem pescar (número ou nome: `/divino cerejeiras`, `/divino abismo`) |
| `/reset` | reseta os dados do jogador |

Há também um **painel de Admin** no HUD para o dono do jogo, para os UserIds em
`Config.AdminUserIds` e para quem testa no Studio.
