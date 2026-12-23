class_name Items
extends RefCounted
## Catálogo de itens do jogo (dados). Para criar um item novo, adicione uma entrada aqui.

const DATA := {
	"flor_geada": {
		"name": "Flor-de-Geada",
		"desc": "Uma flor azul que brilha no frio. A Mirian diz que ela guarda a luz do solstício.",
		"kind": "Missão",
	},
	"sacola_paes": {
		"name": "Sacola de pães",
		"desc": "Cheirosa e ainda quentinha. Foi feita para ser entregue à beira do lago.",
		"kind": "Missão",
	},
	"chocolate_quente": {
		"name": "Chocolate quente",
		"desc": "Restaura 40 de vida. Aperte R para beber.",
		"kind": "Consumível",
	},
	"espada_azevinho": {
		"name": "Espada de Azevinho",
		"desc": "Lâmina esverdeada, cabo vermelho. Equipada: +10 de dano.",
		"kind": "Equipamento",
	},
	"nucleo_gelido": {
		"name": "Núcleo gélido",
		"desc": "O coração do Guardião da Geada. Já não brilha, mas ainda está frio.",
		"kind": "Troféu",
	},
	"lanterna_eterna": {
		"name": "Lanterna Eterna",
		"desc": "Era do avô do pescador Edmar. Nunca apagou em cem invernos.",
		"kind": "Missão",
	},
	"enfeite": {
		"name": "Enfeite de Natal",
		"desc": "Uma bolinha brilhante, perfeita para a grande árvore da vila. Pendure-a lá.",
		"kind": "Missão",
	},
	"canela": {
		"name": "Canela",
		"desc": "Um feixe de paus de canela. Cheira a biscoito de Natal.",
		"kind": "Missão",
	},
	"cravo": {
		"name": "Cravo-da-índia",
		"desc": "Pequenos botões escuros e perfumados.",
		"kind": "Missão",
	},
	"gengibre": {
		"name": "Gengibre",
		"desc": "Uma raiz firme e picante, ótima para biscoitos.",
		"kind": "Missão",
	},
	"caixa_amanhas": {
		"name": "Caixa dos Nossos Amanhãs",
		"desc": "Um presente de Days. Abra com cuidado.",
		"kind": "Especial",
	},
	"carta_selada": {
		"name": "Carta selada",
		"desc": "Ainda não é hora de abrir.",
		"kind": "Especial",
	},
}

const HEAL_CHOCOLATE := 40.0


static func item_name(id: String) -> String:
	if DATA.has(id):
		return DATA[id]["name"]
	return id


static func item_desc(id: String) -> String:
	if DATA.has(id):
		return DATA[id]["desc"]
	return ""


static func item_kind(id: String) -> String:
	if DATA.has(id):
		return DATA[id]["kind"]
	return ""
