class_name StoryDirector
extends Node
## Liga os acontecimentos da história: chegada ao castelo, vitória sobre o Guardião, a festa
## na vila, a Days esperando na árvore e o final. Também cuida da dica (tecla H), das falas
## de ajuda da Days e dos atalhos de teste (F9) e de "Rever o final".

const CASTLE_TRIGGER := 22.0
const HINT_AFTER := 180.0
const TREE_WAIT := Vector2(3.6, 3.6)

var player: Player
var companion: Companion
var terrain: Terrain
var world: Node

var _acc := 0.0
var _idle := 0.0
var _last_step := ""
var _days_spot: Spot
var _final: FinalSequence
var _village_respawn := Vector3.ZERO


func _ready() -> void:
	add_to_group("story_director")
	EventBus.quest_changed.connect(_on_quest_changed)
	EventBus.enemy_killed.connect(_on_enemy_killed)


func start() -> void:
	_final = FinalSequence.new()
	_final.world = world
	_final.player = player
	add_child(_final)
	_final.completed.connect(_on_final_completed)
	_village_respawn = Vector3(2.0, terrain.height_at(2.0, 6.0) + 0.3, 6.0)
	_sync_estrada()
	_update_respawn()
	if GameState.get_flag("tree_restored") and not GameState.get_flag("final_seen"):
		_place_days_at_tree()
	if not GameState.get_flag("intro_seen"):
		GameState.set_flag("intro_seen", true)
		get_tree().create_timer(5.0).timeout.connect(_intro)


func _intro() -> void:
	if Quests.state(Quests.MAIN_QUEST) == "inactive" and not GameState.get_flag("met_dalva"):
		EventBus.bark.emit("Days", "Primeiro vamos falar com a Prefeita Zenetinha, na praça. Aperte H quando quiser uma dica.")


func _process(delta: float) -> void:
	_acc += delta
	if _acc < 0.5 or player == null:
		return
	var dt := _acc
	_acc = 0.0
	_check_castle()
	_check_idle(dt)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hint") and not get_tree().paused and not GameState.ui_block:
		_idle = 0.0
		EventBus.toast.emit(QuestGuide.hint_text())
	elif event.is_action_pressed("final_preview") and not get_tree().paused and not GameState.ui_block:
		replay_final()


# ---------------------------------------------------------------- castelo

func _check_castle() -> void:
	var q := Quests.FINAL_QUEST
	if not Quests.is_active(q) or Quests.objective_done(q, "castelo"):
		return
	var p := player.global_position
	if Vector2(p.x, p.z).distance_to(QuestGuide.CASTLE_GATE) < CASTLE_TRIGGER:
		Quests.add_progress(q, "castelo")
		Audio.sfx("slam", -4.0, 0.7)
		EventBus.bark.emit("Days", "Olha o pátio... tem alguma coisa gelada ali no meio. Se prepara.")


func _on_quest_changed(_id: String) -> void:
	_sync_estrada()
	_update_respawn()


## A luta final só começa depois que o Guarda Diego teve a estrada limpa (missão opcional dele).
func _sync_estrada() -> void:
	var q := Quests.FINAL_QUEST
	if Quests.is_active(q) and Quests.objective_done(q, "castelo") and not Quests.objective_done(q, "estrada") and Quests.is_done("gelinhos_estrada"):
		Quests.add_progress(q, "estrada")
		EventBus.bark.emit("Days", "Estrada livre. Agora o pátio, e o Guardião, estão logo ali.")


## Durante a luta final, quem cair volta perto do castelo, não na vila.
func _update_respawn() -> void:
	if player == null:
		return
	var q := Quests.FINAL_QUEST
	if Quests.is_active(q) and Quests.objective_done(q, "castelo") and not Quests.objective_done(q, "guardiao"):
		var c := Vector2(-112.0, -112.0)
		player.respawn_pos = Vector3(c.x, terrain.height_at(c.x, c.y) + 0.3, c.y)
	elif GameState.get_flag("tree_restored") or Quests.is_done(q):
		player.respawn_pos = _village_respawn


# ----------------------------------------------------------------- vitória

func _on_enemy_killed(enemy_id: String) -> void:
	if enemy_id != Quests.GUARDIAN_ID or GameState.get_flag("tree_restored"):
		return
	GameState.set_flag("tree_restored", true)
	player.respawn_pos = _village_respawn
	EventBus.toast.emit("O Guardião da Geada foi derrotado!")
	get_tree().create_timer(1.5).timeout.connect(_defeat_talk)


func _defeat_talk() -> void:
	if not Spot.say(get_tree(), "guardiao_derrota", _after_victory):
		get_tree().create_timer(1.0).timeout.connect(_defeat_talk)


func _after_victory() -> void:
	EventBus.tree_restored.emit()
	EventBus.toast.emit("A magia da Árvore das Luzes está voltando...")
	Audio.sfx("levelup")
	EventBus.bark.emit("Days", "Vou na frente! Me encontra na Árvore das Luzes, tá?")
	get_tree().create_timer(3.0).timeout.connect(_place_days_at_tree)
	_fireworks(14)
	EventBus.save_requested.emit()


## A festa: fogos sobre a árvore enquanto a jogadora volta para a vila.
func _fireworks(count: int) -> void:
	var cols := [Color(1.0, 0.8, 0.4), Color(1.0, 0.4, 0.5), Color(0.5, 0.85, 1.0), Color(0.8, 0.6, 1.0)]
	for i in count:
		await get_tree().create_timer(0.9 + randf() * 0.8).timeout
		if not is_inside_tree():
			return
		var p := Vector3(randf_range(-12.0, 12.0), randf_range(16.0, 24.0), randf_range(-12.0, 12.0))
		Vfx.burst(world, p, cols[i % 4], 40, 9.0)
		Audio.sfx("secret", -10.0, 0.8 + randf() * 0.4)


# -------------------------------------------------- Days espera na árvore

func _place_days_at_tree() -> void:
	if companion == null or GameState.get_flag("final_seen"):
		return
	if _days_spot != null and is_instance_valid(_days_spot):
		return
	var p := Vector3(TREE_WAIT.x, terrain.height_at(TREE_WAIT.x, TREE_WAIT.y), TREE_WAIT.y)
	companion.hold = true
	companion.global_position = p + Vector3(0.0, 0.3, 0.0)
	companion.velocity = Vector3.ZERO
	_days_spot = Spot.new()
	_days_spot.prompt = "Falar com Days"
	_days_spot.radius = 3.6
	_days_spot.position = p
	_days_spot.handler = _on_days_spot
	world.add_child(_days_spot)


func _on_days_spot(_who: Node3D) -> void:
	if _days_spot != null:
		_days_spot.enabled = false
	_final.run(true)


func _on_final_completed() -> void:
	if _days_spot != null and is_instance_valid(_days_spot):
		_days_spot.queue_free()
	_days_spot = null
	if companion != null:
		companion.hold = false


## Atalho de teste (F9) e botão "Rever o final": roda só a parte visual, sem a conversa.
func replay_final() -> void:
	if _final == null or _final.running:
		return
	get_tree().paused = false
	_final.run(false)


# -------------------------------------------------------------------- dicas

func _check_idle(dt: float) -> void:
	var st := QuestGuide.current()
	var key := str(st["id"])
	if key != _last_step:
		_last_step = key
		_idle = 0.0
		return
	if get_tree().paused or key == "livre" or player.controls_locked:
		return
	_idle += dt
	if _idle >= HINT_AFTER:
		_idle = 0.0
		EventBus.bark.emit("Days", "Será que é por aqui? " + QuestGuide.hint_text())
