extends Control
## Menu inicial: só tem botões que fazem algo de verdade.

const WORLD_SCENE := "res://scenes/world.tscn"

var _controls_panel: PanelContainer
var _new_btn: Button
var _msg: Label
var _confirm_new := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_build_background()
	_build_snow()
	_build_content()


func _build_background() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.03, 0.06, 0.16),
		Color(0.10, 0.13, 0.30),
		Color(0.35, 0.22, 0.38),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 8
	tex.height = 256
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)


func _build_snow() -> void:
	var vs := get_viewport_rect().size
	var p := CPUParticles2D.new()
	p.position = Vector2(vs.x * 0.5, -20.0)
	p.amount = 180
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(vs.x * 0.55, 1.0)
	p.direction = Vector2(0.2, 1.0)
	p.spread = 15.0
	p.gravity = Vector2(0, 10)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 70.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 4.0
	p.color = Color(1, 1, 1, 0.85)
	add_child(p)


func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(420, 0)
	center.add_child(box)

	box.add_child(UIKit.label("LOVE QUEST", 72, Color(1.0, 0.93, 0.8)))
	box.add_child(UIKit.label("The Christmas Chronicles", 28, Color(0.8, 0.9, 1.0)))
	var greeting := _date_greeting()
	if not greeting.is_empty():
		box.add_child(UIKit.label(greeting, 22, Color(1.0, 0.85, 0.55)))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 28)
	box.add_child(spacer)

	var cont := UIKit.button("Continuar")
	cont.disabled = not SaveManager.has_save()
	cont.pressed.connect(_on_continue)
	box.add_child(cont)

	_new_btn = UIKit.button("Novo jogo")
	_new_btn.pressed.connect(_on_new_game)
	box.add_child(_new_btn)

	_msg = UIKit.label("", 18, Color(1.0, 0.8, 0.6))
	box.add_child(_msg)

	var controls := UIKit.button("Controles")
	controls.pressed.connect(_on_controls)
	box.add_child(controls)

	_controls_panel = PanelContainer.new()
	_controls_panel.add_theme_stylebox_override("panel", UIKit.box(Color(0.05, 0.08, 0.2, 0.9)))
	_controls_panel.visible = false
	var info := Label.new()
	info.text = "W A S D ou setas  —  mover\nMouse  —  câmera (roda do mouse: zoom)\nShift  —  correr     Espaço  —  pular     C  —  esquivar\nBotão esquerdo  —  atacar (combo de 3)\nBotão direito  —  defender\nE  —  interagir     Q  —  Rajada de Luz (nível 2)\nR  —  beber chocolate quente\nH  —  dica     Tab  —  diário     B  —  álbum     M  —  mapa     Esc  —  pausar"
	info.add_theme_font_size_override("font_size", 20)
	_controls_panel.add_child(info)
	box.add_child(_controls_panel)


## Saudação especial quando o jogo é aberto nos dias 24 e 25 de dezembro.
func _date_greeting() -> String:
	var d := Time.get_date_dict_from_system()
	if int(d["month"]) != 12:
		return ""
	if int(d["day"]) == 24:
		return "Hoje é véspera de Natal. Boa aventura, Vanessa."
	if int(d["day"]) == 25:
		return "Hoje é Natal. Boa aventura, Vanessa."
	return ""


func _on_continue() -> void:
	if SaveManager.load_game():
		Audio.play_music("theme", 1.5)
		GameState.continue_requested = true
		get_tree().change_scene_to_file(WORLD_SCENE)
	else:
		_msg.text = "Não foi possível ler o progresso salvo."


func _on_new_game() -> void:
	# Com progresso salvo, pede uma segunda confirmação antes de apagar.
	if SaveManager.has_save() and not _confirm_new:
		_confirm_new = true
		_new_btn.text = "Apagar progresso e começar?"
		return
	SaveManager.delete_save()
	GameState.reset()
	Audio.play_music("theme", 1.5)
	get_tree().change_scene_to_file(WORLD_SCENE)


func _on_controls() -> void:
	_controls_panel.visible = not _controls_panel.visible
