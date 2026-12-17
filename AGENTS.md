# AGENTS.md — como as IAs trabalham neste projeto

Este jogo de Roblox (**Throw Fruits to Hatch Pets**) é feito por duas IAs ao mesmo tempo, com o dono do
projeto aprovando tudo:

| Quem | Papel | Cuida de |
|---|---|---|
| **Antigravity** | Frontend | Animações dos personagens e a interface (telas, HUD, estilo visual) |
| **Claude Code** | Backend | Servidor, dados, regras do jogo, sorte/dados, economia, cinemáticas e a ligação entre a interface e o servidor |

As duas IAs **não conversam diretamente**. O dono do projeto é a ponte: ele avisa uma quando a outra
terminar algo. Por isso, cada entrega precisa estar **neste repositório, no formato combinado abaixo**, e
com um resumo do que foi feito.

Leia o `README.md` para entender o jogo atual.

---

## 1. Ferramentas e regras gerais

- **Rojo 7** sincroniza os arquivos com o Roblox Studio (`rojo serve`). Tudo é gerado por código: não crie
  nada à mão no Studio que precise ficar no jogo.
- **Luau** com `--!strict` no topo (use `--!nonstrict` só em arquivos de dados, como animações).
- Antes de entregar: `stylua src` e `selene src` precisam passar **sem erros e sem avisos**.
- Textos visíveis ao jogador **sempre** pela localização (seção 5), em **português e inglês**.
- Mapeamento: `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`,
  `src/client` → `StarterPlayer.StarterPlayerScripts.Client`.
- **Não copie** a aparência de outros jogos (layout, artes, nomes). Use referências só como inspiração
  geral. O estilo do jogo é LEGO/voxel com tema de praia e pesca; o estilo final da interface vem do Figma
  do dono.

## 2. Quem mexe em quê

### Antigravity (frontend) pode criar e editar
- `src/shared/Animations/` — animações (seção 3).
- `src/client/UI/` — telas, componentes visuais, ícones, tema (seção 4).
  - **Exceção:** `src/client/UI/HUD.luau` é compartilhado. Pode mudar o visual, mas não remova as chamadas
    a controllers nem a lista `windows` (seção 4.3).
- `src/shared/Localization.luau` — **só acrescentar** chaves novas de texto (PT e EN). Não apague nem
  renomeie chaves existentes.
- `assets/` e `tools/blender/` — modelos e scripts de arte.

### Antigravity **não** mexe em
- `src/server/` (todo o servidor).
- `src/client/Controllers/` (lógica do cliente: pescaria, cinemática, luneta, dados).
- `src/shared/` fora de `Animations/` e das chaves novas em `Localization.luau` (`Config`, `Formulas`,
  `Zones`, `Fruits`, `Dice`, `Remotes`, etc. são do backend).
- `default.project.json`, `rokit.toml`, `selene.toml`, `stylua.toml`.

Se precisar de algo dessas áreas (um dado novo, um botão que faz algo no servidor, um evento), **não
implemente**: escreva o pedido no resumo da entrega (seção 7) para o Claude Code fazer.

### Claude Code (backend)
Cuida de todo o resto. Usa as animações e telas do frontend sem reescrevê-las; se precisar de mudança
visual, pede ao frontend pelo dono.

## 3. Contrato das animações

Cada animação é um ModuleScript em `src/shared/Animations/<Nome>.luau` que **monta uma KeyframeSequence por
código**. Exemplo real: `src/shared/Animations/ArremessoPesca.luau`.

O módulo precisa exportar:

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
- **Rig R15** (HumanoidRootPart → LowerTorso → UpperTorso/Head/braços/pernas). Use os nomes oficiais das
  partes nos `Pose`.
- Os nomes dos `KeyframeMarker` dentro da sequência e as chaves de `Markers` precisam ser **iguais**, com
  os mesmos tempos.
- Não toque o som nem crie efeitos dentro da animação: o backend faz isso nos marcadores.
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

## 4. Contrato da interface

### 4.1 Peças prontas
- `src/client/UI/Theme.luau` — cores, fontes e utilitários (`corner`, `stroke`, `gradient`, `lighten`,
  `darken`, `press`). **O estilo novo do Figma deve entrar principalmente aqui**, para todas as telas
  mudarem juntas.
- `src/client/UI/Components.luau` — `Window`, `Button`, `IconButton`, `Label`, `Card`, `Scroll`,
  `ProgressBar`, `ConfirmDialog`, `Tooltip`, `ModelViewport`, `Invoke`, etc. Pode mudar o visual deles;
  **mantenha os nomes e os parâmetros** (outras telas e controllers usam).
- `src/client/UI/PixelIcons.luau`, `src/client/UI/DiceIcons.luau` — ícones desenhados por código.

### 4.2 Formato de uma janela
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

### 4.3 Dados e ações
- **Ler dados do jogador:** `DataController:Get("Coins")`, `DataController:Get("Settings.Music")`,
  `DataController:OnChanged("Coins", fn)`, `DataController:HasPass("DoubleLuck")`.
- **Pedir algo ao servidor:** só com `Components.Invoke("NomeDaFunção", ...)`, usando as funções que já
  existem em `src/shared/Remotes.luau` (ex.: `BuyBait`, `SelectFruit`, `BuyRod`, `EquipRod`,
  `UpgradeRod`, `BuyUpgrade`, `Equip`, `Unequip`, `EquipBest`, `Sell`, `SellBulk`, `ToggleLock`, `Rebirth`,
  `SetSetting`). **Nunca** crie RemoteEvents/RemoteFunctions nem decida valores (preço, sorte, moedas) no
  cliente: o servidor é a autoridade.
- O `HUD.luau` cria as janelas na tabela `windows` (`windows.Shop = ShopWindow.Create(track)` …) e abre pelos
  botões. Uma janela nova entra nessa lista; se ela precisar de uma função de servidor que não existe,
  peça ao backend.
- Telas da cinemática do lançamento (dados, revelação do ovo) ficam em
  `src/client/Controllers/CastCinematicController.luau` (backend). Para mudar o visual delas, descreva o
  que quer no resumo e o backend aplica.

### 4.4 Regras de layout
- Use **escala** (`UDim2.fromScale`), `UIAspectRatioConstraint`, `UICorner`, `UIStroke`.
- Teste em tela larga (16:9) e estreita (celular). O jogo é usado no PC, celular e console.
- A hotbar nativa do Roblox fica embaixo (1 = vara, 2 = luneta): não cubra essa área.

## 5. Textos (localização)

Em `src/shared/Localization.luau`, acrescente a mesma chave nas duas tabelas:

```lua
Strings["pt-br"] = { ..., Minha_Titulo = "Minha Janela", ... }
Strings["en-us"] = { ..., Minha_Titulo = "My Window", ... }
```

Use no código com `Localization.T("Minha_Titulo")` ou com parâmetros `T("Chave", { valor })` e `{1}` no
texto.

## 6. Git

- Cada IA trabalha na **sua branch**: frontend em `frontend/<assunto>`, backend em `backend/<assunto>`.
- **Commit e merge só com aprovação do dono.** Não faça push para a `main` por conta própria.
- Não edite o mesmo arquivo que a outra IA está editando. Em caso de dúvida, pergunte ao dono.

## 7. Resumo de entrega (obrigatório)

Ao terminar uma tarefa, entregue ao dono um resumo curto com:
1. **Arquivos criados/alterados.**
2. **Animações:** nome, duração, marcadores e tempos, pose de espera (`ReadyTime`), e se a vara precisa de
   pegada especial.
3. **Telas:** o que cada uma mostra e quais dados (`DataController`) e funções (`Components.Invoke`) usa.
4. **Pedidos ao backend:** dados, funções de servidor ou efeitos que faltam.
5. **Como testar no Studio.**
6. Confirmação de que `stylua src` e `selene src` passaram.
