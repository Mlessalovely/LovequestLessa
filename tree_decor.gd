class_name TreeDecor
extends Node3D
## Enfeites da Árvore das Luzes. A Vanessa acha enfeites pelo mapa (missão da Prefeita Zenetinha)
## e os pendura aqui, no ponto "Pendurar enfeites". Cada enfeite pendurado aparece na árvore
## e fica salvo (flag "ornaments").

const TOTAL := 8
const QUEST := "enfeites_arvore"
const ITEM := "enfeite"
const PALETTE := [
	Color(0.95, 0.15, 0.20), Color(1.0, 0.82, 0.30), Color(0.25, 0.55, 1.0),
	Color(0.30, 0.95, 0.60), Color(1.0, 0.50, 0.85),
]

var terrain: Terrain

var _count := 0
var _spot: Spot
var _acc := 0.0


func build() -> void:
	position = Vector3(0.0, terrain.height_at(0.0, 0.0), 0.0)
	_count = clampi(int(GameState.get_flag("ornaments", 0)), 0, TOTAL)
	for i in _count:
		_place(i, false)
	_spot = Spot.new()
	_spot.prompt = "Pendurar enfeites"
	_spot.radius = 5.5
	_spot.position = Vector3(0.0, 0.0, 8.5)
	_spot.handler = _on_spot
	add_child(_spot)
	_spot.enabled = false


func _process(delta: float) -> void:
	_acc += delta
	if _acc < 0.5:
		return
	_acc = 0.0
	_spot.enabled = Quests.is_active(QUEST) and _count < TOTAL


## Posição do enfeite número `i` na superfície do cone da árvore (espiral).
static func slot_position(i: int) -> Vector3:
	var y := 5.4 + float(i) * 1.55
	var rad := maxf(0.5, 6.0 * (1.0 - (y - 3.9) / 15.0)) + 0.45
	var a := float(i) * 2.4 + 0.5
	return Vector3(cos(a) * rad, y, sin(a) * rad)


func _place(i: int, animate: bool) -> void:
	var col: Color = PALETTE[i % PALETTE.size()]
	var root := Node3D.new()
	root.position = slot_position(i)
	add_child(root)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.4
	m.roughness = 0.25
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.84
	sm.radial_segments = 12
	sm.rings = 6
	sm.material = m
	var ball := MeshInstance3D.new()
	ball.mesh = sm
	root.add_child(ball)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.1
	cm.bottom_radius = 0.14
	cm.height = 0.16
	cm.radial_segments = 8
	cm.rings = 1
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.88, 0.45)
	cm.material = gm
	cap.mesh = cm
	cap.position = Vector3(0, 0.46, 0)
	root.add_child(cap)
	if animate:
		root.scale = Vector3.ZERO
		var tw := create_tween()
		tw.tween_property(root, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK)
		Vfx.burst(self, global_position + root.position, col, 14, 2.5)


func _on_spot(_who: Node3D) -> void:
	var have := GameState.item_count(ITEM)
	if have <= 0:
		EventBus.toast.emit("Você ainda não tem enfeites. Procure pelo mapa: eles brilham no chão.")
		return
	var n := mini(have, TOTAL - _count)
	GameState.remove_item(ITEM, n)
	for k in n:
		_place(_count + k, true)
	_count += n
	GameState.set_flag("ornaments", _count)
	Audio.sfx("gift")
	EventBus.toast.emit("Enfeites pendurados: %d/%d" % [_count, TOTAL])
	Quests.add_progress(QUEST, "enfeites", n)
	if _count >= TOTAL:
		GameState.set_flag("orn_all", true)
		Quests.complete(QUEST)
		EventBus.toast.emit("A árvore ficou linda! A Prefeita vai querer ver.")
