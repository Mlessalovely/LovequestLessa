# DEVELOPMENT LOG

## 2026-12-19
- Planejamento e escolha de escopo: fatia jogável de mundo aberto em 3ª pessoa para o Natal.
- Etapa 1 escrita: terreno, vila, floresta, lago, castelo, Vanessa, Days, câmera, menu e pausa.

## 2026-12-20
- Etapa 1 **testada pela usuária** e aprovada.
- E0/E1: trava de controles, grupos e salvamento. Confirmado pela usuária.
- E2: interação, diálogo e Mirian. Entregue, aguardando retorno.
- Mudança de fluxo (pedido da usuária): construir o conjunto completo antes de novos testes.
- Backup `backups/E2_estavel` criado antes da grande etapa.
- Construídos, sem execução no Godot: áudio, combate, inimigos, chefe, Days em combate, missões, itens, HUD, diário, mapa, tela final, segredos, presentes, céu e enfeites.
- Verificadores próprios criados (`tools/`). Última verificação: 0 erros, avisos conhecidos e aceitos.
- Tentativa de baixar o Godot no ambiente de desenvolvimento foi **bloqueada** por uma verificação de segurança; não foi contornada. Por isso nada foi executado aqui.

## 2026-12-20 / 21 — final definitivo
- Pedido novo: guia de missões, mais moradores, missão final contra o Guardião da Geada, Caixa dos Nossos Amanhãs (casamento, família), carta da Days (texto exato) e tela final "Feliz Natal, Vanessa.".
- Decisões da usuária: as duas de vestido no casamento; cabelo preto nos dois, o da Days pode ser liso; personagens mais humanas.
- Decisões assumidas por mim (a usuária não objetou): o menino não tem nome; o coração da carta é desenhado; a batalha é no castelo; a caixa escondida não dá mais o anel.
- Construídos: guia, 4 moradores, 3 missões opcionais, ingredientes, novo chefe, StoryDirector, cenários, carta, tela final, 3 músicas, modo fácil.
- Verificação: gdparse em todos os arquivos, `check_project.py`, `check_ids.py` (validado com um teste de mutação) e `check_texts.py` contra o pedido original.
- Erro meu corrigido: a estufa fica a **nordeste** da vila (eu havia dito "sudeste").
- Download do Godot continua **bloqueado** pela verificação de segurança do ambiente; nada foi executado.
