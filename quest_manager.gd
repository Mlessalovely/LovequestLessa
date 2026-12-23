extends Node
## Estado das missões. Os dados ficam em GameState.data["quests"] (e vão para o save).
## Autoload "Quests".

const MAIN_QUEST := "flor_solsticio"      # capítulo 1: flores e Espada de Azevinho
const LANTERN_QUEST := "lanterna_lago"    # capítulo 2: Lanterna Eterna
const FINAL_QUEST := "guardiao_geada"     # capítulo 3: o Guardião da Geada
const GUARDIAN_ID := "guardiao_geada"


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)


func state(id: String) -> String:
	var q: Dictionary = GameState.data["quests"].get(id, {})
	return String(q.get("state", "inactive"))


func is_active(id: String) -> bool:
	return state(id) == "active"


func is_done(id: String) -> bool:
	return state(id) == "done"


func start(id: String) -> void:
	if state(id) != "inactive":
		return
	GameState.data["quests"][id] = {"state": "active", "progress": {}}
	EventBus.toast.emit("Nova missão: " + QuestData.title(id))
	Audio.sfx("pickup")
	EventBus.quest_changed.emit(id)
	EventBus.save_requested.emit()


func progress(id: String, objective_id: String) -> int:
	var q: Dictionary = GameState.data["quests"].get(id, {})
	var p: Dictionary = q.get("progress", {})
	return int(p.get(objective_id, 0))


func objective_done(id: String, objective_id: String) -> bool:
	return progress(id, objective_id) >= QuestData.target(id, objective_id)


func add_progress(id: String, objective_id: String, amount: int = 1) -> void:
	if not is_active(id):
		return
	var target := QuestData.target(id, objective_id)
	var current := progress(id, objective_id)
	if current >= target:
		return
	var q: Dictionary = GameState.data["quests"][id]
	q["progress"][objective_id] = mini(target, current + amount)
	if target > 1:
		EventBus.toast.emit("%d/%d" % [progress(id, objective_id), target])
	EventBus.quest_changed.emit(id)
	EventBus.save_requested.emit()


func complete(id: String) -> void:
	if not is_active(id):
		return
	var q: Dictionary = GameState.data["quests"][id]
	q["state"] = "done"
	var xp_reward := int(QuestData.QUESTS[id]["xp"])
	EventBus.toast.emit("Missão concluída: %s  (+%d XP)" % [QuestData.title(id), xp_reward])
	Audio.sfx("secret")
	GameState.add_xp(xp_reward)
	EventBus.quest_changed.emit(id)
	EventBus.save_requested.emit()


## Primeiro objetivo ainda pendente, com contagem. Vazio se não há nada pendente.
func current_objective_text(id: String) -> String:
	for o in QuestData.objectives(id):
		var oid: String = o["id"]
		if not objective_done(id, oid):
			var target := int(o["target"])
			var text: String = o["text"]
			if target > 1:
				text += "  (%d/%d)" % [progress(id, oid), target]
			return text
	return ""


## Texto do rastreador de missões do HUD: principal primeiro, depois as opcionais.
func tracker_text() -> String:
	var lines: PackedStringArray = []
	for id in QuestData.ORDER:
		if is_active(id):
			var tag := "Principal: " if QuestData.is_main(id) else "Opcional: "
			lines.append(tag + QuestData.title(id))
			lines.append("  " + current_objective_text(id))
	return "\n".join(lines)


## Dados para o diário: uma lista de missões ativas e concluídas.
func journal_entries() -> Array:
	var out: Array = []
	for id in QuestData.ORDER:
		var st := state(id)
		if st == "inactive":
			continue
		var objs: Array = []
		for o in QuestData.objectives(id):
			var oid: String = o["id"]
			objs.append({
				"text": o["text"],
				"done": objective_done(id, oid),
				"progress": progress(id, oid),
				"target": int(o["target"]),
			})
		out.append({
			"id": id,
			"main": QuestData.is_main(id),
			"title": QuestData.title(id),
			"summary": QuestData.QUESTS[id]["summary"],
			"state": st,
			"objectives": objs,
		})
	return out


## Cada derrota conta para o objetivo pendente de todas as missões ativas que a pedem.
func _on_enemy_killed(enemy_id: String) -> void:
	for id in QuestData.ORDER:
		if not is_active(id):
			continue
		for o in QuestData.objectives(id):
			var oid: String = o["id"]
			if objective_done(id, oid):
				continue
			if String(o.get("kill", "")) == enemy_id:
				add_progress(id, oid)
			break
