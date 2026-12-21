# AGENTS.md — como as IAs trabalham neste projeto

Este jogo de Roblox (**Throw Fruits to Hatch Pets**) é feito por três IAs ao mesmo tempo, com o dono do
projeto dirigindo e aprovando tudo:

| Quem | Papel | Cuida de |
|---|---|---|
| **Claude Code** | Backend | Servidor, dados, regras do jogo, sorte/dados, economia, mecânicas, cinemáticas e a integração de tudo o que as outras IAs entregam |
| **Antigravity** | Interface | Telas, HUD, componentes, ícones e tema da interface, a partir do Figma do dono; experiência do usuário |
| **Codex** (ChatGPT) | Arte 3D | Modelagem 3D (mapa, pets, frutas, varas, ovos), animações, direção artística do mundo e efeitos visuais |
| **Dono do projeto** | Direção | Decide o rumo do jogo e aprova cada entrega, commit e merge |

As IAs **não conversam diretamente**. O dono do projeto é a ponte: ele avisa uma quando outra terminar
algo. Por isso, cada entrega precisa estar **neste repositório, no formato combinado abaixo**, e com um
resumo do que foi feito (seção 10).

Leia o `README.md` para entender o jogo atual.

---

## 1. Ferramentas e regras gerais

- **Rojo 7** sincroniza os arquivos com o Roblox Studio (`rojo serve`). Tudo é gerado por código: não crie
  nada à mão no Studio que precise ficar no jogo (exceção: modelos dos pets, seção 6).
- **Luau** com `--!strict` no topo (use `--!nonstrict` só em arquivos de dados, como animações).
- Antes de entregar: `stylua src` e `selene src` precisam passar **sem erros e sem avisos**.
- Textos visíveis ao jogador **sempre** pela localização (seção 8), em **português e inglês**.
- Mapeamento: `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`,
  `src/client` → `StarterPlayer.StarterPlayerScripts.Client`. Arquivos fora dessas pastas **não chegam no
  jogo** (não crie `ReplicatedStorage/Modules` nem outras pastas novas na raiz).
- **Não copie** a aparência de outros jogos (layout, artes, nomes). Use referências só como inspiração
  geral. O estilo do jogo é LEGO/voxel com tema de praia e pesca; o estilo final da interface vem do Figma
  do dono.

## 2. Quem mexe em quê

Nas seções 3 a 10, "frontend" quer dizer quem é dono da pasta em questão: o **Codex** para animações,
modelos, efeitos e pets (seções 3 a 6) e o **Antigravity** para a interface (seção 7).

### Codex (arte 3D) pode criar e editar
- `src/shared/Animations/` — animações do personagem do jogador (seção 3).
- `src/shared/Models/` — modelos por código: frutas, varas, ovos, peças do mapa (seção 4).
- `src/client/Visual/` — efeitos visuais do mundo (mar, espuma, partículas, auras, efeitos do lançamento) e
  o movimento dos pets (seções 5 e 6).
- `assets/characters/` e `tools/blender/` — arquivos e scripts de arte (pets voxel, seção 6).
- **Direção artística do mundo:** paleta, proporções e estilo LEGO/voxel de mapa, pets e efeitos. A
  paleta deve combinar com a interface do Figma (Antigravity).

### Antigravity (interface) pode criar e editar
- `src/client/UI/` — telas, componentes visuais, ícones, tema (seção 7).
  - **Exceção:** `src/client/UI/HUD.luau` é compartilhado. Pode mudar o visual, mas não remova as chamadas
    a controllers nem a lista `windows` (seção 7.3).
- O estilo da interface vem do **Figma do dono**.

### Os dois podem
- `src/shared/Localization.luau` — **só acrescentar** chaves novas de texto (PT e EN). Não apague nem
  renomeie chaves existentes.

### Codex e Antigravity **não** mexem em
- Pastas da outra IA (o Codex não edita `src/client/UI/`; o Antigravity não edita `Animations/`,
  `Models/`, `Visual/`, `assets/characters/` nem `tools/blender/`).
- `src/server/` (todo o servidor).
- `src/client/Controllers/` (lógica do cliente: pescaria, cinemática, Mapa do Mar, treino, cercado).
- `src/shared/` fora de `Animations/`, `Models/` e das chaves novas em `Localization.luau` (`Config`,
  `Formulas`, `Zones`, `Fruits`, `Rods`, `Dice`, `Characters`, `Training`, `Remotes`, `Factories`, etc. são
  do backend).
- `default.project.json`, `rokit.toml`, `selene.toml`, `stylua.toml`, `tools/studio/`.

O mapa (`MapService`), a vara na mão (`FishingService`), a fruta (`Fruits.luau`) e os ovos e pets
(`Factories`) continuam sendo montados pelo backend: o Codex entrega o **modelo novo** em
`src/shared/Models/` (ou o `.glb` em `assets/characters/`) e o backend troca o antigo pelo novo.

Se precisar de algo dessas áreas (um dado novo, um botão que faz algo no servidor, um evento), **não
implemente**: escreva o pedido no resumo da entrega (seção 10) para o Claude Code fazer.

### Teste das entregas
O Codex e o Antigravity não se conectam ao Roblox Studio. Entregam os arquivos com uma prévia (HTML 3D ou
imagem) e, para módulos que o backend ainda não liga, um trecho para a Command Bar. O Claude Code liga e
testa no Studio.

### Claude Code (backend)
Cuida de todo o resto. Usa as animações, modelos, efeitos e telas das outras IAs sem reescrevê-los; se
precisar de mudança visual, pede a quem é dono da pasta, pelo dono do projeto.

## 3. Contrato das animações (personagem do jogador)

Cada animação é um ModuleScript em `src/shared/Animations/<Nome>.luau` que **monta uma KeyframeSequence por
código**. Exemplo real: `src/shared/Animations/ArremessoPesca.luau`.

```lua
local MinhaAnimacao = {
	ReadyTime = 2.66,          -- (opcional) tempo de uma pose que fica parada esperando o jogador
	Markers = {                -- tempo (s) de cada marcador; o backend sincroniza efeitos por eles
		NomeDoMarcador = 1.25,
	},
}

function MinhaAnimacao.build(): KeyframeSequence
	-- cria a KeyframeSequence com Keyframes, Poses (R15) e KeyframeMarkers
end

return MinhaAnimacao
```

Regras:
- **Rig R15** (HumanoidRootPart → LowerTorso → UpperTorso/Head/braços/pernas), com os nomes oficiais das
  partes nos `Pose`.
- Os nomes dos `KeyframeMarker` dentro da sequência e as chaves de `Markers` precisam ser **iguais**, com
  os mesmos tempos.
- Não toque som nem crie efeitos dentro da animação: o backend faz isso nos marcadores.
- A vara de pesca é uma ferramenta (`Tool`) segura pela `RightHand`. A pegada normal aponta a vara para
  cima e para frente; durante a pescaria o backend gira a pegada. Se a sua animação precisa de outra
  pegada, diga no resumo (ex.: "a vara deve apontar para o mar no tempo 3,7").
- No Studio o jogo registra a sequência com um id temporário. **Para o jogo publicado a animação precisa
  ser publicada** pelo Animation Editor (Publish to Roblox): o dono publica e passa o id ao backend, que
  coloca em `src/shared/Config.luau`.

Animações que o backend já usa:

| Arquivo | Onde | Marcadores usados |
|---|---|---|
| `ArremessoPesca.luau` | entrada (pega a vara e põe a isca) e lançamento | `ReadyTime`, `IscaNoAnzol`, `SoltarLinha` |

## 4. Contrato dos modelos (frutas, varas e peças do mapa)

Modelos são **gerados por código** (versionados no git e sincronizados pelo Rojo), em
`src/shared/Models/<Categoria>/<id>.luau`. Cada módulo exporta só:

```lua
local Modelo = {}

-- Monta e devolve o Model (sem Parent). params é opcional (cores, tamanho, variação).
function Modelo.build(params: { [string]: any }?): Model
	-- cria as Parts, define model.PrimaryPart e o pivô
end

return Modelo
```

Regras gerais:
- Estilo **LEGO/voxel**: blocos (`Part`), material `Plastic` com pinos em cima (`TopSurface = Studs`) ou
  `Neon` para brilhos. Sem MeshParts nem texturas externas, a menos que combinado com o dono.
- Todas as partes `Anchored = false`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false`,
  `Massless = true`, soldadas (`WeldConstraint`) à `PrimaryPart`. O backend ancora ou solda onde precisar.
- Orçamento de peças: fruta ≤ 12, vara ≤ 40, peça do mapa ≤ 150 (árvore, casa, poste…). O mapa já tem
  dezenas de milhares de peças: economize.
- O backend troca o modelo antigo pelo novo e mantém o antigo como reserva se o módulo não existir.

| Categoria | Pasta / id | Pivô e orientação | Peças com nome obrigatório |
|---|---|---|---|
| **Fruta** | `Models/Fruits/<id da fruta>` (ex.: `apple`, `banana`; ids em `src/shared/Fruits.luau`) | Centro da fruta; ~1 stud de diâmetro (o backend escala) | `PrimaryPart` = corpo da fruta |
| **Vara** | `Models/Rods/<id da vara>` (ex.: `wooden`, `fiberglass`; ids em `src/shared/Rods.luau`) | Cabo na origem, vara subindo no eixo **+Y** | `Handle` (o cabo, é a `PrimaryPart`); `Pole` (último gomo) com um `Attachment` chamado `RodTip` onde sai a linha |
| **Mapa** | `Models/Map/<nome>` (ex.: `CherryTree`, `House`, `Lantern`, `Buoy`) | Centro da base no chão (y = 0), frente para **-Z** | — |

Para trocar peças do mapa, combine antes com o dono **qual** peça e onde ela aparece; o backend ajusta o
`MapService` para usar o modelo novo.

## 5. Contrato dos efeitos visuais do mundo

Efeitos que só aparecem no cliente (mar animado, espuma, partículas, brilhos) ficam em
`src/client/Visual/<Nome>.luau`. O módulo **não roda nada sozinho**: o backend é quem chama.

```lua
local MeuEfeito = {}

-- Cria o efeito e devolve um objeto com Destroy().
function MeuEfeito.Create(params: { [string]: any }): { Destroy: () -> () }
end

return MeuEfeito
```

Regras:
- **Orçamento de desempenho** (o jogo roda no celular): no máximo ~2.500 peças animadas ao mesmo tempo,
  atualização a até 30 vezes por segundo, `workspace:BulkMoveTo` para mover várias peças e cor trocada só
  quando muda (nunca em todas as peças a cada quadro).
- Não mexa no Terrain, no `Workspace.Map` nem em nada do servidor. Se o efeito substitui algo do mapa (ex.:
  a água do Terrain), descreva no resumo: o backend faz a troca e adapta a pesca (isca, splash, ovo).
- Use `Zones.WaterLevel` (altura da água) e as cores de cada fase (`Zones.List[i].WaterColor`,
  `ThemeColor`) quando fizer sentido. Pode **ler** módulos de `src/shared`, só não editar.
- Exemplo: um mar voxel que acompanha a câmera, com ondas calmas e a cor da fase onde está.

## 6. Contrato dos pets (modelos e movimento)

**Modelos:** os pets são modelos voxel feitos no Blender (scripts em `tools/blender/`, arquivos `.glb` em
`assets/characters/`). O dono importa no Studio para `ReplicatedStorage.CharacterModels.<id do pet>` (ids
em `src/shared/Characters.luau`). Regras do modelo:
- Um `Model` por pet, com o nome igual ao id, **virado para -Z**, pés embaixo.
- Peças fixas (sem esqueleto): o jogo solda tudo numa peça raiz e redimensiona para a altura padrão. Para
  manter o tamanho do próprio modelo (um sapo menor que um grou), use o atributo `KeepScale = true`.

**Movimento:** como os pets não têm esqueleto, a "animação" é o corpo inteiro se mexendo (pulinho,
balanço, inclinação, esmagar e esticar). Ela fica em `src/client/Visual/PetMotion.luau`:

```lua
local PetMotion = {}

-- Deslocamento do pet neste quadro, relativo à posição dele no chão (só visual).
-- state: { time: number, moving: boolean, speed: number, phase: number, rarity: string, characterId: string }
function PetMotion.offset(state): CFrame
end

-- (opcional) esmagar/esticar: escala do modelo neste quadro (1 = normal)
function PetMotion.scale(state): number
end

return PetMotion
```

O backend (`PenController`) chama isso para cada pet no cercado. Movimentos diferentes por pet podem usar
`state.characterId` ou `state.rarity`. Se quiser **animação com esqueleto** (patas mexendo), avise no
resumo: isso exige mudar o `CharacterFactory` (backend) e o formato do modelo.

## 7. Contrato da interface

### 7.1 Peças prontas
- `src/client/UI/Theme.luau` — cores, fontes e utilitários (`corner`, `stroke`, `gradient`, `lighten`,
  `darken`, `press`). **O estilo novo do Figma deve entrar principalmente aqui**, para todas as telas
  mudarem juntas.
- `src/client/UI/Components.luau` — `Window`, `Button`, `IconButton`, `Label`, `Card`, `Scroll`,
  `ProgressBar`, `ConfirmDialog`, `Tooltip`, `ModelViewport`, `Invoke`, etc. Pode mudar o visual deles;
  **mantenha os nomes e os parâmetros** (outras telas e controllers usam).
- `src/client/UI/PixelIcons.luau`, `src/client/UI/DiceIcons.luau` — ícones desenhados por código.

### 7.2 Formato de uma janela
Cada janela é um módulo em `src/client/UI/<Nome>Window.luau`:

```lua
local MinhaWindow = {}

function MinhaWindow.Create(track: (any) -> ()): Components.Window
	local window = Components.Window(T("Minha_Titulo"), Theme.Accent)
	-- monta o conteúdo dentro de window.Content
	-- lê dados com DataController:Get("Caminho") e reage com DataController:OnChanged("Caminho", fn)
	-- passe toda conexão para track(...) (é desligada quando a interface é reconstruída)
	window.OnOpen = function() --[[ atualiza ao abrir ]] end
	return window
end

return MinhaWindow
```

### 7.3 Dados e ações
- **Ler dados do jogador:** `DataController:Get("Coins")`, `DataController:Get("Settings.Music")`,
  `DataController:OnChanged("Coins", fn)`, `DataController:HasPass("DoubleLuck")`.
- **Pedir algo ao servidor:** só com `Components.Invoke("NomeDaFunção", ...)`, usando as funções que já
  existem em `src/shared/Remotes.luau` (ex.: `BuyBait`, `SelectFruit`, `BuyRod`, `EquipRod`,
  `SelectTargetZone`, `BuyUpgrade`, `Equip`, `Unequip`, `EquipBest`, `Sell`, `SellBulk`, `ToggleLock`, `Rebirth`,
  `SetSetting`). **Nunca** crie RemoteEvents/RemoteFunctions nem decida valores (preço, sorte, moedas) no
  cliente: o servidor é a autoridade.
- O `HUD.luau` cria as janelas na tabela `windows` (`windows.Shop = ShopWindow.Create(track)` …) e abre pelos
  botões. Uma janela nova entra nessa lista; se ela precisar de uma função de servidor que não existe,
  peça ao backend.
- Telas da cinemática do lançamento (dados, revelação do ovo) ficam em
  `src/client/Controllers/CastCinematicController.luau` (backend). Para mudar o visual delas, descreva o
  que quer no resumo e o backend aplica.

### 7.4 Regras de layout
- Use **escala** (`UDim2.fromScale`), `UIAspectRatioConstraint`, `UICorner`, `UIStroke`.
- Teste em tela larga (16:9) e estreita (celular). O jogo é usado no PC, celular e console.
- A hotbar nativa do Roblox fica embaixo (1 = vara, 2 = luneta): não cubra essa área.

## 8. Textos (localização)

Em `src/shared/Localization.luau`, acrescente a mesma chave nas duas tabelas:

```lua
Strings["pt-br"] = { ..., Minha_Titulo = "Minha Janela", ... }
Strings["en-us"] = { ..., Minha_Titulo = "My Window", ... }
```

Use no código com `Localization.T("Minha_Titulo")` ou com parâmetros `T("Chave", { valor })` e `{1}` no
texto.

## 9. Git

- Cada IA trabalha na **sua branch**: interface em `frontend/<assunto>`, arte 3D em `codex/<assunto>`,
  backend em `backend/<assunto>`.
- **Commit e merge só com aprovação do dono.** Não faça push para a `main` por conta própria.
- Não edite o mesmo arquivo que outra IA está editando. Em caso de dúvida, pergunte ao dono.
- Quem trabalha na mesma pasta do dono (`C:\dev`) não troca de branch ali: use um `git worktree` separado,
  senão a branch muda para as outras IAs também.
- Arquivos grandes de arte (`.glb`) vão para `assets/characters/`; imagens de referência de outros jogos
  **não** vão para o repositório.

## 10. Resumo de entrega (obrigatório)

Ao terminar uma tarefa, entregue ao dono um resumo curto com:
1. **Arquivos criados/alterados.**
2. **Animações:** nome, duração, marcadores e tempos, pose de espera (`ReadyTime`), e se a vara precisa de
   pegada especial.
3. **Modelos e efeitos:** caminho de cada módulo, número de peças, e o que o backend precisa trocar ou ligar.
4. **Telas:** o que cada uma mostra e quais dados (`DataController`) e funções (`Components.Invoke`) usa.
5. **Pedidos ao backend:** dados, funções de servidor ou efeitos que faltam.
6. **Como testar no Studio** (para módulos que o backend ainda não liga, um trecho de teste para a Command
   Bar).
7. Confirmação de que `stylua src` e `selene src` passaram.
