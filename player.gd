class_name Player
extends CharacterBody3D
## Vanessa: movimentação relativa à câmera, corrida, pulo, esquiva (rolamento),
## combate (combo, defesa, habilidade), chocolate quente, morte e retorno.
## Câmera em terceira pessoa com colisão (SpringArm3D).

const WALK_SPEED := 5.0
const SPRINT_SPEED := 9.0
const JUMP_VELOCITY := 7.5
const GRAVITY := 20.0
const ACCEL := 16.0
const AIR_ACCEL := 5.0
const DODGE_SPEED := 13.0
const DODGE_TIME := 0.5
const DODGE_COOLDOWN := 0.4
const MOUSE_SENS := 0.0028

const ATTACK_COOLDOWN := 0.5
const ATTACK_HIT_TIME := 0.14
const ATTACK_TIME := 0.34
const ATTACK_RANGE := 2.7
const COMBO_WINDOW := 0.9
const SPECIAL_COOLDOWN := 9.0
const SPECIAL_RADIUS := 6.5
const SPECIAL_UNLOCK_LEVEL := 2
const INVULN_TIME := 0.7
const RESPAWN_DELAY := 2.6

var yaw := 0.0
var pitch := -0.3
var cam_distance := 6.5
## Quando true, ignora andar/pular/esquivar/atacar (diálogos, morte). A câmera continua livre.
var controls_locked := false
var health: HealthComponent
var respawn_pos := Vector3.ZERO

var _dodge_t := 0.0
var _dodge_cd := 0.0
var _dodge_dir := Vector3.ZERO
var _atk_t := -1.0
var _atk_cd := 0.0
var _atk_hit_done := true
var _combo := 0
var _combo_t := 0.0
var _special_cd := 0.0
var _invuln := 0.0
var _blocking := false
var _dead := false
var _knock := Vector3.ZERO
var _knock_t := 0.0
var _step_t := 0.0
var _shake := 0.0
var _model: CharacterModel
var _pivot: Node3D
var _arm: SpringArm3D
var _cam: Camera3D
var _spawn := Vector3.ZERO


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.7
	floor_max_angle = deg_to_rad(52.0)
	_spawn = global_position
	respawn_pos = global_position

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	cs.shape = cap
	cs.position = Vector3(0, 0.875, 0)
	add_child(cs)

	_model = CharacterModel.new()
	add_child(_model)
	# Vanessa: pele morena, cabelo preto médio, casaco vermelho de aventureira.
	_model.build(false, Color(0.72, 0.52, 0.40), Color(0.72, 0.10, 0.15), Color(0.96, 0.92, 0.84), Color(0.96, 0.92, 0.84), CharacterModel.HAIR_BLACK, "vanessa")
	_model.add_sword(GameState.item_count("espada_azevinho") > 0)

	health = HealthComponent.new()
	add_child(health)
	health.setup(GameState.max_hp())
	var saved := GameState.hp()
	health.hp = saved if saved > 0.0 else GameState.max_hp()
	health.changed.connect(_on_health_changed)
	EventBus.level_up.connect(_on_level_up)

	_pivot = Node3D.new()
	_pivot.top_level = true
	add_child(_pivot)
	_pivot.global_position = global_position + Vector3(0, 1.6, 0)
	_arm = SpringArm3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.3
	_arm.shape = sphere
	_arm.spring_length = cam_distance
	_arm.collision_mask = 1
	_pivot.add_child(_arm)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.1
	_cam.far = 700.0
	_cam.current = true
	_arm.add_child(_cam)
	_apply_camera_rotation()
	EventBus.hp_changed.emit(health.hp, health.max_hp)


# ------------------------------------------------------------- consultas

func is_dodging() -> bool:
	return _dodge_t > 0.0


func is_dead() -> bool:
	return _dead


func is_blocking() -> bool:
	return _blocking


func special_cooldown_left() -> float:
	return _special_cd


func model_yaw() -> float:
	return _model.rotation.y


## Coloca a câmera imediatamente atrás da jogadora (usar após teleportar).
func snap_camera() -> void:
	_pivot.global_position = global_position + Vector3(0, 1.6, 0)


## Volta a usar a câmera da Vanessa (depois de uma cena com câmera própria).
func use_camera() -> void:
	_cam.current = true


## Senta a Vanessa em `pos`, de frente para `facing_yaw`. Desliga a física até `stand()`.
func sit(pos: Vector3, facing_yaw: float) -> void:
	controls_locked = true
	velocity = Vector3.ZERO
	global_position = pos
	_model.rotation.y = facing_yaw
	_model.set_sitting(true)
	set_physics_process(false)


## Levanta a Vanessa e a coloca em `pos`.
func stand(pos: Vector3) -> void:
	_model.set_sitting(false)
	global_position = pos
	velocity = Vector3.ZERO
	set_physics_process(true)
	controls_locked = false
	snap_camera()


func refresh_equipment() -> void:
	_model.add_sword(GameState.item_count("espada_azevinho") > 0)


func heal(amount: float) -> void:
	health.heal(amount)
	Vfx.ring(get_parent(), global_position, 2.0, Color(0.5, 1.0, 0.65, 0.9), 0.6)
	Audio.sfx("heal")


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


# ------------------------------------------------------------------ entrada

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * MOUSE_SENS
		pitch = clampf(pitch - event.relative.y * MOUSE_SENS, -1.25, 0.55)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_distance = clampf(cam_distance - 0.6, 3.0, 12.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_distance = clampf(cam_distance + 0.6, 3.0, 12.0)


func _apply_camera_rotation() -> void:
	_pivot.rotation = Vector3(pitch, yaw, 0.0)
	_arm.spring_length = cam_distance


# ----------------------------------------------------------------- combate

func _on_health_changed(hp: float, max_hp: float) -> void:
	GameState.set_hp(hp)
	EventBus.hp_changed.emit(hp, max_hp)


func _on_level_up(level: int) -> void:
	health.max_hp = GameState.max_hp()
	health.refill()
	Audio.sfx("levelup")
	EventBus.toast.emit("Nível %d!" % level)
	Vfx.ring(get_parent(), global_position, 4.0, Color(1.0, 0.85, 0.4, 0.9), 0.8)
	Vfx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.5), 24, 6.0)
	if level == SPECIAL_UNLOCK_LEVEL:
		EventBus.toast.emit("Habilidade desbloqueada: Rajada de Luz (Q)")


func _nearest_enemy(max_dist: float) -> Enemy:
	var best: Enemy = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Enemy
		if en == null or en.is_dead():
			continue
		var d := global_position.distance_to(en.global_position)
		if d < best_d:
			best_d = d
			best = en
	return best


func _start_attack() -> void:
	var target := _nearest_enemy(6.0)
	var face := yaw + PI
	if target != null:
		var d := target.global_position - global_position
		face = atan2(d.x, d.z)
	_model.rotation.y = face
	_combo = (_combo + 1) % 3 if _combo_t > 0.0 else 0
	_combo_t = COMBO_WINDOW
	_atk_t = 0.0
	_atk_hit_done = false
	_atk_cd = ATTACK_COOLDOWN
	_model.play_attack(_combo)
	Audio.sfx("swing", -4.0, 1.0 + 0.08 * float(_combo))
	var fwd := Vector3(sin(face), 0.0, cos(face))
	velocity.x += fwd.x * 3.5
	velocity.z += fwd.z * 3.5


func _do_hit() -> void:
	var dmg := GameState.player_damage() * (1.6 if _combo == 2 else 1.0)
	var fwd := Vector3(sin(_model.rotation.y), 0.0, cos(_model.rotation.y))
	var hit_any := false
	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Enemy
		if en == null or en.is_dead():
			continue
		var to := en.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist > ATTACK_RANGE + en.body_radius:
			continue
		if dist > 0.01 and fwd.dot(to.normalized()) < 0.35:
			continue
		en.take_hit(dmg, global_position, 6.0 + 2.0 * float(_combo))
		hit_any = true
	if hit_any:
		Audio.sfx("hit", -2.0, 0.95 + 0.1 * float(_combo))
		add_shake(0.07)


func _try_special() -> void:
	if GameState.level() < SPECIAL_UNLOCK_LEVEL:
		EventBus.toast.emit("Rajada de Luz: disponível no nível %d" % SPECIAL_UNLOCK_LEVEL)
		return
	if _special_cd > 0.0:
		return
	_special_cd = SPECIAL_COOLDOWN
	Audio.sfx("magic")
	Vfx.ring(get_parent(), global_position, SPECIAL_RADIUS, Color(1.0, 0.85, 0.4, 0.9), 0.5)
	Vfx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.9, 0.5), 30, 8.0)
	_model.play_attack(2)
	add_shake(0.2)
	var dmg := GameState.player_damage() * 2.2
	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Enemy
		if en == null or en.is_dead():
			continue
		if global_position.distance_to(en.global_position) <= SPECIAL_RADIUS + en.body_radius:
			en.take_hit(dmg, global_position, 12.0)


func _use_chocolate() -> void:
	if health.hp >= health.max_hp:
		EventBus.toast.emit("Sua vida já está cheia")
		return
	if GameState.remove_item("chocolate_quente"):
		health.heal(Items.HEAL_CHOCOLATE)
		Audio.sfx("drink")
		Vfx.burst(get_parent(), global_position + Vector3(0, 1.4, 0), Color(0.6, 1.0, 0.7), 10, 3.0)
	else:
		EventBus.toast.emit("Você não tem chocolate quente")


## Chamado pelos inimigos. Retorna true se o golpe acertou de fato.
func receive_hit(amount: float, from_pos: Vector3) -> bool:
	if _dead or is_dodging() or _invuln > 0.0:
		return false
	var to_att := from_pos - global_position
	to_att.y = 0.0
	var fwd := Vector3(sin(_model.rotation.y), 0.0, cos(_model.rotation.y))
	var blocked := _blocking and (to_att.length() < 0.01 or fwd.dot(to_att.normalized()) > 0.2)
	var dmg := amount * (0.25 if blocked else 1.0)
	if GameState.get_flag("easy_mode"):
		dmg *= 0.6
	health.take_damage(dmg, from_pos)
	_invuln = INVULN_TIME
	add_shake(0.2)
	Audio.sfx("hit" if blocked else "hurt", -2.0)
	var away := -to_att
	if away.length() > 0.01:
		_knock = away.normalized() * (3.0 if blocked else 7.0)
		_knock_t = 0.18
	if health.is_dead():
		_die()
	return true


func _die() -> void:
	_dead = true
	controls_locked = true
	_blocking = false
	_model.set_block(false)
	EventBus.player_died.emit()
	var tw := create_tween()
	tw.tween_property(_model, "rotation:x", -1.45, 0.5)
	await get_tree().create_timer(RESPAWN_DELAY).timeout
	_respawn()


func _respawn() -> void:
	global_position = respawn_pos
	velocity = Vector3.ZERO
	_model.rotation.x = 0.0
	_model.position = Vector3.ZERO
	health.max_hp = GameState.max_hp()
	health.refill()
	_dead = false
	controls_locked = false
	_invuln = 2.0
	snap_camera()
	EventBus.player_respawned.emit()


# ------------------------------------------------------------------ física

func _update_attack(delta: float) -> void:
	if _atk_t < 0.0:
		return
	_atk_t += delta
	if not _atk_hit_done and _atk_t >= ATTACK_HIT_TIME:
		_atk_hit_done = true
		_do_hit()
	if _atk_t >= ATTACK_TIME:
		_atk_t = -1.0


func _physics_process(delta: float) -> void:
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_atk_cd = maxf(0.0, _atk_cd - delta)
	_special_cd = maxf(0.0, _special_cd - delta)
	_invuln = maxf(0.0, _invuln - delta)
	_combo_t = maxf(0.0, _combo_t - delta)

	var can_act := not controls_locked and not _dead
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

	var input := Vector2.ZERO
	if can_act:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_dir := Basis(Vector3.UP, yaw) * Vector3(input.x, 0.0, input.y)

	_blocking = can_act and captured and Input.is_action_pressed("block") and is_on_floor() and _atk_t < 0.0 and _dodge_t <= 0.0
	_model.set_block(_blocking)
	var sprinting := can_act and Input.is_action_pressed("sprint") and input.length() > 0.1 and not _blocking

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump") and _dodge_t <= 0.0 and can_act:
		velocity.y = JUMP_VELOCITY

	if Input.is_action_just_pressed("dodge") and can_act and _dodge_cd <= 0.0 and _dodge_t <= 0.0 and is_on_floor():
		_dodge_t = DODGE_TIME
		_atk_t = -1.0
		_dodge_dir = move_dir.normalized() if move_dir.length() > 0.1 else Vector3(sin(_model.rotation.y), 0.0, cos(_model.rotation.y))

	if can_act and captured:
		if Input.is_action_just_pressed("attack") and _atk_cd <= 0.0 and not _blocking and _dodge_t <= 0.0:
			_start_attack()
		if Input.is_action_just_pressed("ability") and _dodge_t <= 0.0:
			_try_special()
		if Input.is_action_just_pressed("use_item"):
			_use_chocolate()
	_update_attack(delta)

	var mult := 1.0
	if _atk_t >= 0.0:
		mult = 0.5
	elif _blocking:
		mult = 0.45

	if _dodge_t > 0.0:
		_dodge_t -= delta
		velocity.x = _dodge_dir.x * DODGE_SPEED
		velocity.z = _dodge_dir.z * DODGE_SPEED
		_model.rotation.y = atan2(_dodge_dir.x, _dodge_dir.z)
		_model.set_roll(1.0 - clampf(_dodge_t / DODGE_TIME, 0.0, 1.0))
		if _dodge_t <= 0.0:
			_dodge_cd = DODGE_COOLDOWN
			_model.set_roll(0.0)
	elif _knock_t > 0.0:
		_knock_t -= delta
		velocity.x = _knock.x
		velocity.z = _knock.z
	else:
		var target_speed := (SPRINT_SPEED if sprinting else WALK_SPEED) * mult
		var accel := ACCEL if is_on_floor() else AIR_ACCEL
		var target := move_dir * target_speed
		velocity.x = move_toward(velocity.x, target.x, accel * target_speed * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * target_speed * delta)
		if _blocking:
			_model.rotation.y = lerp_angle(_model.rotation.y, yaw + PI, 1.0 - exp(-14.0 * delta))
		elif move_dir.length() > 0.1 and _atk_t < 0.0:
			var want := atan2(move_dir.x, move_dir.z)
			_model.rotation.y = lerp_angle(_model.rotation.y, want, 1.0 - exp(-14.0 * delta))

	move_and_slide()

	if global_position.y < -40.0:
		global_position = respawn_pos
		velocity = Vector3.ZERO

	var hspeed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspeed > 1.5 and _dodge_t <= 0.0:
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.28 if sprinting else 0.42
			Audio.sfx("step", -9.0, randf_range(0.9, 1.15))
	if _dodge_t <= 0.0 and not _dead:
		_model.animate(delta, hspeed / WALK_SPEED, not is_on_floor())


func _process(delta: float) -> void:
	_apply_camera_rotation()
	var goal := global_position + Vector3(0, 1.6, 0)
	_pivot.global_position = _pivot.global_position.lerp(goal, 1.0 - exp(-14.0 * delta))
	if _shake > 0.0:
		_cam.h_offset = randf_range(-1.0, 1.0) * _shake
		_cam.v_offset = randf_range(-1.0, 1.0) * _shake
		_shake = maxf(0.0, _shake - delta * 0.9)
	else:
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0
