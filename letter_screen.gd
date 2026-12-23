class_name LetterScreen
extends CanvasLayer
## A carta da Days: um envelope se abre, o papel sobe e o texto aparece como se estivesse
## sendo escrito. O texto vem de StoryText (exato). Use `await show_letter()`.

signal closed

var _root: Control
var _paper: PanelContainer
var _envelope: Control
var _flap: Polygon2D
var _p1: Label
var _p2: Label
var _p3: Label
var _heart: Polygon2D
var _hint: Label
var _can_close := false
var _typing := false
var _skip := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 36
	add_to_group("overlay_screen_final")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.04, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.name = "Dim"
	_root.add_child(dim)

	# envelope (desenhado com polígonos)
	_envelope = Control.new()
	_envelope.size = Vector2(440, 280)
	_root.add_child(_envelope)
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(0, 0), Vector2(440, 0), Vector2(440, 280), Vector2(0, 280)])
	body.color = Color(0.93, 0.86, 0.72)
	_envelope.add_child(body)
	var low := Polygon2D.new()
	low.polygon = PackedVector2Array([Vector2(0, 280), Vector2(220, 140), Vector2(440, 280)])
	low.color = Color(0.88, 0.79, 0.64)
	_envelope.add_child(low)
	_flap = Polygon2D.new()
	_flap.polygon = PackedVector2Array([Vector2(0, 0), Vector2(440, 0), Vector2(220, 160)])
	_flap.color = Color(0.82, 0.70, 0.54)
	_envelope.add_child(_flap)
	var seal := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(220 + cos(a) * 24.0, 150 + sin(a) * 24.0))
	seal.polygon = pts
	seal.color = Color(0.70, 0.10, 0.16)
	_envelope.add_child(seal)

	# papel
	_paper = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.96, 0.88)
	sb.set_corner_radius_all(6)
	sb.border_color = Color(0.82, 0.70, 0.52)
	sb.set_border_width_all(3)
	sb.content_margin_left = 54
	sb.content_margin_right = 54
	sb.content_margin_top = 44
	sb.content_margin_bottom = 40
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 18
	_paper.add_theme_stylebox_override("panel", sb)
	_paper.custom_minimum_size = Vector2(700, 0)
	_paper.modulate.a = 0.0
	_root.add_child(_paper)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	_paper.add_child(col)
	_p1 = _paragraph(StoryText.LETTER_1)
	col.add_child(_p1)
	_p2 = _paragraph(StoryText.LETTER_2)
	col.add_child(_p2)
	var sign_row := HBoxContainer.new()
	sign_row.add_theme_constant_override("separation", 10)
	col.add_child(sign_row)
	# o coração do texto original é desenhado, não escrito
	_p3 = _paragraph(StoryText.LETTER_3.replace(" ❤️", ""))
	_p3.add_theme_font_size_override("font_size", 30)
	_p3.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sign_row.add_child(_p3)
	var heart_holder := Control.new()
	heart_holder.custom_minimum_size = Vector2(44, 40)
	sign_row.add_child(heart_holder)
	_heart = Polygon2D.new()
	_heart.polygon = _heart_points(18.0)
	_heart.color = Color(0.85, 0.10, 0.20)
	_heart.position = Vector2(22, 20)
	_heart.scale = Vector2.ZERO
	heart_holder.add_child(_heart)

	_hint = UIKit.label("Pressione E ou clique para continuar", 18, Color(0.95, 0.9, 0.8))
	_hint.size = Vector2(440, 40)
	_hint.modulate.a = 0.0
	_root.add_child(_hint)


func _paragraph(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(590, 0)
	l.add_theme_font_size_override("font_size", 25)
	l.add_theme_color_override("font_color", Color(0.22, 0.14, 0.12))
	l.visible_ratio = 0.0
	return l


func _heart_points(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 40:
		var t := TAU * float(i) / 40.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(Vector2(x, y) * (r / 16.0))
	return pts


func _type(label: Label, seconds: float) -> void:
	label.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(label, "visible_ratio", 1.0, seconds)
	while tw.is_running() and not _skip:
		await get_tree().process_frame
	tw.kill()
	label.visible_ratio = 1.0
	_skip = false


## Mostra a carta e só volta depois que a jogadora confirma no final.
func show_letter() -> void:
	_can_close = false
	_skip = false
	Audio.play_music("carta", 2.0)
	_root.visible = true
	var vs := get_viewport().get_visible_rect().size
	_envelope.position = (vs - _envelope.size) * 0.5
	_hint.position = Vector2((vs.x - 440.0) * 0.5, vs.y - 80.0)
	_paper.size = Vector2(700, 10)
	await get_tree().process_frame
	var paper_h := maxf(_paper.size.y, _paper.get_combined_minimum_size().y)
	var paper_target := maxf(20.0, (vs.y - paper_h) * 0.5)
	_paper.position = Vector2((vs.x - 700.0) * 0.5, paper_target)
	var dim := _root.get_node("Dim") as ColorRect
	var tw := create_tween()
	tw.tween_property(dim, "color:a", 0.9, 1.5)
	await tw.finished
	await get_tree().create_timer(0.6).timeout
	# envelope abre: a aba gira para cima e some
	Audio.sfx("gift")
	var open := create_tween()
	open.tween_property(_flap, "scale:y", 0.0, 0.7)
	open.tween_property(_envelope, "modulate:a", 0.0, 0.8)
	await open.finished
	_envelope.visible = false
	# papel aparece e sobe
	var paper_in := create_tween()
	paper_in.set_parallel(true)
	paper_in.tween_property(_paper, "modulate:a", 1.0, 1.2)
	paper_in.tween_property(_paper, "position:y", paper_target, 1.6).from(paper_target + 50.0)
	await paper_in.finished
	_typing = true
	await _type(_p1, 11.0)
	await get_tree().create_timer(0.8).timeout
	await _type(_p2, 6.0)
	await get_tree().create_timer(0.8).timeout
	await _type(_p3, 2.0)
	var h := create_tween()
	h.tween_property(_heart, "scale", Vector2(1.25, 1.25), 0.4).set_trans(Tween.TRANS_BACK)
	h.tween_property(_heart, "scale", Vector2.ONE, 0.25)
	await h.finished
	_typing = false
	await get_tree().create_timer(1.5).timeout
	_can_close = true
	create_tween().tween_property(_hint, "modulate:a", 1.0, 0.8)
	await closed
	var out := create_tween()
	out.tween_property(_root, "modulate:a", 0.0, 1.0)
	await out.finished
	_root.visible = false
	_root.modulate.a = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not _root.visible:
		return
	var pressed := false
	if event is InputEventKey and event.pressed and not event.echo:
		pressed = event.keycode == KEY_E or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER
	elif event is InputEventMouseButton and event.pressed:
		pressed = true
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if _can_close:
		_can_close = false
		closed.emit()
	elif _typing:
		_skip = true
