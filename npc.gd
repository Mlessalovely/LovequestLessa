class_name Npc
extends Interactable
## NPC da vila: conversa com a tecla E. A aparência vem das propriedades abaixo e o
## que ele diz depende do estado das missões (ver interact). Ids: "dalva", "hera", "otavio", "bento", "cora", "tobias", "pip".

var npc_id := "hera"
var display_name := "Mirian"
var face_yaw := 0.0
var model_scale := 1.0
var skin := Color(0.80, 0.62, 0.50)
var coat := Color(0.38, 0.22, 0.45)
var trim := Color(0.92, 0.86, 0.70)
var scarf := Color(0.85, 0.65, 0.20)
var hair := Color(0.74, 0.74, 0.80)
var label_color := Color(0.85, 0.72, 1.0)
var interact_radius := 3.2
var hair_style := ""
var look := ""

var _model: CharacterModel


func _ready() -> void:
	super()
	prompt = "Conversar"
	radius = interact_radius

	_model = CharacterModel.new()
	_model.rotation.y = face_yaw
	_model.scale = Vector3.ONE * model_scale
	add_child(_model)
	_model.build(false, skin, coat, trim, scarf, hair, hair_style)
	if look != "":
		_model.apply_look(look)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4 * model_scale
	cap.height = 1.8 * model_scale
	cs.shape = cap
	cs.position = Vector3(0, 0.9 * model_scale, 0)
	body.add_child(cs)
	add_child(body)

	var label := Label3D.new()
	label.text = display_name
	label.font_size = 48
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = label_color
	label.outline_size = 10
	label.position = Vector3(0, 2.35 * model_scale, 0)
	label.visibility_range_end = 25.0
	add_child(label)


func _process(delta: float) -> void:
	_model.animate(delta, 0.0, false)


func interact(who: Node3D) -> void:
	var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
	if box == null or box.is_active():
		return
	var dir := who.global_position - global_position
	_model.rotation.y = atan2(dir.x, dir.z)

	var id := ""
	var subs := {}
	var on_done := Callable()
	var party: bool = bool(GameState.get_flag("tree_restored")) and not bool(GameState.get_flag("final_seen"))
	var finished: bool = bool(GameState.get_flag("final_seen"))
	match npc_id:
		"dalva":
			if party:
				id = "dalva_party"
			elif finished:
				id = "dalva_done"
			elif GameState.get_flag("met_dalva"):
				if Quests.is_active("enfeites_arvore"):
					id = "dalva_enfeites_wait"
				elif Quests.state("enfeites_arvore") == "inactive":
					id = "dalva_offer"
					on_done = Quests.start.bind("enfeites_arvore")
				else:
					id = "dalva_wait"
			else:
				id = "dalva_first"
				on_done = _meet_dalva
		"hera":
			var a := Quests.MAIN_QUEST
			var b := Quests.LANTERN_QUEST
			var c := Quests.FINAL_QUEST
			if party:
				id = "hera_party"
			elif Quests.is_done(c) or finished:
				id = "hera_done"
			elif Quests.is_active(c):
				id = "hera_castle"
			elif Quests.is_done(a) and Quests.is_done(b):
				id = "hera_brief"
				on_done = _start_final_quest
			elif Quests.is_done(a):
				id = "hera_wait_lantern"
			elif Quests.is_active(a):
				if Quests.objective_done(a, "flores"):
					id = "hera_turnin"
					on_done = _finish_flower_quest
				else:
					id = "hera_active"
			else:
				id = "hera_first"
				on_done = _start_main_quest
		"otavio":
			var b := Quests.LANTERN_QUEST
			if Quests.is_done(b):
				id = "otavio_done"
			elif Quests.is_active(b):
				if Quests.objective_done(b, "gelinhos"):
					id = "otavio_turnin"
					on_done = _finish_lantern_quest
				else:
					id = "otavio_active"
			elif Quests.is_done(Quests.MAIN_QUEST):
				id = "otavio_offer"
				on_done = Quests.start.bind(b)
			else:
				id = "otavio_wait"
		"bento":
			var q := "gelinhos_estrada"
			if Quests.is_done(q):
				id = "bento_done"
			elif Quests.is_active(q):
				if Quests.objective_done(q, "gelinhos"):
					id = "bento_turnin"
					on_done = _finish_road_quest
				else:
					id = "bento_active"
			else:
				id = "bento_offer"
				on_done = Quests.start.bind(q)
		"cora":
			var q := "biscoitos"
			if party:
				id = "cora_party"
			elif Quests.is_done(q):
				id = "cora_done"
			elif Quests.is_active(q):
				if Quests.objective_done(q, "ingredientes"):
					id = "cora_turnin"
					on_done = _finish_cookie_quest
				else:
					id = "cora_active"
			else:
				id = "cora_offer"
				on_done = Quests.start.bind(q)
		"tobias":
			if party:
				id = "tobias_party"
			elif Quests.is_done("paes_quentinhos"):
				id = "tobias_done"
			elif Quests.is_active("paes_quentinhos"):
				id = "tobias_active"
			else:
				id = "tobias_offer"
				on_done = _start_bread_quest
		"pip":
			if party:
				id = "pip_party"
			elif GameState.gift_count() >= GameState.TOTAL_GIFTS:
				id = "pip_done"
			else:
				id = "pip_hint"
				subs = {"n": GameState.gift_count(), "t": GameState.TOTAL_GIFTS}
		"lia":
			id = "lia_party" if party else ("lia_done" if GameState.gift_count() >= GameState.TOTAL_GIFTS else "lia_hint")
			subs = {"n": GameState.gift_count(), "t": GameState.TOTAL_GIFTS}
		"aurelio":
			id = "aurelio_party" if party else ("aurelio_done" if bool(GameState.get_flag("tree_restored")) else "aurelio_story")
		"mel":
			id = "mel_party" if party else "mel_talk"
	if id.is_empty():
		return
	box.start(Dialogues.get_lines(id, subs), on_done)
	super(who)


func _meet_dalva() -> void:
	GameState.set_flag("met_dalva", true)
	EventBus.toast.emit("Guia atualizado: procure a Mirian")
	EventBus.save_requested.emit()


func _start_main_quest() -> void:
	GameState.set_flag("met_dalva", true)
	Quests.start(Quests.MAIN_QUEST)


func _start_final_quest() -> void:
	Quests.start(Quests.FINAL_QUEST)


func _start_bread_quest() -> void:
	Quests.start("paes_quentinhos")
	GameState.add_item("sacola_paes")
	EventBus.toast.emit("Você recebeu: Sacola de pães")


## Entrega das flores: a Mirian forja a Espada de Azevinho (a árvore só volta a brilhar no fim).
func _finish_flower_quest() -> void:
	var qid := Quests.MAIN_QUEST
	Quests.add_progress(qid, "entregar")
	Quests.complete(qid)
	GameState.remove_item("flor_geada", GameState.item_count("flor_geada"))
	GameState.add_item("espada_azevinho")
	EventBus.toast.emit("Você recebeu: Espada de Azevinho")
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.refresh_equipment()


func _finish_lantern_quest() -> void:
	var qid := Quests.LANTERN_QUEST
	Quests.add_progress(qid, "entregar")
	Quests.complete(qid)
	GameState.add_item("lanterna_eterna")
	EventBus.toast.emit("Você recebeu: Lanterna Eterna")


func _finish_road_quest() -> void:
	var qid := "gelinhos_estrada"
	Quests.add_progress(qid, "entregar")
	Quests.complete(qid)
	GameState.add_item("chocolate_quente", 2)
	EventBus.toast.emit("Você recebeu: 2 chocolates quentes")


func _finish_cookie_quest() -> void:
	var qid := "biscoitos"
	Quests.add_progress(qid, "entregar")
	Quests.complete(qid)
	for ing in ["canela", "cravo", "gengibre"]:
		GameState.remove_item(ing)
	GameState.add_item("chocolate_quente", 2)
	GameState.set_flag("bonus_vida", true)
	EventBus.toast.emit("Você recebeu: 2 chocolates quentes")
	EventBus.toast.emit("Biscoitos de gengibre: vida máxima +30 para sempre")
