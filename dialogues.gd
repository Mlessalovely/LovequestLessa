class_name Dialogues
extends RefCounted
## Todas as falas do jogo ficam aqui, como dados. Para adicionar uma conversa,
## crie uma nova entrada em LINES e peça a ela pelo id. Use {chave} para trechos
## que mudam (ver get_lines).

const SPEAKER_COLORS := {
	"Vanessa": Color(1.0, 0.58, 0.58),
	"Days": Color(0.55, 0.95, 0.72),
	"Mirian": Color(0.80, 0.66, 1.0),
	"Pedro Erick": Color(1.0, 0.80, 0.50),
	"Letícia": Color(0.65, 0.85, 1.0),
	"Zenetinha": Color(1.0, 0.72, 0.85),
	"Edmar": Color(0.70, 0.85, 0.95),
	"Diego": Color(0.85, 0.85, 0.65),
	"Lindalva": Color(1.0, 0.85, 0.70),
	"Bilhete da Days": Color(1.0, 0.78, 0.88),
	"Guardião": Color(0.65, 0.85, 1.0),
	"Maria de Jesus": Color(0.70, 0.95, 0.70),
	"Geremias": Color(1.0, 0.82, 0.60),
	"Camille": Color(1.0, 0.75, 0.80),
}

const LINES := {
	# ------------------------------------------------------------ Prefeita Zenetinha
	"dalva_first": [
		{"speaker": "Zenetinha", "text": "Bem-vindas à Vila do Solstício! Eu sou a Prefeita Zenetinha. Chegaram na pior noite do ano: a grande Árvore das Luzes está se apagando."},
		{"speaker": "Vanessa", "text": "Vimos de longe. Parecia uma vela no vento."},
		{"speaker": "Zenetinha", "text": "É pior do que parece. Algo roubou a magia da árvore e se escondeu no Castelo das Luzes, a noroeste. Ninguém na vila sabe lutar contra isso."},
		{"speaker": "Days", "text": "Que bom que a gente chegou, então. Digo, que ruim. Que bom."},
		{"speaker": "Zenetinha", "text": "A Mirian sabe como enfrentar a criatura. A estufa dela fica a nordeste da praça. Falem com ela."},
		{"speaker": "Vanessa", "text": "Vamos agora. Obrigada, Prefeita."},
		{"speaker": "Zenetinha", "text": "Se perderem o rumo, aperte H para uma dica. O diário está no Tab e o mapa no M: eu mesma pus uma marca dourada nele."},
	],
	"dalva_wait": [
		{"speaker": "Zenetinha", "text": "Se esquecerem o próximo passo, aperte H. A marca dourada no mapa (tecla M) mostra para onde ir. A vila inteira torce por vocês."},
	],
	"dalva_offer": [
		{"speaker": "Zenetinha", "text": "Antes que esqueça: a grande árvore está pelada demais para uma noite de festa. Os enfeites antigos se perderam quando a magia fugiu."},
		{"speaker": "Zenetinha", "text": "Se encontrarem enfeites brilhando no chão, pelo mapa, pendurem na árvore. Oito deixariam ela linda."},
		{"speaker": "Days", "text": "Caça ao tesouro de Natal. Eu topo."},
		{"speaker": "Vanessa", "text": "Eles brilham no chão. Fácil de achar se a gente andar com atenção."},
	],
	"dalva_enfeites_wait": [
		{"speaker": "Zenetinha", "text": "Os enfeites brilham no chão, pelo mapa inteiro. Quando tiver algum, fale com a árvore, aqui na praça, e pendure."},
	],
	"dalva_party": [
		{"speaker": "Zenetinha", "text": "A árvore brilha! A vila inteira está em festa por causa de vocês. Days foi na frente e espera junto à árvore, com cara de quem tem algo importante a dizer."},
	],
	"dalva_done": [
		{"speaker": "Zenetinha", "text": "Que noite mais bonita. Obrigada, de coração, por salvarem o nosso Natal."},
	],

	# ------------------------------------------------------------ Mirian
	"hera_first": [
		{"speaker": "Mirian", "text": "Ora, ora... duas viajantes na Vila do Solstício, em plena véspera de festa. Sou a Mirian, cuido das plantas daqui."},
		{"speaker": "Vanessa", "text": "Prazer! A Prefeita Zenetinha disse que a senhora sabe o que está acontecendo com a grande árvore."},
		{"speaker": "Mirian", "text": "Sei o suficiente para ficar preocupada. Uma criatura de gelo, o Guardião da Geada, roubou a magia da Árvore das Luzes e se trancou no Castelo das Luzes, a noroeste."},
		{"speaker": "Days", "text": "Eu sabia que aquele castelo tinha cara de problema."},
		{"speaker": "Mirian", "text": "O frio dele só cede ao calor do azevinho. Para forjar uma lâmina de azevinho, preciso de três Flores-de-Geada, que crescem na Clareira Gelada, ao sul da vila."},
		{"speaker": "Vanessa", "text": "Três flores. Parece fácil demais."},
		{"speaker": "Mirian", "text": "A clareira tem moradores, e eles não gostam de visitas. Levem juízo e um casaco quente."},
		{"speaker": "Days", "text": "Ela já tem o casaco. Eu fico com o juízo."},
		{"speaker": "Mirian", "text": "Se esquecerem o caminho, aperte H para uma dica, M para o mapa e Tab para o diário."},
	],
	"hera_active": [
		{"speaker": "Mirian", "text": "A Clareira Gelada fica ao sul, depois da floresta, no fim da trilha de neve batida. Três flores, nada além disso. O ponto dourado no mapa mostra o caminho."},
		{"speaker": "Days", "text": "E se aparecer algo grande e furioso?"},
		{"speaker": "Mirian", "text": "Então vocês terão uma boa história para contar."},
	],
	"hera_turnin": [
		{"speaker": "Mirian", "text": "As flores! Estão brilhando como no dia em que as plantei."},
		{"speaker": "Mirian", "text": "Fiquem um instante... pronto. Esta é a Espada de Azevinho: ela guarda um pouco da luz que vocês trouxeram."},
		{"speaker": "Vanessa", "text": "É linda. E leve."},
		{"speaker": "Mirian", "text": "Agora, o segundo elemento: a Lanterna Eterna do pescador Edmar. A casa dele fica a sudeste da vila, perto da margem oeste do lago. Peçam com educação."},
		{"speaker": "Days", "text": "E se ele não quiser dar?"},
		{"speaker": "Mirian", "text": "Então peçam com muita educação."},
	],
	"hera_wait_lantern": [
		{"speaker": "Mirian", "text": "Com a espada, só falta a lanterna. Edmar mora na casa de pedra a sudeste da vila, perto do lago. É teimoso, mas tem bom coração."},
	],
	"hera_brief": [
		{"speaker": "Mirian", "text": "A Lanterna Eterna! Então temos tudo: a espada que aquece e a luz que não apaga."},
		{"speaker": "Mirian", "text": "Ouçam bem: o Guardião da Geada está no pátio do Castelo das Luzes, a noroeste. Ele é enorme, e os golpes em área dele são avisados por um círculo no chão. Esquivem antes que o círculo feche."},
		{"speaker": "Vanessa", "text": "Esquivar. Anotado."},
		{"speaker": "Days", "text": "Eu fico atrás, atirando luz e dando conselhos que ninguém pediu."},
		{"speaker": "Mirian", "text": "Levem chocolate quente e não tenham vergonha de recuar para respirar. A vila inteira confia em vocês duas."},
	],
	"hera_castle": [
		{"speaker": "Mirian", "text": "O castelo fica a noroeste, no fim da trilha de neve batida. Voltem com a árvore brilhando."},
	],
	"hera_party": [
		{"speaker": "Mirian", "text": "Olhem ao redor! A árvore brilha, a vila canta e eu nem preciso mais regar as flores. Days foi na frente, até a árvore. Tinha o olhar de quem guarda um segredo."},
	],
	"hera_done": [
		{"speaker": "Mirian", "text": "A árvore voltou a brilhar, e a vila voltou a sorrir. Vocês duas são bem-vindas aqui, sempre."},
		{"speaker": "Days", "text": "Sempre é muito tempo. Eu aceito."},
		{"speaker": "Mirian", "text": "Ainda há segredos pelo mundo: presentes escondidos e cantinhos que só quem anda devagar enxerga."},
	],

	# ----------------------------------------------------------- Pescador Edmar
	"otavio_wait": [
		{"speaker": "Edmar", "text": "Hum. Duas forasteiras na minha porta. A minha lanterna só sai da gaveta para quem andou com a Mirian. Voltem quando tiverem a espada de azevinho."},
		{"speaker": "Vanessa", "text": "Entendido. Voltamos logo."},
	],
	"otavio_offer": [
		{"speaker": "Edmar", "text": "Então a Mirian forjou a lâmina! Vocês vêm pela Lanterna Eterna, não é? Era do meu avô e nunca apagou em cem invernos."},
		{"speaker": "Vanessa", "text": "Viemos, sim. A grande árvore precisa dela."},
		{"speaker": "Edmar", "text": "Eu daria agora mesmo, mas gelinhos congelaram o caminho do lago e a lanterna está lá embaixo, na casa de barcos. Eu não ponho o nariz para fora."},
		{"speaker": "Days", "text": "Medo de gelinho? Eles têm olhos de bolinha."},
		{"speaker": "Edmar", "text": "Eles têm dentes de gelo, menina. Afastem três deles e a lanterna é de vocês."},
	],
	"otavio_active": [
		{"speaker": "Edmar", "text": "Os gelinhos rondam a margem do lago, ao sul e a oeste. Três, só três, e a lanterna é de vocês."},
	],
	"otavio_turnin": [
		{"speaker": "Edmar", "text": "Silêncio... nenhum gelinho por perto! Vocês limparam o caminho. Aqui está: a Lanterna Eterna."},
		{"speaker": "Vanessa", "text": "Que bonita. E está quentinha."},
		{"speaker": "Edmar", "text": "Cuide bem dela. Ela só apaga se quem a carrega desistir."},
		{"speaker": "Days", "text": "Então nunca vai apagar. A Vanessa não sabe desistir."},
	],
	"otavio_done": [
		{"speaker": "Edmar", "text": "Boa caçada, moças. E levem a lanterna ao castelo, a noroeste."},
	],

	# -------------------------------------------------------------- Guarda Diego
	"bento_offer": [
		{"speaker": "Diego", "text": "Alto lá! Sou o Guarda Diego, e este é o último posto antes do Castelo das Luzes. Ninguém passa por aqui sem eu saber."},
		{"speaker": "Vanessa", "text": "Viemos da vila. A Árvore das Luzes está se apagando, e dizem que a causa está no castelo."},
		{"speaker": "Diego", "text": "Está mesmo. Há três noites o pátio ficou branco de geada, a torre apagou e uma coisa enorme acordou lá dentro. Chamamos de Guardião da Geada."},
		{"speaker": "Days", "text": "Ele tem nome e tudo?"},
		{"speaker": "Diego", "text": "Tem. Quem tentou chegar perto voltou congelado até o nariz. A estrada está cheia de gelinhos, que são os filhotes dele. Afastem cinco e eu abro o caminho para o pátio."},
		{"speaker": "Diego", "text": "E guardem isto: os golpes grandes dele vêm com um círculo no chão. Quando o círculo aparecer, esquivem."},
	],
	"bento_active": [
		{"speaker": "Diego", "text": "Cinco gelinhos, lembrem. Eles rondam a estrada e as colinas ao redor do castelo."},
	],
	"bento_turnin": [
		{"speaker": "Diego", "text": "A estrada está livre! Peguem estes dois chocolates quentes, do estoque da guarda. Vão precisar."},
		{"speaker": "Diego", "text": "O pátio fica logo ali, depois do portão. Quando entrarem, o Guardião vai sentir. Boa sorte, e não esqueçam do círculo no chão."},
		{"speaker": "Vanessa", "text": "Obrigada, Diego. Vamos trazer a luz de volta."},
	],
	"bento_done": [
		{"speaker": "Diego", "text": "O pátio fica logo ali. Quando o Guardião aparecer, lembrem: esquivem do círculo no chão."},
	],

	# ---------------------------------------------------------------- Vovó Lindalva
	"cora_offer": [
		{"speaker": "Lindalva", "text": "Ai, minha memória! Eu ia assar biscoitos de gengibre para a festa e deixei três ingredientes pela floresta: canela, cravo e gengibre."},
		{"speaker": "Vanessa", "text": "Onde, mais ou menos?"},
		{"speaker": "Lindalva", "text": "Perto da vila: um a oeste, um a sudoeste e um ao sul, entre as árvores. Procurem um brilho quentinho, cor de especiaria."},
		{"speaker": "Days", "text": "Eu ajudo comendo os biscoitos."},
		{"speaker": "Lindalva", "text": "Combinado! Quem ajuda, come."},
	],
	"cora_active": [
		{"speaker": "Lindalva", "text": "Canela, cravo e gengibre, tudo perto da vila. Se perderem o rumo, o mapa mostra o caminho."},
	],
	"cora_turnin": [
		{"speaker": "Lindalva", "text": "Os três! Os biscoitos vão ficar perfeitos. Levem estes dois chocolates quentes, sem pressa."},
		{"speaker": "Days", "text": "E o biscoito?"},
		{"speaker": "Lindalva", "text": "Ainda está no forno, menina. Paciência."},
	],
	"cora_done": [
		{"speaker": "Lindalva", "text": "Os biscoitos já estão no forno. A casa inteira cheira a Natal."},
	],
	"cora_party": [
		{"speaker": "Lindalva", "text": "A vila está um sonho, e meus biscoitos estão voando! Aproveitem, meninas."},
	],

	# ------------------------------------------------------ comemoração da vila
	"tobias_party": [
		{"speaker": "Pedro Erick", "text": "O pão nunca vendeu tanto! A vila inteira está na rua, e a árvore brilhando lá no meio."},
	],
	"pip_party": [
		{"speaker": "Letícia", "text": "A árvore voltou a brilhar! Eu vi tudo daqui! Foi a coisa mais bonita que eu já vi!"},
	],

	# ------------------------------------------------------- Days, junto à árvore
	"days_arvore": [
		{"speaker": "Days", "text": "Você voltou. Eu estava contando os minutos... e perdi a conta duas vezes."},
		{"speaker": "Vanessa", "text": "Eu disse que voltava."},
		{"speaker": "Days", "text": "Disse. Mesmo assim, eu fiquei com o coração na boca."},
		{"speaker": "Vanessa", "text": "Olha a árvore. Está brilhando como nunca."},
		{"speaker": "Days", "text": "A vila inteira está em festa por causa de vocês, quer dizer, de você. Mas hoje eu queria fazer uma coisa só nossa."},
		{"speaker": "Days", "text": "Eu guardei isso por muito tempo. Chama-se a Caixa dos Nossos Amanhãs."},
		{"speaker": "Vanessa", "text": "Nossos amanhãs?"},
		{"speaker": "Days", "text": "Abre. Devagar. E não se assusta com o que vir."},
	],

	# ----------------------------------------------------------------- Pedro Erick
	"tobias_offer": [
		{"speaker": "Pedro Erick", "text": "Pão quentinho, saindo do forno! Ah, vocês chegaram em boa hora. Separei uma sacola de pães e esqueci de entregar."},
		{"speaker": "Vanessa", "text": "Entregar onde?"},
		{"speaker": "Pedro Erick", "text": "Numa mesinha de café da manhã, na margem norte do lago, a leste. Alguém a armou lá e não apareceu ninguém para cuidar do pão."},
		{"speaker": "Days", "text": "Pão sozinho num lago congelado. A história mais triste que ouvi hoje."},
		{"speaker": "Pedro Erick", "text": "Levem a sacola e deixem sobre a mesa. Eu agradeço, e o pão também."},
	],
	"tobias_active": [
		{"speaker": "Pedro Erick", "text": "A mesa fica na margem norte do lago, a leste daqui. O pão esfria rápido, hein!"},
	],
	"tobias_done": [
		{"speaker": "Pedro Erick", "text": "Então o pão chegou ao destino! Eu sabia que podia contar com vocês."},
		{"speaker": "Days", "text": "Com pão, a gente sempre se entende."},
	],

	# -------------------------------------------------------------------- Letícia
	"pip_hint": [
		{"speaker": "Letícia", "text": "Você é a Vanessa, né? Todo mundo na vila comenta das viajantes de casaco vermelho!"},
		{"speaker": "Letícia", "text": "Dizem que alguém escondeu presentes por todo o mundo. Você já achou {n} de {t}?"},
		{"speaker": "Letícia", "text": "Procure as colunas de luz dourada! Dá para ver de longe, mesmo de noite."},
		{"speaker": "Days", "text": "Uma criança que dá dicas de graça. Eu gosto dela."},
	],
	"pip_done": [
		{"speaker": "Letícia", "text": "Você achou TODOS os presentes?! Eu sabia! Eu sabia!"},
		{"speaker": "Days", "text": "Nunca duvidei. Quer dizer, duvidei um pouquinho."},
	],

	# ----------------------------------------------------------- segredos (E7)
	"egg_cafe": [
		{"speaker": "Vanessa", "text": "Uma mesa de café da manhã armada na margem de um lago congelado. Quem faria isso?"},
		{"speaker": "Days", "text": "Pão, duas xícaras fumegando... e ninguém por perto."},
		{"speaker": "Days", "text": "Sabe o que é engraçado? Pão com café sempre parece começo de alguma coisa."},
		{"speaker": "Vanessa", "text": "Começo de dia, no mínimo."},
		{"speaker": "Days", "text": "Também."},
	],
	"egg_cafe_deliver": [
		{"speaker": "Vanessa", "text": "Sacola de pães entregue. Agora a mesa parece completa."},
		{"speaker": "Days", "text": "Duas xícaras fumegando, pão quentinho... e ninguém por perto."},
		{"speaker": "Days", "text": "Sabe o que é engraçado? Pão com café sempre parece começo de alguma coisa."},
		{"speaker": "Vanessa", "text": "Começo de dia, no mínimo."},
		{"speaker": "Days", "text": "Também."},
	],
	"egg_camisa": [
		{"speaker": "Vanessa", "text": "Roupa no varal, em pleno inverno? Alguém tem coragem."},
		{"speaker": "Days", "text": "Camisa de listras azul, vermelha e branca... e um short preto."},
		{"speaker": "Days", "text": "Isso tem cara de manhã de sábado."},
		{"speaker": "Vanessa", "text": "Por que você está me olhando assim?"},
		{"speaker": "Days", "text": "Por nada. Por nada mesmo."},
	],
	"egg_quadro": [
		{"speaker": "Vanessa", "text": "Rotação de culturas, balanço hídrico, pH do solo... isso aqui é praticamente a minha vida."},
		{"speaker": "Days", "text": "Eu sei. De tanto ouvir você explicar, até eu passaria na prova."},
		{"speaker": "Vanessa", "text": "Você passaria, é? Quero ver."},
		{"speaker": "Days", "text": "Eu fico na torcida. É o que eu faço de melhor."},
	],
	"egg_caixa": [
		{"speaker": "Days", "text": "Uma caixa escondida atrás da casa. E dentro... uma carta, selada com cera."},
		{"speaker": "Vanessa", "text": "Guarda isso com cuidado. Algumas coisas a gente abre só na hora certa."},
		{"speaker": "Days", "text": "...Combinado."},
	],
	"egg_caixa_vazia": [
		{"speaker": "Vanessa", "text": "A caixa está vazia agora. Só ficou o cheiro de madeira e de segredo."},
	],
	"egg_banco": [
		{"speaker": "Vanessa", "text": "Vem cá. Senta um pouquinho comigo."},
		{"speaker": "Days", "text": "A neve parou. Reparou? Ela para quando a gente fica quieta."},
		{"speaker": "Vanessa", "text": "Então vamos ficar quietas."},
	],
	"egg_banco_fim": [
		{"speaker": "Days", "text": "Esse silêncio é bom."},
	],
	"guardiao_intro": [
		{"speaker": "Guardião", "text": "Quem ousa pisar no meu inverno?"},
		{"speaker": "Vanessa", "text": "Viemos buscar a magia da Árvore das Luzes. Devolva."},
		{"speaker": "Guardião", "text": "A magia é minha agora. Todo ano a vila acende uma árvore e esquece quem vigia o escuro. Eu só quis um pouco de calor."},
		{"speaker": "Days", "text": "Então peça com educação. Roubar nunca foi um bom começo."},
		{"speaker": "Guardião", "text": "Calor se tira. Preparem-se!"},
	],
	"guardiao_derrota": [
		{"speaker": "Guardião", "text": "A luz... continua quente. Tão quente..."},
		{"speaker": "Vanessa", "text": "É por isso que ela é para dividir."},
		{"speaker": "Guardião", "text": "Levem de volta. Quem sabe, no próximo Natal, alguém acenda uma vela para mim também."},
		{"speaker": "Days", "text": "Prometo. A gente acende."},
	],
	"lia_hint": [
		{"speaker": "Maria de Jesus", "text": "Eu corto lenha aqui na Floresta dos Sussurros há anos. Ela fala baixinho, mas quem escuta acha coisa boa."},
		{"speaker": "Maria de Jesus", "text": "Presentes brilhando no meio das árvores, nas pedras e perto da água. Você já achou {n} de {t}. Procure onde a luz dourada sobe."},
		{"speaker": "Days", "text": "Cada um deles guarda um bilhete, sabia? Não deixe nenhum para trás."},
	],
	"lia_done": [
		{"speaker": "Maria de Jesus", "text": "Todos os presentes! A floresta nunca esteve tão contente. Dizem que quem acha todos vê algo especial na noite de Natal."},
	],
	"lia_party": [
		{"speaker": "Maria de Jesus", "text": "Lá na floresta dá para ver a árvore da vila brilhando. Vim descansar um pouco a machadinha."},
	],
	"aurelio_story": [
		{"speaker": "Geremias", "text": "Sentem, sentem. Esta fogueira tem mais história que o castelo inteiro."},
		{"speaker": "Geremias", "text": "Dizem que o Guardião da Geada era um vigia do castelo, muito antes de mim. Passou tantos invernos sozinho que o frio entrou nele."},
		{"speaker": "Vanessa", "text": "Então ele não nasceu mau."},
		{"speaker": "Geremias", "text": "Ninguém nasce. Só fica sem ninguém por tempo demais. Levem calor quando forem lá. Às vezes é isso que derrete o gelo."},
	],
	"aurelio_done": [
		{"speaker": "Geremias", "text": "O vento mudou de cheiro. Alguém levou calor ao castelo. Eu sabia que eram vocês duas."},
	],
	"aurelio_party": [
		{"speaker": "Geremias", "text": "Já contei essa história três vezes hoje e a vila quer mais uma. Vida boa essa."},
	],
	"mel_talk": [
		{"speaker": "Camille", "text": "Eu venho aqui ver o lago congelar. Ele estala baixinho quando a noite esfria."},
		{"speaker": "Camille", "text": "Se um dia quiserem sentar e olhar a água sem pressa, tem um banco bom do outro lado. Dizem que ele guarda segredos."},
		{"speaker": "Days", "text": "Tudo guarda um pouco, se a gente ficar quieta tempo suficiente."},
	],
	"mel_party": [
		{"speaker": "Camille", "text": "Do lago dá para ver as luzes da árvore refletidas no gelo. Parece que tem duas árvores!"},
	],
	"castelo_estandarte": [
		{"speaker": "Vanessa", "text": "Um estandarte rasgado. Ainda dá para ver um sol bordado nele."},
		{"speaker": "Days", "text": "O Castelo das Luzes. Antes de congelar, ele acendia todas as lanternas da vila ao mesmo tempo."},
	],
	"castelo_estandarte_depois": [
		{"speaker": "Vanessa", "text": "O estandarte está inteiro de novo. O sol bordado brilha."},
	],
	"castelo_estatua": [
		{"speaker": "Vanessa", "text": "Uma estátua de um vigia. Está coberta de gelo, e a mão estendida parece segurar algo."},
		{"speaker": "Days", "text": "Uma lanterna, talvez. Ele devia esperar alguém voltar."},
	],
	"castelo_estatua_depois": [
		{"speaker": "Vanessa", "text": "O gelo derreteu. Agora a estátua segura uma lanterna acesa."},
		{"speaker": "Days", "text": "Alguém voltou, afinal."},
	],
	"castelo_fonte": [
		{"speaker": "Vanessa", "text": "A fonte está congelada no meio de um jato d'água. Parece uma flor de vidro."},
	],
	"castelo_fonte_depois": [
		{"speaker": "Vanessa", "text": "A água voltou a correr na fonte. Dá para ouvir o barulhinho."},
	],
	"castelo_portao": [
		{"speaker": "Vanessa", "text": "Os portões estão selados por dentro. Dá para ver uma luz fraca lá no alto."},
		{"speaker": "Days", "text": "Dá para sentir o frio vindo lá de dentro. O Guardião da Geada está no pátio, logo à frente."},
	],
}


## Devolve as falas de uma conversa, trocando {chave} pelos valores de `subs`.
static func get_lines(id: String, subs: Dictionary = {}) -> Array:
	if not LINES.has(id):
		return []
	var out: Array = []
	for line in LINES[id]:
		var text: String = line["text"]
		for k in subs:
			text = text.replace("{%s}" % k, str(subs[k]))
		out.append({"speaker": line["speaker"], "text": text})
	return out
