class_name GiftField
extends Node3D
## 12 presentes escondidos pelo mundo, cada um com uma coluna de luz dourada visível de longe.
## Pegar presentes dá XP, e a cada 3 vem um chocolate quente. Os já coletados vêm do save.

const POSITIONS := {
	"g01": Vector2(-6.0, 20.0),
	"g02": Vector2(-38.0, 10.0),
	"g03": Vector2(30.0, -62.0),
	"g04": Vector2(95.0, -85.0),
	"g05": Vector2(150.0, 135.0),
	"g06": Vector2(120.0, 70.0),
	"g07": Vector2(-122.0, -122.0),
	"g08": Vector2(-100.0, 30.0),
	"g09": Vector2(-90.0, 130.0),
	"g10": Vector2(30.0, 160.0),
	"g11": Vector2(80.0, 140.0),
	"g12": Vector2(-165.0, -20.0),
}
const GIFT_XP := 20

var _t: Terrain
var _props: WorldProps
var _mats := {}


func build(terrain: Terrain, props: WorldProps) -> void:
	_t = terrain
	_props = props
	for id in POSITIONS:
		if GameState.is_gift_collected(id):
			continue
		var v: Vector2 = POSITIONS[id]
		_make_gift(id, v)


func _mat(color: Color, unshaded := false, alpha := 1.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(), unshaded, alpha]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color.r, color.g, color.b, alpha)
		m.roughness = 0.8
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.disable_fog = true
		_mats[key] = m
	return _mats[key]


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _make_gift(id: String, v: Vector2) -> void:
	var c := _props.find_clear(v.x, v.y, 1.5)
	var h := _t.height_at(c.x, c.y)
	if _t.lake_dist(c.x, c.y) < Terrain.LAKE_RADIUS:
		h = maxf(h, Terrain.LAKE_LEVEL + 0.13)
	var root := Node3D.new()
	root.position = Vector3(c.x, h, c.y)
	add_child(root)

	# Caixa de presente que gira e flutua suavemente.
	var gift := Node3D.new()
	gift.position = Vector3(0, 0.55, 0)
	root.add_child(gift)
	_box(gift, Vector3(0.6, 0.5, 0.6), Vector3.ZERO, _mat(Color(0.80, 0.12, 0.18)))
	_box(gift, Vector3(0.64, 0.12, 0.64), Vector3(0, 0.26, 0), _mat(Color(0.88, 0.16, 0.22)))
	_box(gift, Vector3(0.1, 0.52, 0.64), Vector3.ZERO, _mat(Color(1.0, 0.85, 0.35), true))
	_box(gift, Vector3(0.64, 0.52, 0.1), Vector3.ZERO, _mat(Color(1.0, 0.85, 0.35), true))
	_box(gift, Vector3(0.3, 0.12, 0.12), Vector3(0, 0.36, 0), _mat(Color(1.0, 0.85, 0.35), true))
	var tw := gift.create_tween().set_loops()
	tw.tween_property(gift, "position:y", 0.8, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(gift, "position:y", 0.55, 1.2).set_trans(Tween.TRANS_SINE)
	var spin := gift.create_tween().set_loops()
	spin.tween_property(gift, "rotation:y", TAU, 6.0).from(0.0)

	# Coluna de luz dourada, fraca, para dar para ver de longe.
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.25
	cm.bottom_radius = 0.45
	cm.height = 42.0
	cm.radial_segments = 8
	cm.rings = 1
	beam.mesh = cm
	beam.material_override = _mat(Color(1.0, 0.85, 0.40), true, 0.16)
	beam.position = Vector3(0, 21.0, 0)
	root.add_child(beam)

	var sparks := CPUParticles3D.new()
	sparks.position = Vector3(0, 0.3, 0)
	sparks.amount = 10
	sparks.lifetime = 2.0
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 25.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.5
	sparks.initial_velocity_max = 1.1
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.5
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	quad.material = _mat(Color(1.0, 0.92, 0.55), true)
	sparks.mesh = quad
	root.add_child(sparks)

	var spot := Spot.new()
	spot.prompt = "Pegar presente"
	spot.radius = 2.6
	spot.handler = _collect.bind(id, root)
	root.add_child(spot)


## Cada presente traz um bilhete da Days, na ordem em que a Vanessa os encontra (ver Memories).
func _show_note(n: int) -> void:
	var idx := clampi(n - 1, 0, Memories.GIFT_NOTES.size() - 1)
	var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
	if box == null or box.is_active():
		EventBus.toast.emit("Bilhete guardado no álbum (B)")
		return
	box.start([{"speaker": "Bilhete da Days", "text": Memories.GIFT_NOTES[idx]}])


func _collect(_who: Node3D, id: String, root: Node3D) -> void:
	if GameState.collect_gift(id):
		var n := GameState.gift_count()
		Audio.sfx("gift")
		EventBus.toast.emit("Presente encontrado (%d/%d)  +%d XP" % [n, GameState.TOTAL_GIFTS, GIFT_XP])
		GameState.add_xp(GIFT_XP)
		if n % 3 == 0 and n < GameState.TOTAL_GIFTS:
			GameState.add_item("chocolate_quente")
			EventBus.toast.emit("Você recebeu: Chocolate quente")
		if n >= GameState.TOTAL_GIFTS:
			GameState.add_item("chocolate_quente", 3)
			GameState.add_xp(100)
			GameState.set_flag("gifts_all", true)
			EventBus.toast.emit("Todos os presentes! Procure o Letícia na vila. Algo vai mudar no final.")
		_show_note(n)
	root.queue_free()
