class_name EndingScreen
extends CanvasLayer
## Tela final: "Feliz Natal, Vanessa." grande e sozinha, com luzes de Natal e neve suave.
## É a última mensagem da história. Depois dela vêm os créditos e as opções
## "Continuar explorando" e "Voltar ao menu". Os textos ficam em scripts/data/story_text.gd.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const BULB_COUNT := 26

var _root: Control
var _bg: ColorRect
var _title: Label
var _hint: Label
var _credits_box: VBoxContainer
var _buttons: HBoxContainer
var _bulbs: Array[ColorRect] = []
var _snow: CPUParticles2D
var _t := 0.0
var _shown := false
var _phase := 0           # 0 fechada, 1 título, 2 créditos, 3 botões
var _credits_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)

	_bg = ColorRect.new()
	_bg.color = Color(0.03, 0.04, 0.13, 0.0)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_bg)

	# neve suave caindo na tela inteira
	_snow = CPUParticles2D.new()
	_snow.amount = 140
	_snow.lifetime = 9.0
	_snow.preprocess = 9.0
	_snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_snow.direction = Vector2(0.1, 1.0)
	_snow.spread = 14.0
	_snow.gravity = Vector2(0.0, 12.0)
	_snow.initial_velocity_min = 22.0
	_snow.initial_velocity_max = 48.0
	_snow.scale_amount_min = 1.5
	_snow.scale_amount_max = 4.0
	_snow.color = Color(1, 1, 1, 0.85)
	_root.add_child(_snow)

	# fio de luzes dourado no alto
	for i in BULB_COUNT:
		var b := ColorRect.new()
		b.size = Vector2(12, 16)
		b.color = Color(1.0, 0.82, 0.45)
		_root.add_child(b)
		_bulbs.append(b)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	_title = Label.new()
	_title.text = StoryText.FINAL_TITLE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 92)
	_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	_title.add_theme_color_override("font_outline_color", Color(0.55, 0.25, 0.05, 0.8))
	_title.add_theme_constant_override("outline_size", 12)
	_title.modulate.a = 0.0
	_title.pivot_offset = Vector2(420, 60)
	center.add_child(_title)

	_hint = UIKit.label("Pressione E para ver os créditos", 20, Color(0.85, 0.9, 1.0))
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.modulate.a = 0.0
	_root.add_child(_hint)

	# créditos (rolam de baixo para cima)
	_credits_box = VBoxContainer.new()
	_credits_box.add_theme_constant_override("separation", 14)
	_credits_box.visible = false
	for line in StoryText.CREDITS:
		var l := UIKit.label(line, 28 if line != StoryText.CREDITS[0] else 40, Color(1.0, 0.95, 0.8))
		l.custom_minimum_size = Vector2(900, 0)
		_credits_box.add_child(l)
	_root.add_child(_credits_box)

	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 24)
	_buttons.visible = false
	var b1 := UIKit.button("Continuar explorando")
	b1.custom_minimum_size = Vector2(300, 56)
	b1.pressed.connect(_on_continue)
	_buttons.add_child(b1)
	var b2 := UIKit.button("Voltar ao menu")
	b2.custom_minimum_size = Vector2(240, 56)
	b2.pressed.connect(_on_menu)
	_buttons.add_child(b2)
	_root.add_child(_buttons)

	EventBus.ending_requested.connect(_on_requested)
	get_viewport().size_changed.connect(_layout)


func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	_snow.position = Vector2(vs.x * 0.5, -20.0)
	_snow.emission_rect_extents = Vector2(vs.x * 0.55, 10.0)
	for i in _bulbs.size():
		var x := vs.x * float(i) / float(BULB_COUNT - 1)
		var y := 10.0 + 22.0 * sin(PI * float(i) / float(BULB_COUNT - 1)) * 0.0 + 12.0 * sin(float(i) * 1.1)
		_bulbs[i].position = Vector2(x - 6.0, y + 12.0)
	_hint.position = Vector2((vs.x - 500.0) * 0.5, vs.y - 90.0)
	_hint.size = Vector2(500, 40)
	_buttons.position = Vector2((vs.x - 564.0) * 0.5, vs.y - 120.0)
	_credits_box.size = Vector2(900, 0)


func _process(delta: float) -> void:
	if not _root.visible:
		return
	_t += delta
	for i in _bulbs.size():
		var tw := 0.55 + 0.45 * sin(_t * 2.4 + float(i) * 0.9)
		var warm := Color(1.0, 0.82, 0.45) if i % 3 != 0 else (Color(1.0, 0.45, 0.4) if i % 2 == 0 else Color(0.6, 0.85, 1.0))
		_bulbs[i].color = Color(warm.r, warm.g, warm.b, tw)


func _on_requested() -> void:
	if _shown:
		return
	_shown = true
	# Espera a música e a carta terminarem de sair antes de cobrir a tela.
	await get_tree().create_timer(0.8, true).timeout
	GameState.ui_block = true
	GameState.set_flag("ending_seen", true)
	GameState.set_flag("game_completed", true)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.play_music("final", 2.5)
	_root.visible = true
	_layout()
	_phase = 1
	var tw := create_tween()
	tw.tween_property(_bg, "color:a", 0.93, 2.0)
	tw.tween_interval(0.8)
	tw.tween_property(_title, "modulate:a", 1.0, 2.6)
	tw.parallel().tween_property(_title, "scale", Vector2.ONE, 2.6).from(Vector2(0.92, 0.92))
	tw.tween_interval(5.0)
	tw.tween_property(_hint, "modulate:a", 1.0, 1.0)
	EventBus.save_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _root.visible:
		return
	var pressed := false
	if event is InputEventKey and event.pressed and not event.echo:
		pressed = event.keycode == KEY_E or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if _phase == 1:
		_start_credits()
	elif _phase == 2:
		_show_buttons()


func _start_credits() -> void:
	_phase = 2
	_hint.modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(_title, "modulate:a", 0.0, 1.5)
	await fade.finished
	if _phase != 2:
		return
	var vs := get_viewport().get_visible_rect().size
	_credits_box.visible = true
	_credits_box.position = Vector2((vs.x - 900.0) * 0.5, vs.y)
	_credits_tween = create_tween()
	_credits_tween.tween_property(_credits_box, "position:y", vs.y * 0.18 - _credits_box.size.y * 0.0, 14.0)
	_credits_tween.tween_interval(2.0)
	_credits_tween.tween_callback(_show_buttons)


func _show_buttons() -> void:
	if _phase == 3:
		return
	_phase = 3
	if _credits_tween != null and _credits_tween.is_valid():
		_credits_tween.kill()
	_credits_box.visible = true
	var vs := get_viewport().get_visible_rect().size
	_credits_box.position.y = vs.y * 0.18
	_buttons.visible = true
	_layout()


func _close() -> void:
	_root.visible = false
	_bg.color.a = 0.0
	_title.modulate.a = 0.0
	_credits_box.visible = false
	_buttons.visible = false
	_hint.modulate.a = 0.0
	GameState.ui_block = false
	get_tree().paused = false
	_phase = 0
	_shown = false


func _on_continue() -> void:
	_close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Audio.play_music("theme", 2.0)
	EventBus.save_requested.emit()


func _on_menu() -> void:
	EventBus.save_requested.emit()
	_close()
	get_tree().change_scene_to_file(MENU_SCENE)
