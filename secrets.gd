class_name Secrets
extends Node3D
## Segredos do casal espalhados pelo mundo. Nada é explicado: cada um é um cantinho
## com uma pequena cena. São 5 no total (o quadro da estufa fica em village_npcs.gd).
## Descobertos aparecem no diário como "Segredos x/5", sem revelar quais.

const WOOD := Color(0.35, 0.22, 0.13)

var _t: Terrain
var _props: WorldProps
var _mats := {}

var _bench_pos := Vector3.ZERO
var _bench_yaw := 0.0
var _bench_spot: Spot
var _bench_busy := false


func build(terrain: Terrain, props: WorldProps) -> void:
	_t = terrain
	_props = props
	_build_cafe()
	_build_clothesline()
	_build_bench_spot()
	_build_box()


# ---------------------------------------------------------------- helpers

func _mat(color: Color, unshaded := false) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), unshaded]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, unshaded := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color, unshaded)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 10
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	parent.add_child(body)


## Altura do chão, sem ficar abaixo do gelo do lago.
func _ground(x: float, z: float) -> float:
	var h := _t.height_at(x, z)
	if _t.lake_dist(x, z) < Terrain.LAKE_RADIUS:
		h = maxf(h, Terrain.LAKE_LEVEL + 0.13)
	return h


func _spot(pos: Vector3, prompt: String, radius: float, handler: Callable) -> Spot:
	var s := Spot.new()
	s.prompt = prompt
	s.radius = radius
	s.position = pos
	s.handler = handler
	add_child(s)
	return s


# ------------------------------------------------------- 1. café da manhã

func _build_cafe() -> void:
	var p := Vector3(126.0, 0.0, 25.0)
	p.y = _ground(p.x, p.z)
	var root := Node3D.new()
	root.position = p
	root.rotation.y = 0.5
	add_child(root)

	_box(root, Vector3(1.7, 0.08, 1.0), Vector3(0, 0.78, 0), WOOD)
	for sx in [-0.75, 0.75]:
		for sz in [-0.4, 0.4]:
			_box(root, Vector3(0.08, 0.78, 0.08), Vector3(sx, 0.39, sz), WOOD)
	_box(root, Vector3(1.0, 0.01, 0.7), Vector3(0, 0.83, 0), Color(0.88, 0.22, 0.25))
	_solid(root, Vector3(1.7, 0.9, 1.0), Vector3(0, 0.45, 0))
	for sz in [-1.0, 1.0]:
		_cyl(root, 0.25, 0.08, Vector3(0, 0.46, sz), WOOD)
		_cyl(root, 0.06, 0.44, Vector3(0, 0.22, sz), WOOD)

	# Sacola de pães e duas xícaras.
	_box(root, Vector3(0.34, 0.4, 0.2), Vector3(-0.45, 1.04, 0.0), Color(0.86, 0.74, 0.55))
	for k in 3:
		var loaf := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.06
		cm.height = 0.34
		loaf.mesh = cm
		loaf.material_override = _mat(Color(0.76, 0.52, 0.27))
		loaf.rotation_degrees = Vector3(0, 0, 80)
		loaf.position = Vector3(-0.45 + (k - 1) * 0.06, 1.3, (k - 1) * 0.05)
		root.add_child(loaf)
	for sx in [0.15, 0.55]:
		_cyl(root, 0.07, 0.1, Vector3(sx, 0.9, 0.05), Color(0.95, 0.95, 0.98))

	var steam := CPUParticles3D.new()
	steam.position = Vector3(0.35, 0.98, 0.05)
	steam.amount = 14
	steam.lifetime = 2.2
	steam.direction = Vector3(0, 1, 0)
	steam.spread = 12.0
	steam.gravity = Vector3(0, 0.15, 0)
	steam.initial_velocity_min = 0.25
	steam.initial_velocity_max = 0.45
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(0.25, 0.01, 0.04)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.32)
	quad.material = m
	steam.mesh = quad
	root.add_child(steam)

	_spot(Vector3(p.x, p.y, p.z), "Examinar a mesa", 3.2, _on_cafe)


func _on_cafe(_who: Node3D) -> void:
	var delivering := Quests.is_active("paes_quentinhos") and GameState.item_count("sacola_paes") > 0
	if delivering:
		Spot.say(get_tree(), "egg_cafe_deliver", _finish_bread_delivery)
	else:
		Spot.say(get_tree(), "egg_cafe", func() -> void: Spot.found("cafe_manha"))


func _finish_bread_delivery() -> void:
	GameState.remove_item("sacola_paes")
	Quests.add_progress("paes_quentinhos", "entregar")
	Quests.complete("paes_quentinhos")
	GameState.set_flag("bonus_dano", true)
	EventBus.toast.emit("Pão da sorte: +6 de dano para sempre")
	Spot.found("cafe_manha")


# ------------------------------------------------------------- 2. varal

func _build_clothesline() -> void:
	var a := deg_to_rad(195.0)
	var p := Vector3(cos(a) * 38.0, 0.0, sin(a) * 38.0)
	p.y = _t.height_at(p.x, p.z)
	var root := Node3D.new()
	root.position = p
	root.rotation.y = atan2(-p.x, -p.z)   # a frente (+Z) olha para a praça
	add_child(root)

	for sx in [-2.2, 2.2]:
		_box(root, Vector3(0.12, 2.5, 0.12), Vector3(sx, 1.25, 0), WOOD)
		_solid(root, Vector3(0.3, 2.5, 0.3), Vector3(sx, 1.25, 0))
	_box(root, Vector3(4.4, 0.03, 0.03), Vector3(0, 2.3, 0), Color(0.85, 0.85, 0.8))

	# Camisa listrada (azul, branco e vermelho), pendurada pela barra de cima.
	var stripes := [Color(0.10, 0.25, 0.65), Color(0.96, 0.96, 0.98), Color(0.78, 0.10, 0.16)]
	var shirt := Node3D.new()
	shirt.position = Vector3(-0.6, 1.6, 0.0)
	root.add_child(shirt)
	for k in 6:
		_box(shirt, Vector3(0.11, 0.7, 0.03), Vector3(-0.275 + 0.11 * k, 0.0, 0.0), stripes[k % 3])
	for sx in [-1.0, 1.0]:
		var sleeve := _box(shirt, Vector3(0.3, 0.12, 0.03), Vector3(sx * 0.42, 0.27, 0.0), stripes[0 if sx < 0.0 else 2])
		sleeve.rotation.z = sx * -0.5
	# Short preto ao lado.
	_box(root, Vector3(0.44, 0.38, 0.03), Vector3(0.45, 2.08, 0.0), Color(0.08, 0.08, 0.10))
	_box(root, Vector3(0.2, 0.3, 0.03), Vector3(0.34, 1.75, 0.0), Color(0.08, 0.08, 0.10))
	_box(root, Vector3(0.2, 0.3, 0.03), Vector3(0.56, 1.75, 0.0), Color(0.08, 0.08, 0.10))

	_spot(p, "Examinar o varal", 3.4, _on_clothesline)


func _on_clothesline(_who: Node3D) -> void:
	Spot.say(get_tree(), "egg_camisa", func() -> void: Spot.found("camisa"))


# --------------------------------------------------------------- 3. banco
# O banco em si é construído em world_props.gd; aqui só colocamos o ponto "Sentar".

func _build_bench_spot() -> void:
	var c := Terrain.LAKE_CENTER
	_bench_pos = Vector3(c.x, 0.0, c.y - 47.0)
	_bench_pos.y = _ground(_bench_pos.x, _bench_pos.z)
	_bench_yaw = atan2(-(_bench_pos.x - c.x), -(_bench_pos.z - c.y))
	_bench_spot = _spot(_bench_pos + Basis(Vector3.UP, _bench_yaw) * Vector3(0, 0, 1.4), "Sentar", 3.2, _on_bench)


func _on_bench(who: Node3D) -> void:
	if _bench_busy:
		return
	var player := who as Player
	var comp := get_tree().get_first_node_in_group("companion") as Companion
	var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
	if player == null or comp == null or box == null or box.is_active():
		return
	_bench_busy = true
	_bench_spot.enabled = false
	Spot.found("banco")

	var basis := Basis(Vector3.UP, _bench_yaw)
	var seat_v := _bench_pos + basis * Vector3(-0.45, 0.1, 0.05)
	var seat_d := _bench_pos + basis * Vector3(0.45, 0.1, 0.05)
	var stand_v := _bench_pos + basis * Vector3(-0.6, 0.6, 1.7)
	var stand_d := _bench_pos + basis * Vector3(0.6, 0.6, 1.7)
	var old_dist := player.cam_distance

	# Cena: as duas sentam, a neve para, vagalumes aparecem e toca uma caixinha de música.
	comp.hold = true
	comp.global_position = seat_d
	comp.model_node().rotation.y = _bench_yaw
	comp.model_node().set_sitting(true)
	player.sit(seat_v, _bench_yaw)

	var snow_nodes := get_tree().get_nodes_in_group("snow")
	for n in snow_nodes:
		(n as CPUParticles3D).emitting = false
	var flies := _make_fireflies()
	Audio.play_music("musicbox", 2.0)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(player, "yaw", player.yaw + 0.9, 7.0)
	tw.tween_property(player, "cam_distance", 4.2, 7.0)

	box.start(Dialogues.get_lines("egg_banco"))
	await box.finished
	await get_tree().create_timer(6.0).timeout
	box.start(Dialogues.get_lines("egg_banco_fim"))
	await box.finished

	# Volta ao normal.
	flies.queue_free()
	for n in snow_nodes:
		(n as CPUParticles3D).emitting = true
	Audio.play_music("theme", 2.5)
	comp.model_node().set_sitting(false)
	comp.global_position = stand_d
	comp.hold = false
	player.cam_distance = old_dist
	player.stand(stand_v)
	_bench_spot.enabled = true
	_bench_busy = false


func _make_fireflies() -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.position = _bench_pos + Vector3(0, 1.6, 0.5)
	f.amount = 26
	f.lifetime = 5.0
	f.preprocess = 3.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 5.0
	f.direction = Vector3(0, 1, 0)
	f.spread = 180.0
	f.gravity = Vector3.ZERO
	f.initial_velocity_min = 0.2
	f.initial_velocity_max = 0.6
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.95, 0.5)
	quad.material = m
	f.mesh = quad
	add_child(f)
	return f


# ----------------------------------------------------------------- 4. caixa

func _build_box() -> void:
	var c := Vector2(78.6, 80.8)
	c = _props.find_clear(c.x, c.y, 1.2)
	var p := Vector3(c.x, _t.height_at(c.x, c.y), c.y)
	var root := Node3D.new()
	root.position = p
	root.rotation.y = 0.7
	add_child(root)
	_box(root, Vector3(0.9, 0.45, 0.6), Vector3(0, 0.23, 0), Color(0.45, 0.28, 0.16))
	_box(root, Vector3(0.94, 0.16, 0.64), Vector3(0, 0.53, 0), Color(0.52, 0.33, 0.19))
	_box(root, Vector3(0.12, 0.2, 0.05), Vector3(0, 0.42, 0.32), Color(0.95, 0.78, 0.30), true)
	_solid(root, Vector3(0.94, 0.62, 0.64), Vector3(0, 0.31, 0))
	_spot(p, "Abrir a caixa", 2.6, _on_box)


func _on_box(_who: Node3D) -> void:
	if GameState.has_egg("caixa"):
		Spot.say(get_tree(), "egg_caixa_vazia")
		return
	Spot.say(get_tree(), "egg_caixa", _take_box_items)


func _take_box_items() -> void:
	GameState.add_item("carta_selada")
	EventBus.toast.emit("Você guardou: Carta selada")
	Spot.found("caixa")
