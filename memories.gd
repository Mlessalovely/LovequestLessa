class_name Memories
extends RefCounted
## Textos "fofos" do jogo: os 12 bilhetes da Days (um em cada presente) e as fotos do álbum.
## EDITE AQUI para trocar pelos detalhes reais de vocês duas. Pode mudar à vontade:
## - GIFT_NOTES: exatamente 12 textos, na ordem em que a Vanessa encontra os presentes.
## - ALBUM: uma foto para cada segredo (chave = id do segredo). "tint" é só a cor da foto.

const GIFT_NOTES := [
	"Se você achou este bilhete, é porque está explorando de olhos abertos. É uma das coisas que eu mais gosto em você.",
	"Hoje eu fiquei pensando em como as melhores partes dos meus dias têm o seu nome.",
	"Você me faz rir até nos dias em que eu achava que não ia rir.",
	"Obrigada por ser calma quando eu me enrolo.",
	"Eu gosto do nosso jeito de ser. Do jeito bobo, do jeito quieto, de todos.",
	"Se este jogo fosse só a gente andando na neve, eu ainda ia achar a melhor aventura.",
	"Prometo não reclamar do frio. Só um pouquinho.",
	"Eu gosto de te ver concentrada, mesmo quando você finge que não está.",
	"A gente não precisa de grandes coisas. Um café quente e você já resolve o meu dia.",
	"Cada cantinho deste mundo foi pensado com você na cabeça.",
	"Falta pouco para o fim da aventura. Mas a melhor parte continua sendo andar do seu lado.",
	"Você achou todos. Então este é só para dizer: obrigada por existir na minha vida.",
]

const ALBUM_ORDER := ["cafe_manha", "camisa", "banco", "caixa", "quadro"]

const ALBUM := {
	"cafe_manha": {
		"title": "Café da manhã no lago",
		"caption": "Uma mesa posta para duas, com vista para o gelo.",
		"tint": Color(0.95, 0.78, 0.55),
	},
	"camisa": {
		"title": "O varal da camisa listrada",
		"caption": "Algumas coisas ficam por perto muito mais tempo do que a gente imagina.",
		"tint": Color(0.60, 0.72, 0.95),
	},
	"banco": {
		"title": "O banco das lanternas",
		"caption": "A neve parou quando a gente ficou quieta.",
		"tint": Color(1.0, 0.85, 0.45),
	},
	"caixa": {
		"title": "A caixa escondida",
		"caption": "Algumas coisas a gente abre só na hora certa.",
		"tint": Color(0.80, 0.60, 0.70),
	},
	"quadro": {
		"title": "O quadro da estufa",
		"caption": "Tudo cresce com paciência.",
		"tint": Color(0.55, 0.85, 0.65),
	},
}
