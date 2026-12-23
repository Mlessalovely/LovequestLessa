class_name Journal
extends OverlayScreen
## Diário (Tab): guia da história, missões (principais e opcionais), inventário e progresso.

const COL_W := 450.0

var _left: VBoxContainer
var _right: VBoxContainer


func _init() -> void:
	action_name = "inventory"


func build_content(parent: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.box(Color(0.05, 0.07, 0.18, 0.96)))
	center.add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)
	outer.add_child(UIKit.label("Diário", 36, Color(1.0, 0.93, 0.8)))

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 32)
	outer.add_child(cols)
	_left = VBoxContainer.new()
	_left.custom_minimum_size = Vector2(COL_W, 500)
	_left.add_theme_constant_override("separation", 3)
	cols.add_child(_left)
	_right = VBoxContainer.new()
	_right.custom_minimum_size = Vector2(COL_W, 500)
	_right.add_theme_constant_override("separation", 3)
	cols.add_child(_right)

	outer.add_child(UIKit.label("Tab ou Esc para fechar   ·   H: dica do próximo passo", 16, Color(0.8, 0.88, 1.0)))


func _add(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(COL_W, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _quest_block(e: Dictionary) -> void:
	_add(_left, e["title"], 21, Color(1.0, 0.93, 0.75))
	_add(_left, e["summary"], 15, Color(0.78, 0.84, 0.95))
	for o in e["objectives"]:
		var mark := "[x] " if o["done"] else "[ ] "
		var line: String = mark + String(o["text"])
		if int(o["target"]) > 1:
			line += "  (%d/%d)" % [int(o["progress"]), int(o["target"])]
		_add(_left, line, 17, Color(0.9, 0.95, 1.0))


func refresh() -> void:
	_clear(_left)
	_clear(_right)

	# ---- guia
	var st := QuestGuide.current()
	_add(_left, "Guia da história", 26, Color(1.0, 0.85, 0.5))
	_add(_left, "Etapa %d de %d" % [int(st["index"]), int(st["total"])], 15, Color(0.78, 0.84, 0.95))
	_add(_left, st["text"], 21, Color(1.0, 0.93, 0.75))
	if not String(st["place"]).is_empty():
		_add(_left, "Onde: " + String(st["place"]), 17, Color(0.9, 0.95, 1.0))
	_add(_left, "", 6, Color(1, 1, 1))

	# ---- missões ativas (principal primeiro)
	var entries := Quests.journal_entries()
	var done_titles: PackedStringArray = []
	var shown := 0
	for main_first in [true, false]:
		for e in entries:
			if bool(e["main"]) != main_first:
				continue
			if e["state"] == "done":
				if main_first or true:
					done_titles.append(e["title"])
				continue
			if shown == 0:
				_add(_left, "Missões ativas", 24, Color(1.0, 0.85, 0.5))
			shown += 1
			_quest_block(e)
	if shown == 0:
		_add(_left, "Nenhuma missão ativa agora.", 17, Color(0.8, 0.85, 0.95))
	if not done_titles.is_empty():
		_add(_left, "Concluídas: " + ", ".join(done_titles), 15, Color(0.6, 0.95, 0.7))

	# ---- opcionais disponíveis
	var side := QuestGuide.available_side()
	if not side.is_empty():
		_add(_left, "", 6, Color(1, 1, 1))
		_add(_left, "Opcionais disponíveis", 22, Color(1.0, 0.85, 0.5))
		for q in side:
			_add(_left, "%s: %s, %s." % [q["title"], q["giver"], q["where"]], 15, Color(0.85, 0.9, 1.0))

	# ---- inventário
	_add(_right, "Inventário", 26, Color(1.0, 0.85, 0.5))
	var inv: Dictionary = GameState.data["inventory"]
	var ids: Array = inv.keys()
	ids.sort()
	var count := 0
	for id in ids:
		var n := int(inv[id])
		if n <= 0:
			continue
		count += 1
		var nm := Items.item_name(id)
		if n > 1:
			nm += "  x%d" % n
		_add(_right, "%s   [%s]" % [nm, Items.item_kind(id)], 19, Color(1.0, 0.95, 0.8))
		_add(_right, Items.item_desc(id), 15, Color(0.78, 0.84, 0.95))
	if count == 0:
		_add(_right, "Vazio por enquanto.", 17, Color(0.8, 0.85, 0.95))

	_add(_right, "", 6, Color(1, 1, 1))
	_add(_right, "Aventura", 26, Color(1.0, 0.85, 0.5))
	var lv := GameState.level()
	var xp_line := "Nível %d" % lv
	if lv < GameState.MAX_LEVEL:
		xp_line += "   XP %d / %d" % [GameState.xp(), GameState.xp_needed(lv)]
	_add(_right, xp_line, 18, Color(0.9, 0.95, 1.0))
	_add(_right, "Vida máxima %d     Dano %d" % [roundi(GameState.max_hp()), roundi(GameState.player_damage())], 18, Color(0.9, 0.95, 1.0))
	_add(_right, "Presentes encontrados: %d / %d" % [GameState.gift_count(), GameState.TOTAL_GIFTS], 18, Color(0.9, 0.95, 1.0))
	_add(_right, "Segredos descobertos: %d / %d" % [GameState.egg_count(), GameState.TOTAL_EGGS], 18, Color(0.9, 0.95, 1.0))
