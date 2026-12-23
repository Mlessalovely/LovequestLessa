class_name PauseMenu
extends CanvasLayer
## Tela de pausa. Também abre sozinha quando o navegador solta o mouse (Esc).

signal quit_to_menu
signal opened

var _panel: Control
var _armed := false
var _sound_btn: Button
var _easy_btn: Button
var _replay_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	add_to_group("pause_menu")

	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	add_child(_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.12, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	box.add_child(UIKit.label("Pausado", 56, Color(1.0, 0.93, 0.8)))
	var resume := UIKit.button("Continuar")
	resume.pressed.connect(close)
	box.add_child(resume)
	_sound_btn = UIKit.button("")
	_sound_btn.pressed.connect(_on_sound)
	box.add_child(_sound_btn)
	_refresh_sound()
	_easy_btn = UIKit.button("")
	_easy_btn.pressed.connect(_on_easy)
	box.add_child(_easy_btn)
	_replay_btn = UIKit.button("Rever o final")
	_replay_btn.pressed.connect(_on_replay)
	box.add_child(_replay_btn)
	_refresh_extra()
	var menu := UIKit.button("Voltar ao menu")
	menu.pressed.connect(_on_quit)
	box.add_child(menu)


func _refresh_sound() -> void:
	_sound_btn.text = "Som: ligado" if Audio.sound_enabled else "Som: desligado"


func _refresh_extra() -> void:
	_easy_btn.text = "Modo fácil: ligado" if GameState.get_flag("easy_mode") else "Modo fácil: desligado"
	_replay_btn.visible = GameState.get_flag("game_completed")


func _on_easy() -> void:
	GameState.set_flag("easy_mode", not GameState.get_flag("easy_mode"))
	_refresh_extra()
	EventBus.toast.emit("Modo fácil: você recebe menos dano.")


func _on_replay() -> void:
	close()
	get_tree().call_group("story_director", "replay_final")


func _on_sound() -> void:
	Audio.set_sound_enabled(not Audio.sound_enabled)
	_refresh_sound()


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	if _panel.visible:
		return
	_panel.visible = true
	_armed = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_extra()
	opened.emit()


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	_armed = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_quit() -> void:
	get_tree().paused = false
	_panel.visible = false
	quit_to_menu.emit()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.ui_block:
		return
	if event.is_action_pressed("ui_cancel"):
		if _panel.visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# No navegador, Esc libera o mouse sem avisar o jogo: detectamos isso aqui.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_armed = true
	elif _armed and not _panel.visible and not GameState.ui_block and not get_tree().paused:
		open()
