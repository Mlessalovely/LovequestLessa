# Love Quest — The Christmas Chronicles

Aventura 3D de Natal em terceira pessoa, mundo aberto, feita no **Godot 4.4** e exportável para navegador.

> **Aviso honesto:** só a primeira etapa (mundo, movimento, câmera, colisões, Days seguindo) e o salvamento foram testados no Godot por quem usa o jogo. **Todo o resto, inclusive o final, foi escrito e verificado por análise estática, mas nunca foi executado no Godot.** Veja `docs/TASKS.md`. Se algo quebrar, copie o texto do painel **Saída/Depurador** e mande para correção.

## Como abrir e testar no computador

1. Instale o **Godot 4.4** (versão "Standard", NÃO a ".NET"): https://godotengine.org/download
2. Abra o Godot, clique em **Importar**, escolha o `project.godot` desta pasta.
3. Na primeira abertura o Godot importa os arquivos (pode demorar).
4. Aperte **F5**. O jogo começa pelo menu inicial.
5. **Se você já jogou uma versão anterior**, clique em **Novo jogo** para não carregar um salvamento de missões antigas.

## Controles

| Tecla | Ação |
|---|---|
| W A S D / setas | mover |
| Mouse / roda | câmera / zoom (clique na tela para capturar o mouse) |
| Shift / Espaço / C | correr / pular / esquivar |
| Botão esquerdo | atacar (combo de 3 golpes) |
| Botão direito | defender (segure) |
| Q | Rajada de Luz (desbloqueia no nível 2) |
| R | beber chocolate quente |
| E | interagir (conversar, pegar, examinar, sentar) |
| **H** | **dica do próximo passo** |
| Tab / B / M | diário (com o guia da história) / álbum de memórias / mapa |
| Esc | pausar (som, modo fácil, rever o final depois de concluir) |
| F9 | atalho de teste: roda o final (casamento, família, carta, tela final) sem jogar tudo |

## A história, em ordem (o guia do jogo mostra o próximo passo)

1. **Prefeita Zenetinha**, na praça, pede ajuda: a Árvore das Luzes está apagando.
2. **Mirian** (estufa, nordeste): 3 Flores-de-Geada na Clareira Gelada (sul). Ela forja a **Espada de Azevinho**.
3. **Edmar**, o pescador (sudeste, perto do lago): derrote 3 gelinhos no lago e ganhe a **Lanterna Eterna**.
4. **Mirian** de novo: o **Guardião da Geada** roubou a magia da árvore e espera no Castelo das Luzes (noroeste).
5. **Batalha final** no pátio do castelo: ataque corpo a corpo, pancada em área com aviso no chão, leque de estilhaços de gelo e, abaixo de 50% de vida, uma segunda fase com gelinhos de reforço.
6. A árvore volta a brilhar, a vila comemora com fogos e a **Days espera junto da árvore**.
7. **A Caixa dos Nossos Amanhãs**: ao abri-la, duas visões (casamento e família), a **carta da Days** e a tela final **"Feliz Natal, Vanessa."**. Depois, créditos e a opção de continuar explorando.

**Missões opcionais:** Pães Quentinhos (Pedro Erick), Gelinhos da Estrada (Diego, perto do castelo) e Biscoitos de Natal (Lindalva, 3 ingredientes espalhados). Mais 12 presentes e 5 segredos do casal, sem explicação na tela.

## O que há no jogo

- **Mundo** 512 m × 512 m: Vila do Solstício, Floresta dos Sussurros, Lago do Inverno, Clareira Gelada, Castelo das Luzes (só por fora; a batalha é no pátio) e montanhas. Céu com estrelas, lua e aurora.
- **Vanessa** (cabelo preto médio, casaco vermelho) e **Days** (cabelo preto liso e comprido, pele mais clara, casaco verde). Modelos **provisórios**, estilizados, montados por código: mais humanos que a primeira versão, mas não são arte final.
- **Combate** com Days ajudando; **7 moradores** com falas e missões; diário, mapa com ponto dourado do objetivo, seta e distância no HUD.
- **Salvamento** automático no navegador (Continuar / Novo jogo). **Modo fácil** na pausa (recebe 40% menos dano).
- **Áudio original** (gerado por código): tema, caixinha de música, vento, efeitos e três músicas novas do final.

## Editar textos e números

| O quê | Onde |
|---|---|
| Carta e título final (**exatos**; não altere sem rodar o conferidor) | `scripts/data/story_text.gd` |
| Todas as falas | `scripts/dialogue/dialogues.gd` |
| Missões, objetivos, XP | `scripts/data/quest_data.gd` |
| Etapas e lugares do guia | `scripts/data/quest_guide.gd` |
| Vida, dano e XP dos inimigos e do chefe | começo de `scripts/enemies/enemy.gd` |
| Itens | `scripts/data/items.gd` |
| Posição dos presentes | `scripts/world/gift_field.gd` |

## Publicar para a Vanessa abrir por link

1. Crie um repositório no GitHub e envie TODOS os arquivos desta pasta (inclusive a pasta oculta `.github`).
2. No repositório: **Settings → Pages → Source: GitHub Actions**.
3. A aba **Actions** roda o fluxo "Publicar jogo (Web)" a cada envio na branch `main`. Quando ficar verde, o link aparece em Settings → Pages.
4. **Esse fluxo nunca foi executado.** Se falhar, abra a execução com erro e mande o log.

No navegador: o áudio só começa após um clique (o botão do menu já faz isso), o mouse é capturado ao clicar na tela e Esc o solta (abre a pausa). Use Chrome ou Edge atualizado. O progresso fica no armazenamento do navegador: não use aba anônima nem limpe os dados do site.

## Verificação automática (sem Godot) — pasta `tools/`

```
python3 -I tools/check_project.py <pasta>   # caminhos, classes, métodos, sinais, tipagem (contra a API do Godot 4.4)
python3 -I tools/check_ids.py <pasta>       # falas, sons, músicas, itens, missões, objetivos, etapas do guia
python3 -I tools/check_texts.py <pasta> <pedido.txt>   # carta e título final, caractere por caractere
gdparse $(find scripts -name '*.gd')        # sintaxe (pip install gdtoolkit)
```
Nada disso executa o jogo. Erros de lógica e de execução só aparecem no Godot.


## Versão v6 (chefe, moradores e visual)
- **Chefe:** o Guardião da Geada só acorda depois que o Guarda Diego explica e a estrada é limpa (5 gelinhos). Sobe do chão com uma conversa, tem 1100 de vida, estilhaços, e chuva de gelo na segunda fase. Ao cair, diz suas últimas palavras.
- **Recompensas das missões secundárias:** pães (+6 de dano), biscoitos (+30 de vida), enfeites (árvore decorada).
- **Novos moradores:** Maria de Jesus (floresta, oeste), Vovô Geremias (fogueira, leste) e Camille (perto do lago). Três pontos de história no castelo (estandarte, estátua e fonte) que mudam depois da vitória.
- **Visual:** luvas, chapéus, óculos, barbas, aventais, capacete e escudo para cada morador.
- Tecla **B**: álbum de memórias. Textos provisórios em `scripts/data/memories.gd`.
- Não testado no Godot. Em caso de erro, copie o texto do painel Saída.

## Versão v9 (modelos 3D novos)
- `assets/models/characters.glb`: corpo, rosto (olhos grandes, cílios, sobrancelhas, bochechas), cabelo cacheado da Days e cabelo liso e longo da Vanessa. Gerado por `tools/make_characters.py` (Python + numpy) e carregado por `scripts/characters/character_model.gd`.
- Moradores usam o mesmo corpo e rosto, com cabelos simples e acessórios.
- Se o `.glb` não carregar, o jogo usa o modelo antigo automaticamente e escreve um aviso no painel Saída.
- Na primeira abertura no Godot, aguarde a importação do `.glb` (alguns segundos).
