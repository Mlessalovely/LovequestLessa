class_name Hud
extends CanvasLayer
## Interface do jogo: vida, XP, missão, chefe, avisos, falas da Days, morte e dicas.
## Reage a sinais do EventBus; só lê dados, nunca muda o jogo.

const BAR_W := 300.0

var player: Player
var terrain: Terrain

var _region: Label
var _hint: Label
var _click: Label
var _prompt: Label
var _toasts: VBoxContainer
var _hp_fill: ColorRect
var _hp_text: Label
var _xp_fill: ColorRect
var _lv: Label
var _tracker: Label
var _stats: Label
var _boss_root: Control
var _boss_fill: ColorRect
var _boss_name: Label
var _bark: Label
var _fade: ColorRect
var _flash: ColorRect
var _death: Label
var _last_region := ""
var _guide_text: Label
var _arrow: Polygon2D
var _guide_has_pos := false
var _guide_pos := Vector2.ZERO
var _last_hp := -1.0
var _acc := 0.0
var _region_tween: Tween
var _bark_tween: Tween


## Posiciona um controle por âncora (ax, ay) e deslocamentos em pixels.
func _place(c: Control, ax: float, ay: float, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


func _ignore(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _bar(parent: Control, pos: Vector2, size: Vector2, fill_color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.15, 0.85)
	bg.position = pos
	bg.size = size
	_ignore(bg)
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.position = Vector2(2, 2)
	fill.size = size - Vector2(4, 4)
	_ignore(fill)
	bg.add_child(fill)
	return fill


func _ready() -> void:
	layer = 10
	add_to_group("hud")
	# Roda mesmo com o jogo pausado, para os avisos animarem na tela de pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS

	# --- coluna esquerda: vida, XP e missão
	var left := Control.new()
	_place(left, 0.0, 0.0, 24, 20, 24 + BAR_W + 160, 220)
	_ignore(left)
	add_child(left)
	_hp_fill = _bar(left, Vector2(0, 0), Vector2(BAR_W, 24), Color(0.85, 0.18, 0.25))
	_hp_text = UIKit.label("", 16, Color(1, 1, 1))
	_hp_text.position = Vector2(0, 0)
	_hp_text.size = Vector2(BAR_W, 24)
	_hp_text.add_theme_constant_override("outline_size", 4)
	left.add_child(_hp_text)
	_xp_fill = _bar(left, Vector2(0, 30), Vector2(BAR_W, 10), Color(0.95, 0.78, 0.30))
	_lv = Label.new()
	_lv.position = Vector2(0, 42)
	_lv.add_theme_font_size_override("font_size", 16)
	_lv.add_theme_color_override("font_color", Color(1.0, 0.93, 0.75))
	_ignore(_lv)
	left.add_child(_lv)
	_tracker = Label.new()
	_tracker.position = Vector2(0, 76)
	_tracker.size = Vector2(BAR_W + 150, 90)
	_tracker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tracker.add_theme_font_size_override("font_size", 18)
	_tracker.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	_tracker.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_tracker.add_theme_constant_override("outline_size", 5)
	_ignore(_tracker)
	left.add_child(_tracker)

	# --- avisos empilhados no canto superior direito
	_toasts = VBoxContainer.new()
	_place(_toasts, 1.0, 0.0, -430, 20, -20, 220)
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_ignore(_toasts)
	add_child(_toasts)

	# --- guia: próximo passo da história, com seta e distância
	var guide := Control.new()
	_place(guide, 1.0, 0.0, -430, 230, -20, 360)
	_ignore(guide)
	add_child(guide)
	_arrow = Polygon2D.new()
	_arrow.polygon = PackedVector2Array([Vector2(0, -24), Vector2(16, 18), Vector2(0, 9), Vector2(-16, 18)])
	_arrow.color = Color(1.0, 0.85, 0.35)
	_arrow.position = Vector2(34, 38)
	guide.add_child(_arrow)
	_guide_text = Label.new()
	_guide_text.position = Vector2(76, 0)
	_guide_text.size = Vector2(334, 120)
	_guide_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide_text.add_theme_font_size_override("font_size", 17)
	_guide_text.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	_guide_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_guide_text.add_theme_constant_override("outline_size", 5)
	_ignore(_guide_text)
	guide.add_child(_guide_text)

	# --- nome da região
	_region = UIKit.label("", 30, Color(1.0, 0.93, 0.8))
	_place(_region, 0.5, 0.0, -250, 22, 250, 72)
	_region.modulate.a = 0.0
	add_child(_region)

	# --- barra do chefe
	_boss_root = Control.new()
	_place(_boss_root, 0.5, 0.0, -260, 84, 260, 140)
	_boss_root.visible = false
	_ignore(_boss_root)
	add_child(_boss_root)
	_boss_name = UIKit.label("", 22, Color(0.85, 0.75, 1.0))
	_boss_name.position = Vector2(0, 0)
	_boss_name.size = Vector2(520, 28)
	_boss_root.add_child(_boss_name)
	_boss_fill = _bar(_boss_root, Vector2(0, 30), Vector2(520, 18), Color(0.62, 0.35, 0.95))

	# --- contadores no canto inferior direito
	_stats = Label.new()
	_place(_stats, 1.0, 1.0, -420, -110, -20, -20)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_stats.add_theme_font_size_override("font_size", 18)
	_stats.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
	_stats.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_stats.add_theme_constant_override("outline_size", 5)
	_ignore(_stats)
	add_child(_stats)

	# --- dicas, aviso de interação, falas da Days e clique para capturar o mouse
	_hint = UIKit.label("W A S D mover  |  Shift correr  |  Espaço pular  |  C esquivar  |  Clique esq. atacar  |  Clique dir. defender\nE interagir  |  Q habilidade  |  R chocolate  |  H dica  |  Tab diário  |  B álbum  |  M mapa  |  Esc pausar", 16, Color(0.85, 0.92, 1.0))
	_place(_hint, 0.5, 1.0, -520, -64, 520, -14)
	add_child(_hint)
	var tw := create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(_hint, "modulate:a", 0.0, 2.0)

	_prompt = UIKit.label("", 28, Color(1.0, 0.95, 0.75))
	_place(_prompt, 0.5, 0.62, -250, 0, 250, 44)
	add_child(_prompt)

	_bark = UIKit.label("", 22, Color(0.55, 0.95, 0.72))
	_place(_bark, 0.5, 0.80, -400, 0, 400, 60)
	_bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bark.modulate.a = 0.0
	add_child(_bark)

	_click = UIKit.label("Clique na tela para controlar a câmera", 28, Color(1, 1, 1))
	_place(_click, 0.5, 0.5, -300, 120, 300, 170)
	add_child(_click)

	# --- flash de dano e tela de morte
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0.8, 0.05, 0.1, 0.0)
	_ignore(_flash)
	add_child(_flash)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0.0, 0.0, 0.03, 0.0)
	_ignore(_fade)
	add_child(_fade)
	_death = UIKit.label("Você caiu...\nA magia da vila traz você de volta.", 34, Color(1.0, 0.9, 0.85))
	_place(_death, 0.5, 0.5, -400, -60, 400, 60)
	_death.visible = false
	add_child(_death)

	EventBus.toast.connect(show_toast)
	EventBus.bark.connect(_on_bark)
	EventBus.hp_changed.connect(_on_hp)
	EventBus.xp_changed.connect(_on_xp)
	EventBus.quest_changed.connect(_on_quest_changed)
	EventBus.boss_bar.connect(_on_boss_bar)
	EventBus.player_died.connect(_on_died)
	EventBus.player_respawned.connect(_on_respawned)

	if player != null:
		_on_hp(player.health.hp, player.health.max_hp)
	_on_xp(GameState.level(), GameState.xp(), GameState.xp_needed(GameState.level()))
	_on_quest_changed("")


# ---------------------------------------------------------------- reações

func _on_hp(hp: float, max_hp: float) -> void:
	_hp_fill.size.x = (BAR_W - 4.0) * clampf(hp / max_hp, 0.0, 1.0)
	_hp_text.text = "%d / %d" % [roundi(hp), roundi(max_hp)]
	if _last_hp >= 0.0 and hp < _last_hp - 0.5:
		_flash.color.a = 0.35
		create_tween().tween_property(_flash, "color:a", 0.0, 0.4)
	_last_hp = hp


func _on_xp(level: int, xp: int, needed: int) -> void:
	_xp_fill.size.x = (BAR_W - 4.0) * clampf(float(xp) / float(maxi(needed, 1)), 0.0, 1.0)
	if level >= GameState.MAX_LEVEL:
		_lv.text = "Nível %d (máximo)" % level
	else:
		_lv.text = "Nível %d     XP %d / %d" % [level, xp, needed]


func _on_quest_changed(_id: String) -> void:
	_tracker.text = Quests.tracker_text()


func _on_boss_bar(visible_flag: bool, boss_name: String, hp: float, max_hp: float) -> void:
	_boss_root.visible = visible_flag
	if visible_flag:
		_boss_name.text = boss_name
		_boss_fill.size.x = (520.0 - 4.0) * clampf(hp / max_hp, 0.0, 1.0)


func _on_bark(speaker: String, text: String) -> void:
	_bark.text = "%s: %s" % [speaker, text]
	_bark.add_theme_color_override("font_color", Dialogues.SPEAKER_COLORS.get(speaker, Color(1, 1, 1)))
	if _bark_tween and _bark_tween.is_valid():
		_bark_tween.kill()
	_bark.modulate.a = 1.0
	_bark_tween = create_tween()
	_bark_tween.tween_interval(3.8)
	_bark_tween.tween_property(_bark, "modulate:a", 0.0, 0.6)


func _on_died() -> void:
	_death.visible = true
	create_tween().tween_property(_fade, "color:a", 1.0, 1.0)


func _on_respawned() -> void:
	_death.visible = false
	create_tween().tween_property(_fade, "color:a", 0.0, 1.2)


# ------------------------------------------------------------------ API

## Aviso de interação ("E  Conversar"). Texto vazio esconde.
func set_prompt(text: String) -> void:
	_prompt.text = text


## Aviso curto no canto superior direito; vários avisos se empilham.
func show_toast(text: String) -> void:
	var l := UIKit.label(text, 20, Color(0.85, 1.0, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toasts.add_child(l)
	while _toasts.get_child_count() > 5:
		_toasts.get_child(0).queue_free()
		_toasts.remove_child(_toasts.get_child(0))
	var tw := l.create_tween()
	tw.tween_interval(2.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)


func _region_name(x: float, z: float) -> String:
	if terrain.village_dist(x, z) < Terrain.VILLAGE_RADIUS:
		return "Vila do Solstício"
	if terrain.lake_dist(x, z) < Terrain.LAKE_RADIUS:
		return "Lago do Inverno"
	if terrain.castle_dist(x, z) < 55.0:
		return "Castelo das Luzes"
	if terrain.clearing_dist(x, z) < 22.0:
		return "Clareira Gelada"
	if maxf(absf(x), absf(z)) > Terrain.HALF - 40.0:
		return "Picos Gelados"
	return "Floresta dos Sussurros"


func _update_guide() -> void:
	var st := QuestGuide.current()
	_guide_has_pos = st.has("pos")
	var line := "Próximo passo (%d/%d)\n%s" % [int(st["index"]), int(st["total"]), st["text"]]
	if _guide_has_pos:
		_guide_pos = st["pos"]
		var p := player.global_position
		var dist := Vector2(p.x, p.z).distance_to(_guide_pos)
		var place: String = st["place"]
		if dist < 7.0:
			line += "\nVocê chegou"
		else:
			line += "\n%s  ·  %d m" % [place, roundi(dist)]
	_arrow.visible = _guide_has_pos
	_guide_text.text = line


func _process(delta: float) -> void:
	if _guide_has_pos and player != null:
		var gp := player.global_position
		_arrow.rotation = QuestGuide.screen_angle(Vector2(gp.x, gp.z), _guide_pos, player.yaw)
	_click.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused and not GameState.ui_block
	_acc += delta
	if _acc < 0.25 or player == null:
		return
	_acc = 0.0

	_update_guide()
	var cd := player.special_cooldown_left()
	var q_text := "pronta"
	if GameState.level() < Player.SPECIAL_UNLOCK_LEVEL:
		q_text = "nível %d" % Player.SPECIAL_UNLOCK_LEVEL
	elif cd > 0.0:
		q_text = "%ds" % ceili(cd)
	_stats.text = "Q  Rajada de Luz: %s\nR  Chocolate quente: x%d\nPresentes %d/%d     Segredos %d/%d" % [
		q_text, GameState.item_count("chocolate_quente"),
		GameState.gift_count(), GameState.TOTAL_GIFTS, GameState.egg_count(), GameState.TOTAL_EGGS,
	]

	var p := player.global_position
	var r := _region_name(p.x, p.z)
	if r != _last_region:
		_last_region = r
		_region.text = r
		if _region_tween and _region_tween.is_valid():
			_region_tween.kill()
		_region_tween = create_tween()
		_region_tween.tween_property(_region, "modulate:a", 1.0, 0.4)
		_region_tween.tween_interval(2.5)
		_region_tween.tween_property(_region, "modulate:a", 0.0, 1.0)
