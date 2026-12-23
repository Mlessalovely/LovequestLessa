class_name AlbumScreen
extends OverlayScreen
## Álbum de memórias (tecla B): as "fotos" dos segredos e os bilhetes da Days achados nos presentes.
## Os textos ficam em scripts/data/memories.gd.

const COL_W := 430.0

var _left: VBoxContainer
var _right: VBoxContainer


func _init() -> void:
	action_name = "album"


func build_content(parent: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.box(Color(0.12, 0.08, 0.14, 0.97)))
	center.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)
	outer.add_child(UIKit.label("Álbum de memórias", 36, Color(1.0, 0.90, 0.78)))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	outer.add_child(cols)
	_left = VBoxContainer.new()
	_left.custom_minimum_size = Vector2(COL_W, 500)
	_left.add_theme_constant_override("separation", 6)
	cols.add_child(_left)
	_right = VBoxContainer.new()
	_right.custom_minimum_size = Vector2(COL_W + 40.0, 500)
	_right.add_theme_constant_override("separation", 4)
	cols.add_child(_right)
	outer.add_child(UIKit.label("B ou Esc para fechar", 16, Color(0.85, 0.85, 0.95)))


func _add(parent: Control, text: String, size: int, color: Color, width: float = COL_W) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _photo(id: String, found: bool) -> void:
	var info: Dictionary = Memories.ALBUM[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_left.add_child(row)
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.94, 0.88)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 14
	frame.add_theme_stylebox_override("panel", sb)
	var pic := ColorRect.new()
	pic.custom_minimum_size = Vector2(84, 68)
	pic.color = info["tint"] if found else Color(0.30, 0.30, 0.36)
	frame.add_child(pic)
	row.add_child(frame)
	var col := VBoxContainer.new()
	row.add_child(col)
	if found:
		_add(col, info["title"], 19, Color(1.0, 0.93, 0.8), COL_W - 110.0)
		_add(col, info["caption"], 15, Color(0.85, 0.85, 0.95), COL_W - 110.0)
	else:
		_add(col, "???", 19, Color(0.6, 0.6, 0.7), COL_W - 110.0)
		_add(col, "Um segredo ainda não descoberto.", 15, Color(0.55, 0.55, 0.65), COL_W - 110.0)


func refresh() -> void:
	_clear(_left)
	_clear(_right)
	_add(_left, "Fotos (%d/%d)" % [GameState.egg_count(), GameState.TOTAL_EGGS], 24, Color(1.0, 0.85, 0.5))
	var eggs: Array = GameState.data["eggs"]
	for id in Memories.ALBUM_ORDER:
		_photo(id, eggs.has(id))

	var n := GameState.gift_count()
	_add(_right, "Bilhetes da Days (%d/%d)" % [n, GameState.TOTAL_GIFTS], 24, Color(1.0, 0.85, 0.5), COL_W + 40.0)
	for i in Memories.GIFT_NOTES.size():
		if i < n:
			_add(_right, "%d. %s" % [i + 1, Memories.GIFT_NOTES[i]], 15, Color(1.0, 0.95, 0.85), COL_W + 40.0)
		else:
			_add(_right, "%d. Um bilhete ainda escondido em algum presente." % (i + 1), 14, Color(0.55, 0.55, 0.65), COL_W + 40.0)
	if n >= GameState.TOTAL_GIFTS:
		_add(_right, "Você achou todos. Algo mudou na sala de Natal do final.", 16, Color(0.6, 0.95, 0.7), COL_W + 40.0)
	var orn := int(GameState.get_flag("ornaments", 0))
	_add(_right, "Enfeites pendurados na árvore: %d/%d" % [orn, TreeDecor.TOTAL], 16, Color(0.85, 0.9, 1.0), COL_W + 40.0)
