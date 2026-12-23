# Arquitetura

Godot 4.4, GDScript, renderizador **Compatibility** (WebGL2), exportação Web sem threads. Quase tudo é montado por código; só existem duas cenas `.tscn` mínimas (menu e mundo).

## Pastas (scripts/)
- `autoload/` serviços globais: `InputSetup` (teclas), `EventBus` (sinais), `GameState` (dados do jogo), `SaveManager` (JSON em `user://`), `Audio`, `Quests`.
- `data/` dados em constantes: `Items`, `QuestData`, `StoryText`.
- `player/`, `companion/`, `characters/` Vanessa, Days e o modelo desenhado por código.
- `combat/` vida (`HealthComponent`), efeitos (`Vfx`), projétil da Days.
- `enemies/` `Enemy` (gelinho e chefe, máquina de estados).
- `interaction/` `Interactable` (base), `InteractionManager`, `Spot` (ponto genérico com função).
- `dialogue/` caixa de diálogo e textos (`Dialogues`).
- `npc/` `Npc` genérico (Mirian, Pedro Erick, Letícia).
- `world/` terreno, props, vila e NPCs, segredos, presentes, inimigos, céu, `world.gd` (monta tudo).
- `ui/` menu, pausa, HUD, diário, mapa, tela final (`OverlayScreen` é a base de diário e mapa).

## Decisões
- **Mundo determinístico**: sementes fixas. O save não guarda cenário, só estado.
- **Sinais globais** no `EventBus` evitam que sistemas dependam uns dos outros.
- **Dados em `.gd`** (itens, missões, falas): editar texto não exige o editor do Godot.
- **Colisão**: camadas 1 mundo, 2 Vanessa, 4 Days, 8 inimigos.
- **Grupos**: `player`, `companion`, `interactable`, `dialogue_box`, `enemies`, `pause_menu`, `snow`, `overlay_screen`.
- **Inimigos e NPCs** usam um seguimento simples (sem NavigationMesh, que não combina com mapa de alturas): vão em direção ao alvo, desviam e pulam quando travam. Inimigos longe da jogadora ficam parados e invisíveis.
- **Interface**: usa âncoras e `UIKit`. Telas por cima do jogo pausam a árvore e mantêm o mouse capturado; `GameState.ui_block` impede que a pausa abra por engano.
- **Áudio** gerado por `tools/make_audio.py` (síntese própria, sem trechos de músicas existentes).

## Verificação sem Godot (tools/)
- `gdparse` (pacote `gdtoolkit`) confere a sintaxe de todo `.gd`.
- `check_project.py` confere caminhos `res://`, existência de classes, métodos, propriedades e sinais (contra a API oficial do Godot 4.4), número de argumentos, ações de entrada, grupos e armadilhas de tipagem `:=`.
- Ele **não** executa o jogo: erros de lógica e de execução só aparecem no Godot.

## Riscos conhecidos para o navegador
Tempo de carregamento inicial, áudio só após clique, pointer lock do mouse (Esc libera), sem threads, poucas luzes reais (Compatibility), salvamento no IndexedDB (perde-se em aba anônima).

## Final e história (adicionado na etapa do final definitivo)
- `data/quest_guide.gd` (`QuestGuide`): calcula a etapa atual a partir do estado das missões; alimenta HUD, mapa, diário, tecla H e dicas da Days. Não guarda estado próprio.
- `world/story_director.gd`: chegada ao castelo, vitória sobre o Guardião (flag `tree_restored`, sinal `tree_restored`), fogos, Days esperando na árvore (Spot "Falar com Days"), respawn durante a luta, dicas e atalhos (H, F9).
- `story/final_sequence.gd`: orquestra conversa → caixa → casamento → família → carta → `ending_requested`. Cenários em `story/stage_wedding.gd` e `story/stage_family.gd`, montados em x = 3000+ (fora do mapa), com câmera própria (`StageRig`) e poucas luzes; são apagados no fim. Ajudantes de montagem em `story/stage_kit.gd`.
- `ui/letter_screen.gd`: envelope, papel e texto "escrito". `ui/ending_screen.gd`: título final, luzes, neve, créditos e botões.
- Flags novas no save: `met_dalva`, `tree_restored`, `final_seen`, `game_completed`, `easy_mode`, `intro_seen`.
- `enemies/enemy.gd`: chefe `guardiao_geada` (ataques: golpe, pancada em área com aviso, leque de `IceShard`; fase 2 abaixo de 50%).
- Grupos novos: `hud`, `story_director`.
