class_name OverlayScreen
extends CanvasLayer
## Base das telas que abrem por cima do jogo com uma tecla (diário, mapa).
## O jogo fica pausado enquanto a tela está aberta. A mesma tecla ou Esc fecha.
## Para criar uma tela nova: herde, defina `action_name` em _init e sobrescreva
## build_content() (monta a interface uma vez) e refresh() (atualiza a cada abertura).

var action_name := ""
var player: Player

var _root: Control
var _open := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 18
	add_to_group("overlay_screen")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.12, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	build_content(_root)


## Sobrescreva: cria os controles da tela dentro de `parent`.
func build_content(_parent: Control) -> void:
	pass


## Sobrescreva: atualiza os textos antes de a tela aparecer.
func refresh() -> void:
	pass


func is_open() -> bool:
	return _open


func _can_open() -> bool:
	if get_tree().paused or GameState.ui_block:
		return false
	if player != null and (player.is_dead() or player.controls_locked):
		return false
	return true


func open() -> void:
	if _open or not _can_open():
		return
	_open = true
	refresh()
	_root.visible = true
	get_tree().paused = true
	Audio.sfx("click")


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Audio.sfx("click")


func _unhandled_input(event: InputEvent) -> void:
	if _open:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed(action_name):
			close()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(action_name) and _can_open():
		open()
		get_viewport().set_input_as_handled()
