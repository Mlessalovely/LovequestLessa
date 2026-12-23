class_name QuestGuide
extends RefCounted
## Guia da história principal. A etapa atual é calculada a partir do estado das missões e
## de alguns marcadores do save, sem guardar nada novo. Alimenta o HUD (seta e distância),
## o mapa (ponto dourado), o diário (aba Guia), a tecla H e as dicas da Days.
## Coordenadas: x leste (+) / oeste (-), z sul (+) / norte (-).

const TREE := Vector2(0.0, 0.0)
const DALVA := Vector2(-6.5, -3.5)
const HERA_HOUSE := Vector2(29.0, -29.0)
const TOBIAS := Vector2(-10.5, 10.5)
const PIP := Vector2(8.5, -4.0)
const CORA := Vector2(-16.0, -14.0)
const OTAVIO := Vector2(68.5, 70.5)
const BENTO := Vector2(-139.7, -134.8)
const LIA := Vector2(-70.0, -25.0)
const AURELIO := Vector2(90.0, -60.0)
const MEL := Vector2(80.0, 40.0)
const CLEARING := Vector2(-16.0, 95.0)
const LAKE_CAMP := Vector2(95.0, 115.0)
const CASTLE_GATE := Vector2(-142.0, -142.0)
const ARENA := Vector2(-131.6, -131.6)

## Personagens importantes e onde encontrá-los (para o mapa).
const NPC_SITES := [
	{"name": "Zenetinha", "pos": DALVA},
	{"name": "Mirian", "pos": HERA_HOUSE},
	{"name": "Pedro Erick", "pos": TOBIAS},
	{"name": "Lindalva", "pos": CORA},
	{"name": "Edmar", "pos": OTAVIO},
	{"name": "Diego", "pos": BENTO},
	{"name": "Maria de Jesus", "pos": LIA},
	{"name": "Vovô Geremias", "pos": AURELIO},
	{"name": "Camille", "pos": MEL},
]

## Etapas da história principal, em ordem. step_done() diz quando cada uma termina.
const STEPS := [
	{"id": "dalva", "text": "Converse com a Prefeita Zenetinha", "place": "na praça da vila", "pos": DALVA},
	{"id": "hera", "text": "Encontre a Mirian", "place": "na estufa, a nordeste da vila", "pos": HERA_HOUSE},
	{"id": "flores", "text": "Colha 3 Flores-de-Geada", "place": "na Clareira Gelada, ao sul da vila", "pos": CLEARING},
	{"id": "forja", "text": "Leve as flores à Mirian", "place": "na estufa, a nordeste da vila", "pos": HERA_HOUSE},
	{"id": "otavio", "text": "Fale com o pescador Edmar", "place": "na casa de pedra, a sudeste da vila", "pos": OTAVIO},
	{"id": "lanterna", "text": "Afaste 3 gelinhos perto do lago", "place": "acampamento de gelinhos, ao sul do lago", "pos": LAKE_CAMP},
	{"id": "lanterna_entrega", "text": "Volte ao pescador Edmar", "place": "na casa de pedra, a sudeste da vila", "pos": OTAVIO},
	{"id": "hera_final", "text": "Fale com a Mirian sobre o castelo", "place": "na estufa, a nordeste da vila", "pos": HERA_HOUSE},
	{"id": "castelo", "text": "Vá ao Castelo das Luzes", "place": "a noroeste, no fim da trilha de neve batida", "pos": CASTLE_GATE},
	{"id": "estrada", "text": "Ajude o Guarda Diego a limpar a estrada", "place": "junto ao portão do castelo, a noroeste", "pos": BENTO},
	{"id": "guardiao", "text": "Derrote o Guardião da Geada", "place": "no pátio do castelo", "pos": ARENA},
	{"id": "arvore", "text": "Volte à grande árvore da vila", "place": "no centro da vila, onde Days espera", "pos": TREE},
]


static func step_done(id: String) -> bool:
	var a := Quests.MAIN_QUEST
	var b := Quests.LANTERN_QUEST
	var c := Quests.FINAL_QUEST
	match id:
		"dalva":
			return GameState.get_flag("met_dalva") or Quests.state(a) != "inactive"
		"hera":
			return Quests.state(a) != "inactive"
		"flores":
			return Quests.is_done(a) or Quests.objective_done(a, "flores")
		"forja":
			return Quests.is_done(a)
		"otavio":
			return Quests.state(b) != "inactive"
		"lanterna":
			return Quests.is_done(b) or Quests.objective_done(b, "gelinhos")
		"lanterna_entrega":
			return Quests.is_done(b)
		"hera_final":
			return Quests.state(c) != "inactive"
		"castelo":
			return Quests.is_done(c) or Quests.objective_done(c, "castelo")
		"estrada":
			return Quests.is_done(c) or Quests.objective_done(c, "estrada")
		"guardiao":
			return Quests.is_done(c) or Quests.objective_done(c, "guardiao")
		"arvore":
			return GameState.get_flag("final_seen")
	return false


## A etapa atual: {id, text, place, pos (Vector2, opcional), index, total}.
static func current() -> Dictionary:
	for i in STEPS.size():
		var st: Dictionary = STEPS[i]
		if not step_done(st["id"]):
			var out := st.duplicate()
			out["index"] = i + 1
			out["total"] = STEPS.size()
			return out
	return {
		"id": "livre",
		"text": "A história principal terminou. Explore o mundo, ache os presentes e faça as missões opcionais",
		"place": "",
		"index": STEPS.size(),
		"total": STEPS.size(),
	}


## Frase curta para a tecla H e para as dicas da Days.
static func hint_text() -> String:
	var st := current()
	var place: String = st["place"]
	if place.is_empty():
		return str(st["text"]) + "."
	return "%s, %s." % [st["text"], place]


## Missões opcionais que já podem ser aceitas: id, título, quem dá e onde.
static func available_side() -> Array:
	var out: Array = []
	for id in QuestData.SIDE_ORDER:
		if Quests.state(id) != "inactive":
			continue
		var q: Dictionary = QuestData.QUESTS[id]
		var unlock := String(q.get("unlock", ""))
		if not unlock.is_empty() and not Quests.is_done(unlock):
			continue
		out.append({"id": id, "title": q["title"], "giver": q["giver"], "where": q["where"]})
	return out


## Direção em radianos de um ponto no mundo, relativa à câmera (0 = à frente, positivo = direita).
static func screen_angle(from: Vector2, to: Vector2, camera_yaw: float) -> float:
	var d := to - from
	var forward := Vector2(-sin(camera_yaw), -cos(camera_yaw))
	var right := Vector2(cos(camera_yaw), -sin(camera_yaw))
	return atan2(d.dot(right), d.dot(forward))
