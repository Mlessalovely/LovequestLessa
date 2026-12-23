class_name QuestData
extends RefCounted
## Definição das missões (dados). Os objetivos são sequenciais: o diário mostra o primeiro pendente.
## "kill": id do inimigo cujas derrotas contam para o objetivo. "main": true = história principal.
## "giver"/"where": quem dá a missão e onde ele fica (aparece no guia).

const MAIN_ORDER := ["flor_solsticio", "lanterna_lago", "guardiao_geada"]
const SIDE_ORDER := ["paes_quentinhos", "gelinhos_estrada", "biscoitos", "enfeites_arvore"]
const ORDER := ["flor_solsticio", "lanterna_lago", "guardiao_geada", "paes_quentinhos", "gelinhos_estrada", "biscoitos", "enfeites_arvore"]

const QUESTS := {
	"flor_solsticio": {
		"title": "A Flor do Solstício",
		"main": true,
		"giver": "Mirian",
		"where": "estufa, a nordeste da vila",
		"summary": "Para forjar a Espada de Azevinho, a Mirian precisa de Flores-de-Geada, que crescem na Clareira Gelada, ao sul da vila.",
		"xp": 150,
		"objectives": [
			{"id": "flores", "text": "Colher Flores-de-Geada na Clareira Gelada", "target": 3},
			{"id": "entregar", "text": "Levar as flores à Mirian", "target": 1},
		],
	},
	"lanterna_lago": {
		"title": "A Lanterna do Lago",
		"main": true,
		"giver": "Pescador Edmar",
		"where": "casa de pedra, a sudeste da vila",
		"summary": "O pescador Edmar guarda a Lanterna Eterna, mas gelinhos congelaram o caminho até o lago. Afaste-os para ganhar a lanterna.",
		"xp": 120,
		"objectives": [
			{"id": "gelinhos", "text": "Afastar gelinhos perto do lago", "target": 3, "kill": "gelinho"},
			{"id": "entregar", "text": "Voltar ao pescador Edmar", "target": 1},
		],
	},
	"guardiao_geada": {
		"title": "O Guardião da Geada",
		"main": true,
		"giver": "Mirian",
		"where": "estufa, a nordeste da vila",
		"summary": "Uma criatura de gelo roubou a magia da Árvore das Luzes e se escondeu no Castelo das Luzes, a noroeste. Com a espada e a lanterna, enfrente-a.",
		"xp": 300,
		"objectives": [
			{"id": "castelo", "text": "Chegar ao Castelo das Luzes", "target": 1},
			{"id": "estrada", "text": "Ajudar o Guarda Diego a limpar a estrada do castelo", "target": 1},
			{"id": "guardiao", "text": "Derrotar o Guardião da Geada", "target": 1, "kill": "guardiao_geada"},
			{"id": "arvore", "text": "Voltar à grande árvore da vila", "target": 1},
		],
	},
	"paes_quentinhos": {
		"title": "Pães Quentinhos",
		"main": false,
		"giver": "Pedro Erick, o padeiro",
		"where": "barraca de pães, na praça da vila",
		"summary": "O padeiro Pedro Erick separou uma sacola de pães e quer que ela chegue à mesa montada na margem norte do lago. Recompensa: +6 de dano para sempre.",
		"xp": 70,
		"objectives": [
			{"id": "entregar", "text": "Deixar a sacola de pães na mesa à beira do lago", "target": 1},
		],
	},
	"gelinhos_estrada": {
		"title": "Estrada Livre",
		"main": false,
		"giver": "Guarda Diego",
		"where": "estrada do Castelo das Luzes, a noroeste",
		"unlock": "flor_solsticio",
		"summary": "Gelinhos assustam quem passa pela estrada do castelo. O Guarda Diego pediu que cinco deles sejam afastados. Sem isso, o caminho até o Guardião não abre.",
		"xp": 100,
		"objectives": [
			{"id": "gelinhos", "text": "Afastar gelinhos perto do castelo", "target": 5, "kill": "gelinho"},
			{"id": "entregar", "text": "Voltar ao Guarda Diego", "target": 1},
		],
	},
	"enfeites_arvore": {
		"title": "Enfeites para a Árvore",
		"main": false,
		"giver": "Prefeita Zenetinha",
		"where": "praça, perto da grande árvore",
		"summary": "A grande árvore da vila está pelada demais para a festa. A Prefeita Zenetinha pediu 8 enfeites, espalhados pelo mapa, para pendurar nela. Recompensa: a árvore, e a sala do final, ficam enfeitadas.",
		"xp": 110,
		"objectives": [
			{"id": "enfeites", "text": "Achar enfeites pelo mapa e pendurá-los na árvore", "target": 8},
		],
	},
	"biscoitos": {
		"title": "Biscoitos de Gengibre",
		"main": false,
		"giver": "Vovó Lindalva",
		"where": "perto das casas, a sudoeste da praça",
		"summary": "Vovó Lindalva esqueceu canela, cravo e gengibre pela floresta, perto da vila. Sem eles, não há biscoitos para a festa. Recompensa: +30 de vida máxima para sempre.",
		"xp": 90,
		"objectives": [
			{"id": "ingredientes", "text": "Encontrar canela, cravo e gengibre", "target": 3},
			{"id": "entregar", "text": "Levar os ingredientes à Vovó Lindalva", "target": 1},
		],
	},
}


static func title(id: String) -> String:
	return QUESTS[id]["title"]


static func is_main(id: String) -> bool:
	return bool(QUESTS[id].get("main", false))


static func objectives(id: String) -> Array:
	return QUESTS[id]["objectives"]


static func target(id: String, objective_id: String) -> int:
	for o in QUESTS[id]["objectives"]:
		if o["id"] == objective_id:
			return int(o["target"])
	return 1
