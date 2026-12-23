class_name FinalSequence
extends Node
## O final da história, na ordem:
##   conversa com a Days na árvore -> Caixa dos Nossos Amanhãs -> visão do casamento
##   -> visão da família -> carta da Days -> tela final "Feliz Natal, Vanessa.".
## Os cenários ficam longe do mundo (x = 3000+) e são apagados no fim. Nada aqui altera o mapa.

signal completed
signal _dialog_done

var world: Node
var player: Player
var running := false

var _fade_layer: CanvasLayer
var _fade: ColorRect
var _letter: LetterScreen


func _ready() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 34
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade)
	_letter = LetterScreen.new()
	add_child(_letter)


func _fade_to(alpha: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", alpha, seconds)
	await tw.finished


func _talk(id: String) -> void:
	var tries := 0
	while not Spot.say(get_tree(), id, func() -> void: _dialog_done.emit()):
		await get_tree().create_timer(0.3).timeout
		tries += 1
		if tries > 20:
			return
	await _dialog_done


func _set_hud_visible(value: bool) -> void:
	for h in get_tree().get_nodes_in_group("hud"):
		(h as CanvasLayer).visible = value


func _set_world_haze(value: bool) -> void:
	var env: Environment = world.get("env")
	if env != null:
		env.fog_enabled = value
	var snow: Node3D = world.get("snow")
	if snow != null:
		snow.visible = value


## Roda o final. `with_dialogue` é falso na prévia (F9) e em "Rever o final".
func run(with_dialogue: bool) -> void:
	if running:
		return
	running = true
	player.controls_locked = true

	if with_dialogue:
		await _talk("days_arvore")
		GameState.add_item("caixa_amanhas")
		Audio.sfx("gift")
		EventBus.toast.emit("Você recebeu: Caixa dos Nossos Amanhãs")
		await get_tree().create_timer(1.6).timeout

	await _fade_to(1.0, 1.4)
	_set_hud_visible(false)
	_set_world_haze(false)

	var wedding := StageWedding.new()
	world.add_child(wedding)
	wedding.build()
	wedding.rig.activate()
	await get_tree().create_timer(0.3).timeout
	await _fade_to(0.0, 1.6)
	await wedding.play()
	await _fade_to(1.0, 1.6)
	wedding.queue_free()

	var family := StageFamily.new()
	world.add_child(family)
	family.build()
	family.rig.activate()
	await get_tree().create_timer(0.3).timeout
	await _fade_to(0.0, 1.6)
	await family.play()
	await _fade_to(1.0, 1.6)
	family.queue_free()

	await _letter.show_letter()

	# volta ao mundo (a árvore já está acesa) e abre a tela final por cima
	player.use_camera()
	_set_world_haze(true)
	_set_hud_visible(true)
	player.controls_locked = false
	Audio.play_music("theme", 1.0)
	if with_dialogue:
		GameState.set_flag("final_seen", true)
		Quests.add_progress(Quests.FINAL_QUEST, "arvore")
		Quests.complete(Quests.FINAL_QUEST)
	running = false
	completed.emit()
	EventBus.ending_requested.emit()
	await _fade_to(0.0, 1.2)
