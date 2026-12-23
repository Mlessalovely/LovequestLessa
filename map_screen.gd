class_name MapScreen
extends OverlayScreen
## Mapa (M): vista de cima do mundo, com os lugares principais e a posição da Vanessa.

const MAP_SIZE := 520.0

var terrain: Terrain

var _image_built := false
var _tex_rect: TextureRect
var _marker: Polygon2D
var _holder: Control
var _goal: Polygon2D
var _goal_ring: Line2D
var _goal_label: Label
var _t := 0.0


func _init() -> void:
	action_name = "map"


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
	outer.add_child(UIKit.label("Mapa", 36, Color(1.0, 0.93, 0.8)))

	_holder = Control.new()
	_holder.custom_minimum_size = Vector2(MAP_SIZE, MAP_SIZE)
	outer.add_child(_holder)

	_tex_rect = TextureRect.new()
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_tex_rect.size = Vector2(MAP_SIZE, MAP_SIZE)
	_holder.add_child(_tex_rect)

	_add_poi("Vila do Solstício", Terrain.VILLAGE_CENTER)
	_add_poi("Lago do Inverno", Terrain.LAKE_CENTER)
	_add_poi("Castelo das Luzes", Terrain.CASTLE_CENTER)
	_add_poi("Clareira Gelada", Terrain.CLEARING_CENTER)

	# pontos pequenos dos moradores
	for s in QuestGuide.NPC_SITES:
		var p := _to_map(s["pos"].x, s["pos"].y)
		var d := ColorRect.new()
		d.color = Color(0.55, 0.9, 1.0)
		d.size = Vector2(6, 6)
		d.position = p - Vector2(3, 3)
		_holder.add_child(d)
		var nl := UIKit.label(s["name"], 13, Color(0.8, 0.95, 1.0))
		nl.add_theme_constant_override("outline_size", 4)
		nl.position = p + Vector2(5, -2)
		_holder.add_child(nl)

	# objetivo atual (dourado, pulsando)
	_goal_ring = Line2D.new()
	_goal_ring.width = 3.0
	_goal_ring.default_color = Color(1.0, 0.85, 0.3)
	var pts := PackedVector2Array()
	for i in 25:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 11.0)
	_goal_ring.points = pts
	_holder.add_child(_goal_ring)
	_goal = Polygon2D.new()
	_goal.polygon = PackedVector2Array([Vector2(0, -6), Vector2(6, 0), Vector2(0, 6), Vector2(-6, 0)])
	_goal.color = Color(1.0, 0.85, 0.3)
	_holder.add_child(_goal)
	_goal_label = UIKit.label("", 15, Color(1.0, 0.9, 0.45))
	_goal_label.add_theme_constant_override("outline_size", 5)
	_holder.add_child(_goal_label)

	_marker = Polygon2D.new()
	_marker.polygon = PackedVector2Array([Vector2(0, -9), Vector2(7, 8), Vector2(0, 4), Vector2(-7, 8)])
	_marker.color = Color(1.0, 0.25, 0.3)
	_holder.add_child(_marker)

	outer.add_child(UIKit.label("Ponto dourado: seu próximo objetivo   ·   M ou Esc para fechar", 18, Color(0.8, 0.88, 1.0)))


func _to_map(x: float, z: float) -> Vector2:
	return Vector2((x + Terrain.HALF) / (2.0 * Terrain.HALF), (z + Terrain.HALF) / (2.0 * Terrain.HALF)) * MAP_SIZE


func _add_poi(text: String, world: Vector2) -> void:
	var p := _to_map(world.x, world.y)
	var dot := ColorRect.new()
	dot.color = Color(1.0, 0.85, 0.4)
	dot.size = Vector2(8, 8)
	dot.position = p - Vector2(4, 4)
	_holder.add_child(dot)
	var l := UIKit.label(text, 16, Color(1.0, 0.95, 0.8))
	l.add_theme_constant_override("outline_size", 5)
	l.position = p + Vector2(8, -12)
	_holder.add_child(l)


func _build_image() -> void:
	_image_built = true
	if terrain == null or terrain.heights.is_empty():
		return
	var s := Terrain.SIZE
	var img := Image.create(s, s, false, Image.FORMAT_RGB8)
	for zi in s:
		for xi in s:
			var x := -Terrain.HALF + xi * Terrain.CELL
			var z := -Terrain.HALF + zi * Terrain.CELL
			var h: float = terrain.heights[zi * s + xi]
			var c := Color(0.82, 0.88, 0.96).lerp(Color(0.60, 0.68, 0.82), clampf(h / 22.0, 0.0, 1.0))
			if h > 24.0:
				c = Color(0.42, 0.46, 0.58).lerp(Color(0.9, 0.92, 0.98), clampf((h - 24.0) / 50.0, 0.0, 1.0))
			if terrain.lake_dist(x, z) < Terrain.LAKE_RADIUS * 0.92:
				c = Color(0.38, 0.62, 0.86)
			elif terrain.village_dist(x, z) < Terrain.VILLAGE_RADIUS * 0.7:
				c = Color(0.90, 0.80, 0.62)
			img.set_pixel(xi, zi, c)
	_tex_rect.texture = ImageTexture.create_from_image(img)


func refresh() -> void:
	if not _image_built:
		_build_image()
	_update_marker()
	_update_goal()


func _update_marker() -> void:
	if player == null:
		return
	var p := player.global_position
	_marker.position = _to_map(p.x, p.z)
	# O modelo olha para +Z quando a rotação é zero.
	_marker.rotation = PI - player.model_yaw()


func _update_goal() -> void:
	var st := QuestGuide.current()
	var has: bool = st.has("pos")
	_goal.visible = has
	_goal_ring.visible = has
	_goal_label.visible = has
	if not has:
		return
	var p := _to_map(st["pos"].x, st["pos"].y)
	_goal.position = p
	_goal_ring.position = p
	_goal_label.text = "Objetivo"
	_goal_label.position = p + Vector2(14, -22)


func _process(delta: float) -> void:
	if _open:
		_update_marker()
		_t += delta
		_goal_ring.scale = Vector2.ONE * (1.0 + 0.25 * sin(_t * 4.0))
