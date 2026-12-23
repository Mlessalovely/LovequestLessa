class_name Enemy
extends CharacterBody3D
## Inimigo de gelo com máquina de estados: parado, patrulha, perseguição, preparo do golpe,
## golpe, atordoado, retorno e morte. O mesmo script serve ao Gelinho e ao chefe
## (Guardiã Gélida), que ganha uma pancada em área com aviso no chão.

enum State { IDLE, PATROL, CHASE, WINDUP, ATTACK, HURT, RETURN, DEAD }

signal died(enemy: Enemy)

const GRAVITY := 22.0
const TYPES := {
	"gelinho": {
		"name": "Gelinho", "hp": 60.0, "speed": 4.2, "damage": 12.0, "detect": 14.0, "lose": 26.0,
		"leash": 40.0, "xp": 25, "scale": 1.0, "boss": false, "attack_range": 2.0, "windup": 0.55,
		"drop": 0.25,
		"body": Color(0.62, 0.86, 1.0), "glow": Color(0.2, 0.5, 0.95), "eye": Color(1.0, 0.85, 0.35),
	},
	"guardiao_geada": {
		"name": "Guardião da Geada", "hp": 1100.0, "speed": 5.0, "damage": 24.0, "detect": 40.0, "lose": 90.0,
		"leash": 70.0, "xp": 300, "scale": 2.2, "boss": true, "attack_range": 3.6, "windup": 0.8,
		"drop": 0.0,
		"body": Color(0.50, 0.62, 0.95), "glow": Color(0.30, 0.55, 1.0), "eye": Color(1.0, 0.35, 0.3),
	},
}

var type_id := "gelinho"
var spawn_pos := Vector3.ZERO
var state: State = State.IDLE
var body_radius := 0.5
var center_height := 0.9
var health: HealthComponent

var _cfg: Dictionary = {}
var _scale_f := 1.0
var _is_boss := false
var _visual: Node3D
var _body_mat: StandardMaterial3D
var _bar_root: Node3D
var _bar_fill: MeshInstance3D
var _player: Player
var _state_t := 0.0
var _idle_time := 2.0
var _patrol_target := Vector3.ZERO
var _sidestep_t := 0.0
var _sidestep_sign := 1.0
var _stuck := 0.0
var _pending := "melee"
var _slam_cd := 5.0
var _anim_t := 0.0
var _telegraph: Node3D
var _volley_cd := 4.0
var _phase2 := false
var _shards: Array[Node3D] = []
var _cape: Node3D
var _rain_cd := 9.0
var _intro := false
var _rise := 0.0
var _said_rain := false


static func make(id: String, pos: Vector3) -> Enemy:
	var e := Enemy.new()
	e.type_id = id
	e.spawn_pos = pos
	return e


func is_dead() -> bool:
	return state == State.DEAD


## Entrada do chefe: ele sobe do chão, parado e sem poder ser ferido, até `end_intro()`.
func begin_intro() -> void:
	_intro = true
	_rise = -3.8
	create_tween().tween_property(self, "_rise", 0.0, 2.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Vfx.ring(get_parent(), global_position, 8.0, Color(0.7, 0.9, 1.0, 0.9), 1.1)
	Vfx.burst(get_parent(), global_position + Vector3(0.0, 0.4, 0.0), Color(0.85, 0.95, 1.0), 40, 8.0)
	Audio.sfx("slam", 0.0, 0.5)


func end_intro() -> void:
	_intro = false
	_slam_cd = 3.0
	_volley_cd = 5.0
	_rain_cd = 9.0
	_enter(State.CHASE)
	EventBus.boss_bar.emit(true, String(_cfg["name"]), health.hp, health.max_hp)


func _ready() -> void:
	_cfg = TYPES[type_id]
	_scale_f = float(_cfg["scale"])
	_is_boss = bool(_cfg["boss"])
	body_radius = 0.5 * _scale_f
	center_height = 0.9 * _scale_f
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	floor_snap_length = 0.7
	floor_max_angle = deg_to_rad(52.0)

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5 * _scale_f
	cap.height = 1.7 * _scale_f
	cs.shape = cap
	cs.position = Vector3(0.0, 0.85 * _scale_f, 0.0)
	add_child(cs)

	health = HealthComponent.new()
	add_child(health)
	health.setup(float(_cfg["hp"]))
	health.died.connect(_on_died)

	_build_visual()
	if not _is_boss:
		_build_bar()
	global_position = spawn_pos
	_patrol_target = spawn_pos


# --------------------------------------------------------------- visual

func _prism(parent: Node3D, size: Vector3, pos: Vector3, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = _body_mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)


func _ball(parent: Node3D, radius: float, pos: Vector3, mat: Material, squash: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = squash
	parent.add_child(mi)


func _build_visual() -> void:
	_visual = Node3D.new()
	_visual.scale = Vector3.ONE * _scale_f
	add_child(_visual)

	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = _cfg["body"]
	_body_mat.roughness = 0.25
	_body_mat.emission_enabled = true
	_body_mat.emission = _cfg["glow"]
	_body_mat.emission_energy_multiplier = 0.6

	var eye_mat := StandardMaterial3D.new()
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = _cfg["eye"]

	_ball(_visual, 0.52, Vector3(0.0, 0.7, 0.0), _body_mat, Vector3(1.0, 1.15, 0.9))
	_ball(_visual, 0.32, Vector3(0.0, 1.5, 0.0), _body_mat)
	_ball(_visual, 0.065, Vector3(-0.13, 1.55, 0.27), eye_mat)
	_ball(_visual, 0.065, Vector3(0.13, 1.55, 0.27), eye_mat)
	for sx in [-1.0, 1.0]:
		_prism(_visual, Vector3(0.26, 0.7, 0.26), Vector3(sx * 0.58, 1.2, 0.0), Vector3(0.0, 0.0, -sx * 0.5))
		_ball(_visual, 0.14, Vector3(sx * 0.66, 0.7, 0.12), _body_mat, Vector3(1.0, 2.2, 1.0))
		_ball(_visual, 0.17, Vector3(sx * 0.25, 0.14, 0.05), _body_mat)
	for i in 3:
		_prism(_visual, Vector3(0.24, 0.65 - i * 0.1, 0.24), Vector3((i - 1) * 0.3, 1.0 + (1 - absi(i - 1)) * 0.25, -0.4), Vector3(-0.5, 0.0, (i - 1) * 0.35))
	if _is_boss:
		_build_boss_extras()


## Coroa de gelo, capa, núcleo brilhante no peito e estilhaços que giram em volta.
func _build_boss_extras() -> void:
	for i in 7:
		var a := TAU * i / 7.0
		_prism(_visual, Vector3(0.16, 0.62, 0.16), Vector3(cos(a) * 0.3, 1.92, sin(a) * 0.3), Vector3(sin(a) * 0.35, 0.0, -cos(a) * 0.35))
	var core := StandardMaterial3D.new()
	core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.albedo_color = Color(0.7, 0.95, 1.0)
	_ball(_visual, 0.2, Vector3(0.0, 0.85, 0.46), core)
	var cl := OmniLight3D.new()
	cl.light_color = Color(0.5, 0.8, 1.0)
	cl.light_energy = 1.6
	cl.omni_range = 9.0
	cl.position = Vector3(0.0, 1.0, 0.6)
	_visual.add_child(cl)
	# capa
	_cape = Node3D.new()
	_cape.position = Vector3(0.0, 1.35, -0.42)
	_visual.add_child(_cape)
	var cape_mat := StandardMaterial3D.new()
	cape_mat.albedo_color = Color(0.16, 0.22, 0.52)
	cape_mat.emission_enabled = true
	cape_mat.emission = Color(0.1, 0.2, 0.6)
	cape_mat.emission_energy_multiplier = 0.5
	var bm := BoxMesh.new()
	bm.size = Vector3(1.15, 1.5, 0.06)
	var cm := MeshInstance3D.new()
	cm.mesh = bm
	cm.material_override = cape_mat
	cm.position = Vector3(0.0, -0.7, -0.05)
	cm.rotation.x = 0.12
	_cape.add_child(cm)
	# estilhaços em órbita
	for i in 5:
		var s := Node3D.new()
		_prism(s, Vector3(0.2, 0.55, 0.2), Vector3.ZERO, Vector3.ZERO)
		_visual.add_child(s)
		_shards.append(s)


func _build_bar() -> void:
	_bar_root = Node3D.new()
	_bar_root.position = Vector3(0.0, 2.05 * _scale_f, 0.0)
	_bar_root.visible = false
	add_child(_bar_root)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.05, 0.05, 0.1)
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.billboard_keep_scale = true
	bg_mat.no_depth_test = true
	var fill_mat := StandardMaterial3D.new()
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.albedo_color = Color(0.95, 0.25, 0.3)
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_mat.billboard_keep_scale = true
	fill_mat.no_depth_test = true
	fill_mat.render_priority = 1
	var bg := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(1.0, 0.12)
	bg.mesh = bq
	bg.material_override = bg_mat
	_bar_root.add_child(bg)
	_bar_fill = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.94, 0.07)
	_bar_fill.mesh = fq
	_bar_fill.material_override = fill_mat
	_bar_root.add_child(_bar_fill)


func _update_bar() -> void:
	if _bar_fill == null:
		return
	var r := health.ratio()
	_bar_root.visible = r < 1.0 and not is_dead()
	_bar_fill.scale.x = maxf(r, 0.001)
	_bar_fill.position.x = -(1.0 - r) * 0.47


# ----------------------------------------------------------------- lógica

func _enter(s: State) -> void:
	if state == State.WINDUP and s != State.WINDUP:
		_body_mat.emission = _cfg["glow"]
		_body_mat.emission_energy_multiplier = 0.6
		if _telegraph != null and is_instance_valid(_telegraph):
			_telegraph.queue_free()
		_telegraph = null
	state = s
	_state_t = 0.0
	if s == State.CHASE and _is_boss:
		EventBus.boss_bar.emit(true, String(_cfg["name"]), health.hp, health.max_hp)


func _face(dir: Vector3, delta: float) -> void:
	if dir.length() > 0.01:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-10.0 * delta))


func _stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)


func _move_toward(target: Vector3, speed: float, delta: float) -> void:
	var dir := target - global_position
	dir.y = 0.0
	if dir.length() < 0.05:
		_stop(delta)
		return
	dir = dir.normalized()
	if _sidestep_t > 0.0:
		_sidestep_t -= delta
		dir = dir.rotated(Vector3.UP, _sidestep_sign * 1.1)
	velocity.x = move_toward(velocity.x, dir.x * speed, 30.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 30.0 * delta)
	_face(dir, delta)
	if is_on_wall() and speed > 1.0:
		_stuck += delta
	else:
		_stuck = maxf(0.0, _stuck - delta)
	if _stuck > 0.35:
		_stuck = 0.0
		_sidestep_t = 0.7
		_sidestep_sign = 1.0 if randf() < 0.5 else -1.0
		if is_on_floor():
			velocity.y = 6.5


func _flat_dist_to_spawn() -> float:
	return Vector2(global_position.x - spawn_pos.x, global_position.z - spawn_pos.z).length()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	_state_t += delta
	_slam_cd -= delta
	_volley_cd -= delta
	_rain_cd -= delta
	_anim_t += delta
	if _intro:
		_stop(delta)
		move_and_slide()
		return

	var player_ok := _player != null and not _player.is_dead()
	var to := Vector3.ZERO
	var dist := INF
	if player_ok:
		to = _player.global_position - global_position
		to.y = 0.0
		dist = to.length()

	# Longe da jogadora e parado: não gasta processamento à toa.
	if (state == State.IDLE or state == State.PATROL) and dist > 120.0:
		_stop(delta)
		move_and_slide()
		return

	var detect := float(_cfg["detect"])
	var speed := float(_cfg["speed"])
	if _is_boss and health.ratio() < 0.5:
		speed *= 1.3

	match state:
		State.IDLE:
			_stop(delta)
			if player_ok and dist < detect:
				_enter(State.CHASE)
			elif _state_t > _idle_time:
				var a := randf() * TAU
				var r := randf_range(3.0, 8.0)
				_patrol_target = spawn_pos + Vector3(cos(a) * r, 0.0, sin(a) * r)
				_enter(State.PATROL)
		State.PATROL:
			_move_toward(_patrol_target, speed * 0.45, delta)
			var flat := Vector2(global_position.x - _patrol_target.x, global_position.z - _patrol_target.z).length()
			if player_ok and dist < detect:
				_enter(State.CHASE)
			elif flat < 1.0 or _state_t > 6.0:
				_idle_time = randf_range(1.5, 3.5)
				_enter(State.IDLE)
		State.CHASE:
			if not player_ok or dist > float(_cfg["lose"]) or _flat_dist_to_spawn() > float(_cfg["leash"]):
				_enter(State.RETURN)
				if _is_boss:
					EventBus.boss_bar.emit(false, "", 0.0, 1.0)
			elif _is_boss and _phase2 and _rain_cd <= 0.0 and dist < 32.0:
				_begin_windup("rain", dist)
			elif _is_boss and _slam_cd <= 0.0 and dist < 12.0:
				_begin_windup("slam", dist)
			elif _is_boss and _volley_cd <= 0.0 and dist > 6.0 and dist < 26.0:
				_begin_windup("volley", dist)
			elif dist <= float(_cfg["attack_range"]):
				_begin_windup("melee", dist)
			else:
				_move_toward(_player.global_position, speed, delta)
		State.WINDUP:
			_stop(delta)
			_face(to, delta)
			if _state_t >= float(_cfg["windup"]):
				_do_attack(dist, to)
				_enter(State.ATTACK)
		State.ATTACK:
			_stop(delta)
			if _state_t >= 0.55:
				_enter(State.CHASE)
		State.HURT:
			_stop(delta * 0.3)
			if _state_t >= 0.28:
				_enter(State.CHASE)
		State.RETURN:
			_move_toward(spawn_pos, speed, delta)
			health.refill()
			_update_bar()
			if _flat_dist_to_spawn() < 1.5:
				_idle_time = 1.0
				_enter(State.IDLE)
			elif player_ok and dist < detect * 0.6 and _state_t > 2.0:
				_enter(State.CHASE)

	move_and_slide()
	_animate()


func _animate() -> void:
	var moving := Vector2(velocity.x, velocity.z).length() > 0.5
	_visual.position.y = _rise + (absf(sin(_anim_t * 7.0)) * 0.08 if moving else sin(_anim_t * 2.0) * 0.03)
	var pulse := 1.0
	if state == State.WINDUP:
		pulse = 1.0 + 0.18 * clampf(_state_t / float(_cfg["windup"]), 0.0, 1.0)
	_visual.scale = Vector3.ONE * _scale_f * pulse
	if _is_boss:
		var spd := 2.4 if _phase2 else 1.4
		for i in _shards.size():
			var a := _anim_t * spd + TAU * float(i) / float(_shards.size())
			_shards[i].position = Vector3(cos(a) * 1.25, 1.1 + sin(a * 2.0) * 0.25, sin(a) * 1.25)
			_shards[i].rotation.y = -a
		if _cape != null:
			_cape.rotation.x = 0.1 + sin(_anim_t * 2.2) * 0.08 + (0.25 if moving else 0.0)


func _begin_windup(kind: String, _dist: float) -> void:
	_pending = kind
	_enter(State.WINDUP)
	_body_mat.emission = Color(1.0, 0.25, 0.2)
	_body_mat.emission_energy_multiplier = 2.2
	if kind == "volley":
		_body_mat.emission = Color(0.6, 0.9, 1.0)
	if kind == "slam":
		_telegraph = Vfx.telegraph(get_parent(), global_position, 5.5, float(_cfg["windup"]) + 0.2)


func _do_attack(dist: float, to: Vector3) -> void:
	var damage := float(_cfg["damage"])
	var player_ok := _player != null and not _player.is_dead()
	if _pending == "volley":
		_fire_volley(to)
		_volley_cd = 4.0 if _phase2 else 6.0
		return
	if _pending == "rain":
		_ice_rain()
		_rain_cd = 8.0
		return
	if _pending == "slam":
		Audio.sfx("slam")
		Vfx.ring(get_parent(), global_position, 5.5, Color(0.7, 0.85, 1.0, 0.9), 0.5)
		Vfx.burst(get_parent(), global_position + Vector3(0.0, 0.3, 0.0), Color(0.8, 0.95, 1.0), 24, 7.0)
		if player_ok and dist < 5.5:
			_player.receive_hit(damage * 1.3, global_position)
		_slam_cd = 7.0
		return
	Audio.sfx("swing", -4.0, 0.7)
	if player_ok and dist < float(_cfg["attack_range"]) + 0.9:
		var fwd := Vector3(sin(_visual.rotation.y), 0.0, cos(_visual.rotation.y))
		if to.length() < 0.01 or fwd.dot(to.normalized()) > 0.2:
			_player.receive_hit(damage, global_position)


## Leque de estilhaços de gelo na direção da Vanessa (5 na segunda fase, 3 antes).
func _fire_volley(to: Vector3) -> void:
	Audio.sfx("slam", -6.0, 1.4)
	var base := atan2(to.x, to.z)
	var n := 5 if _phase2 else 3
	for k in n:
		var off := (float(k) - float(n - 1) * 0.5) * 0.28
		var dir := Vector3(sin(base + off), 0.0, cos(base + off))
		var s := IceShard.new()
		s.damage = float(_cfg["damage"]) * 0.7
		s.velocity = dir * 13.0
		s.origin = global_position
		get_parent().add_child(s)
		s.global_position = global_position + Vector3(0.0, 1.5 * _scale_f * 0.6, 0.0) + dir * 1.6


## Chuva de gelo: círculos de aviso em volta da Vanessa; o primeiro cai bem em cima dela.
func _ice_rain() -> void:
	if _player == null or _player.is_dead():
		return
	if not _said_rain:
		_said_rain = true
		EventBus.bark.emit("Guardião", "Congelem!")
	for k in 6:
		var off := Vector3.ZERO
		if k > 0:
			var a := randf() * TAU
			off = Vector3(cos(a), 0.0, sin(a)) * randf_range(2.5, 7.0)
		var p := IcePatch.new()
		p.delay = 1.2 + 0.12 * float(k)
		p.damage = float(_cfg["damage"]) * 0.8
		get_parent().add_child(p)
		p.global_position = _player.global_position + off


## Segunda fase: o Guardião se enfurece e chama dois gelinhos.
func _enter_phase2() -> void:
	_phase2 = true
	_slam_cd = minf(_slam_cd, 2.0)
	_rain_cd = 3.0
	EventBus.toast.emit("O Guardião se enfurece!")
	EventBus.bark.emit("Guardião", "Vocês ainda não viram o meu inverno de verdade!")
	Audio.sfx("slam", 0.0, 0.6)
	Vfx.ring(get_parent(), global_position, 8.0, Color(0.6, 0.85, 1.0, 0.9), 0.7)
	for k in 2:
		var a := PI * float(k) + 0.8
		var p := global_position + Vector3(cos(a) * 5.0, 0.3, sin(a) * 5.0)
		var g := Enemy.make("gelinho", p)
		g.position = p
		get_parent().add_child(g)


## Chamado por golpes da Vanessa e pelos projéteis da Days.
func take_hit(amount: float, from_pos: Vector3, knock: float = 5.0, from_ally: bool = false) -> void:
	if state == State.DEAD or _intro:
		return
	health.take_damage(amount, from_pos)
	var tint := Color(0.6, 0.95, 1.0) if from_ally else Color(1.0, 0.95, 0.7)
	Vfx.damage_number(get_parent(), global_position + Vector3(0.0, 2.1 * _scale_f, 0.0), amount, tint)
	if state == State.DEAD:
		return
	Vfx.burst(get_parent(), global_position + Vector3(0.0, center_height, 0.0), Color(0.8, 0.95, 1.0), 8, 4.0)
	if state != State.WINDUP:
		create_tween().tween_property(_body_mat, "emission_energy_multiplier", 0.6, 0.25).from(3.5)
	_update_bar()
	if _is_boss:
		EventBus.boss_bar.emit(true, String(_cfg["name"]), health.hp, health.max_hp)
		if not _phase2 and health.ratio() < 0.5:
			_enter_phase2()
	if state == State.IDLE or state == State.PATROL or state == State.RETURN:
		_enter(State.CHASE)
	if not _is_boss:
		var away := global_position - from_pos
		away.y = 0.0
		if away.length() > 0.01:
			var push := away.normalized() * knock
			velocity.x = push.x
			velocity.z = push.z
		velocity.y = 3.0
		_enter(State.HURT)


func _on_died() -> void:
	state = State.DEAD
	collision_layer = 0
	velocity = Vector3.ZERO
	remove_from_group("enemies")
	if _bar_root != null:
		_bar_root.visible = false
	if _telegraph != null and is_instance_valid(_telegraph):
		_telegraph.queue_free()
	var parent := get_parent()
	var pos := global_position + Vector3(0.0, center_height, 0.0)
	Audio.sfx("enemy_die")
	Vfx.burst(parent, pos, _cfg["body"], 26, 7.0)
	Vfx.ring(parent, global_position, 3.0 * _scale_f, Color(0.7, 0.9, 1.0, 0.8), 0.5)
	var xp_reward := int(_cfg["xp"])
	GameState.add_xp(xp_reward)
	EventBus.toast.emit("+%d XP" % xp_reward)
	if _is_boss:
		GameState.add_item("nucleo_gelido")
		EventBus.boss_bar.emit(false, "", 0.0, 1.0)
	elif randf() < float(_cfg["drop"]):
		GameState.add_item("chocolate_quente")
		EventBus.toast.emit("Você encontrou um chocolate quente")
	EventBus.enemy_killed.emit(type_id)
	died.emit(self)
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3.ZERO, 0.45)
	tw.tween_callback(queue_free)
