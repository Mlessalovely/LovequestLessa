# TASKS

Legenda:
- **TESTADO** = a usuária rodou no Godot 4.4 e confirmou.
- **NÃO TESTADO** = escrito e verificado por análise estática (gdparse + verificadores próprios), nunca executado no Godot.
- **PROVISÓRIO** = funciona (em teoria), mas é um quebra-galho visual.
- **NÃO FEITO** = não existe.

## Testado pela usuária
- Menu inicial, mundo 3D, Vanessa controlável, Days seguindo
- Andar, correr, pular, esquivar, câmera, colisões
- Salvamento: Continuar / Novo jogo

## Escrito, NÃO TESTADO no Godot
**Base de jogo**
- Interação com E, caixa de diálogo, Mirian e estufa (entregue antes, sem retorno ainda)
- Combate (combo, defesa, esquiva, Rajada de Luz, chocolate, morte e renascimento), inimigos, Days em combate
- Inventário, XP e níveis, Espada de Azevinho, 12 presentes, 5 segredos, Letícia
- HUD, diário, mapa, botão de som, céu, trilhas, áudio original

**Novo nesta etapa (final definitivo)**
- Guia de missões: etapa atual no HUD com seta e distância, aba "Guia" no diário, ponto dourado e NPCs no mapa, tecla H, dicas da Days após 3 min parado, introdução
- Mais 4 moradores: Zenetinha, Edmar, Lindalva, Diego; 3 missões opcionais; 3 ingredientes espalhados
- Cadeia principal de 3 missões até o castelo
- **Guardião da Geada**: visual próprio (coroa, capa, núcleo, estilhaços em órbita), 3 ataques e segunda fase; respawn perto do castelo durante a luta
- Vitória: árvore acende, fogos, Days espera na árvore
- **Final**: conversa, Caixa dos Nossos Amanhãs, visão do casamento (as duas de vestido), visão da família (Isabela e o Lucas), carta animada, tela final "Feliz Natal, Vanessa.", créditos, "Continuar explorando"
- Três músicas originais novas (futuro, carta, final)
- Modo fácil, "Rever o final" na pausa, F9 de teste
- Modelos das personagens mais humanos (juntas, mãos, rosto), cabelo preto nos dois, Days com cabelo liso comprido

## Conferido por script (não é teste no Godot)
- `check_texts.py`: carta e título final idênticos ao pedido
- `check_ids.py`: todas as falas, sons, músicas, itens, missões, objetivos e etapas referenciados existem
- `check_project.py`: 0 erros; avisos conhecidos e aceitos

## Provisório
- Todos os modelos (Vanessa, Days, moradores, inimigos, crianças): estilizados, feitos de formas simples. Não têm acabamento cinematográfico.
- Castelo: só o exterior; a batalha é no pátio
- Os cenários do casamento e da família são cenas curtas montadas por código

## NÃO FEITO
- Interior do castelo
- Escalada (só pulo)
- Modelos 3D finais das personagens (sugestão: VRoid Studio)
- Balanceamento do chefe e da dificuldade (só dá para ajustar jogando)
- Fluxo de publicação no GitHub Pages **nunca foi executado**
- Teste de desempenho real no navegador e em notebooks mais fracos
