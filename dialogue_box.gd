class_name DialogueBox
extends CanvasLayer
## Caixa de diálogo com efeito de digitação.
## E ou Espaço/Enter: completa a fala; apertando de novo, avança.
## Trava os controles da Vanessa enquanto a conversa dura (o jogo continua rodando).

signal started
signal finished

const CHARS_PER_SECOND := 48.0

var last_closed_ms := 0

var _lines: Array = []
var _on_done := Callable()
var _blip_t := 0.0
var _index := -1
var _shown := 0.0
var _typing := false
var _active := false

var _root: Control
var _name: Label
var _text: Label
var _more: Label


func _ready() -> void:
	layer = 15
	add_to_group("dialogue_box")

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.12
	panel.anchor_right = 0.88
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 0.0
	panel.offset_right = 0.0
	panel.offset_top = -210.0
	panel.offset_bottom = -34.0
	panel.add_theme_stylebox_override("panel", UIKit.box(Color(0.05, 0.07, 0.18, 0.92)))
	_root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 26)
	box.add_child(_name)

	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 24)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(0, 90)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_text)

	_more = Label.new()
	_more.text = "E  continuar"
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.add_theme_font_size_override("font_size", 18)
	_more.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0, 0.8))
	box.add_child(_more)

	set_process(false)


func is_active() -> bool:
	return _active


## on_done (opcional) roda quando a conversa termina.
func start(lines: Array, on_done: Callable = Callable()) -> void:
	if _active or lines.is_empty():
		return
	_lines = lines
	_on_done = on_done
	_index = -1
	_active = true
	_root.visible = true
	_lock(true)
	started.emit()
	_next_line()


func _next_line() -> void:
	_index += 1
	if _index >= _lines.size():
		_close()
		return
	var line: Dictionary = _lines[_index]
	var speaker: String = line.get("speaker", "")
	_name.text = speaker
	_name.add_theme_color_override("font_color", Dialogues.SPEAKER_COLORS.get(speaker, Color(1, 1, 1)))
	_text.text = line.get("text", "")
	_text.visible_characters = 0
	_shown = 0.0
	_typing = true
	_more.visible = false
	set_process(true)


func _finish_typing() -> void:
	_typing = false
	_text.visible_characters = -1
	_more.visible = true
	set_process(false)


func _process(delta: float) -> void:
	if not _typing:
		return
	_shown += delta * CHARS_PER_SECOND
	_blip_t += delta
	if _blip_t >= 0.07:
		_blip_t = 0.0
		Audio.sfx("blip", -16.0, randf_range(0.9, 1.3))
	if _shown >= float(_text.text.length()):
		_finish_typing()
	else:
		_text.visible_characters = int(_shown)


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if _typing:
			_finish_typing()
		else:
			_next_line()
		get_viewport().set_input_as_handled()


func _close() -> void:
	_active = false
	_typing = false
	_root.visible = false
	_lock(false)
	last_closed_ms = Time.get_ticks_msec()
	finished.emit()
	if _on_done.is_valid():
		var callback := _on_done
		_on_done = Callable()
		callback.call()


func _lock(value: bool) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.controls_locked = value
