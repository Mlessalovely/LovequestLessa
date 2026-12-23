class_name Companion
extends CharacterBody3D
## Days: companheira controlada pelo jogo, com dois estados.
##  FOLLOW: segue a Vanessa, mantém distância, pula obstáculos baixos, teleporta se ficar presa.
##  COMBAT: quando um inimigo está em combate, mantém distância e dispara orbes mágicos.
## Também cura a Vanessa quando a vida está baixa e comenta o que acontece (falas "bark").
## Ela é invulnerável (os inimigos só atacam a Vanessa).

enum State { FOLLOW, COMBAT }

const GRAVITY := 20.0
const JUMP_VELOCITY := 7.0
const STOP_DIST := 2.6
const RESUME_DIST := 3.8
const MAX_SPEED := 10.0
const TELEPORT_DIST := 32.0
const STUCK_JUMP_TIME := 0.4
const STUCK_TELEPORT_TIME := 2.5
const ENGAGE_RANGE := 18.0
const CAST_RANGE_MIN := 5.0
const CAST_RANGE_MAX := 9.0
const LEASH_FROM_PLAYER := 14.0
const CAST_COOLDOWN := 1.3
const HEAL_COOLDOWN := 25.0
const HEAL_AMOUNT := 30.0
const BARK_COOLDOWN := 12.0

const COMBAT_LINES := [
	"Cuidado, eles são rápidos!", "Eu cubro você!", "Tem mais um ali!", "Gelo demais pra uma noite só...",
]
const KILL_LINES := ["Boa!", "Essa foi bonita.", "Um a menos!", "Derreteu!"]
const IDLE_LINES := [
	"Esse lugar é lindo... e um pouquinho assustador.",
	"Dá pra sentir a magia ficando mais fraca.",
	"Se a gente achar algum presente, metade é minha.",
	"Você anda rápido demais com esse casaco vermelho.",
	"Alguém aí disse chocolate quente?",
	"A neve combina com você. Só falei.",
]

var target: Node3D
## Enquanto true, um script (cena especial) controla a Days: ela fica parada.
var hold := false
var state: State = State.FOLLOW

var _model: CharacterModel
var _moving := false
var _stuck_t := 0.0
var _cast_cd := 0.0
var _heal_cd := 0.0
var _bark_cd := 8.0
var _idle_bark_t := 60.0
var _enemy: Enemy
var _seen_boss := false


func _ready() -> void:
	add_to_group("companion")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.7
	floor_max_angle = deg_to_rad(52.0)

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	cs.shape = cap
	cs.position = Vector3(0, 0.875, 0)
	add_child(cs)

	_model = CharacterModel.new()
	add_child(_model)
	# Days: pele mais clara, cabelo preto cacheado, casaco verde-floresta.
	_model.build(false, Color(0.94, 0.80, 0.69), Color(0.12, 0.36, 0.28), Color(0.95, 0.88, 0.70), Color(0.92, 0.74, 0.25), CharacterModel.HAIR_BLACK, "days")
	_model.add_staff()

	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.level_up.connect(_on_level_up)
	EventBus.boss_bar.connect(_on_boss_bar)
	EventBus.gift_collected.connect(_on_gift)


func model_node() -> CharacterModel:
	return _model


func _say(text: String, force: bool = false) -> void:
	if not force and _bark_cd > 0.0:
		return
	_bark_cd = BARK_COOLDOWN
	EventBus.bark.emit("Days", text)


func _pick_line(lines: Array) -> String:
	return lines[randi() % lines.size()]


func _pick_enemy() -> Enemy:
	var best: Enemy = null
	var best_d := ENGAGE_RANGE
	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Enemy
		if en == null or en.is_dead():
			continue
		if not (en.state == Enemy.State.CHASE or en.state == Enemy.State.WINDUP or en.state == Enemy.State.ATTACK or en.state == Enemy.State.HURT):
			continue
		var d := target.global_position.distance_to(en.global_position)
		if d < best_d:
			best_d = d
			best = en
	return best


func _physics_process(delta: float) -> void:
	if target == null or hold:
		return
	_cast_cd = maxf(0.0, _cast_cd - delta)
	_heal_cd = maxf(0.0, _heal_cd - delta)
	_bark_cd = maxf(0.0, _bark_cd - delta)
	_idle_bark_t -= delta

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > TELEPORT_DIST:
		_teleport_near_target()
		return

	_enemy = _pick_enemy()
	var previous := state
	state = State.COMBAT if _enemy != null else State.FOLLOW
	if state == State.COMBAT and previous == State.FOLLOW:
		_say(_pick_line(COMBAT_LINES))

	var want_dir := Vector3.ZERO
	var want_speed := 0.0
	var face_dir := Vector3.ZERO

	if state == State.COMBAT:
		var ev := _enemy.global_position - global_position
		ev.y = 0.0
		var edist := ev.length()
		var edir := ev.normalized() if edist > 0.01 else Vector3.ZERO
		face_dir = edir
		if dist > LEASH_FROM_PLAYER:
			want_dir = to.normalized()
			want_speed = MAX_SPEED
		elif edist > CAST_RANGE_MAX:
			want_dir = edir
			want_speed = 7.0
		elif edist < CAST_RANGE_MIN:
			want_dir = -edir
			want_speed = 6.0
		if _cast_cd <= 0.0 and edist <= CAST_RANGE_MAX + 3.0:
			_cast_at(_enemy)
	else:
		if _moving and dist < STOP_DIST:
			_moving = false
		elif not _moving and dist > RESUME_DIST:
			_moving = true
		if _moving:
			want_speed = clampf((dist - STOP_DIST) * 2.8 + 3.0, 3.0, MAX_SPEED)
			want_dir = to.normalized() if dist > 0.01 else Vector3.ZERO
		if _idle_bark_t <= 0.0:
			_idle_bark_t = randf_range(45.0, 90.0)
			_say(_pick_line(IDLE_LINES))

	_check_heal()

	velocity.x = move_toward(velocity.x, want_dir.x * want_speed, 40.0 * delta)
	velocity.z = move_toward(velocity.z, want_dir.z * want_speed, 40.0 * delta)

	# Detecção de "presa": quer andar mas quase não sai do lugar.
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if want_speed > 0.5 and hspeed < 0.6:
		_stuck_t += delta
	else:
		_stuck_t = 0.0
	if _stuck_t > STUCK_JUMP_TIME and is_on_floor():
		velocity.y = JUMP_VELOCITY
	if _stuck_t > STUCK_TELEPORT_TIME:
		_teleport_near_target()
		return

	if face_dir.length() > 0.01:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(face_dir.x, face_dir.z), 1.0 - exp(-12.0 * delta))
	elif hspeed > 0.3:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-12.0 * delta))
	elif dist > 0.01:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(to.x, to.z), 1.0 - exp(-6.0 * delta))

	move_and_slide()
	_model.animate(delta, hspeed / 5.0, not is_on_floor())


func _cast_at(en: Enemy) -> void:
	_cast_cd = CAST_COOLDOWN
	var proj := Projectile.new()
	proj.damage = GameState.companion_damage()
	proj.target = en
	get_parent().add_child(proj)
	var fwd := Vector3(sin(_model.rotation.y), 0.0, cos(_model.rotation.y))
	var origin := global_position + Vector3(0.0, 1.5, 0.0) + fwd * 0.6
	proj.global_position = origin
	var aim := en.global_position + Vector3(0.0, en.center_height, 0.0) - origin
	proj.velocity = aim.normalized() * proj.speed
	_model.play_attack(2)
	Audio.sfx("bolt", -6.0, randf_range(0.95, 1.1))


func _check_heal() -> void:
	var p := target as Player
	if p == null or p.is_dead() or _heal_cd > 0.0:
		return
	if p.health.ratio() < 0.4:
		_heal_cd = HEAL_COOLDOWN
		p.heal(HEAL_AMOUNT)
		_say("Aguenta aí! Toma isso!", true)


func _teleport_near_target() -> void:
	global_position = target.global_position + Vector3(1.8, 1.0, 1.8)
	velocity = Vector3.ZERO
	_stuck_t = 0.0
	_moving = false


func _on_enemy_killed(enemy_id: String) -> void:
	if enemy_id == Quests.GUARDIAN_ID:
		_say("Conseguimos! O Guardião da Geada caiu!", true)
	elif randf() < 0.4:
		_say(_pick_line(KILL_LINES))


func _on_level_up(level: int) -> void:
	_say("Nível %d! Vai ficando perigosa, hein." % level, true)


func _on_boss_bar(visible_flag: bool, _boss_name: String, _hp: float, _max_hp: float) -> void:
	if visible_flag and not _seen_boss:
		_seen_boss = true
		_say("Aquilo não é um gelinho comum... Fica atenta ao chão!", true)


func _on_gift(count: int, total: int) -> void:
	if count == total:
		_say("Todos os presentes! Você é boa nisso.", true)
	elif randf() < 0.5:
		_say("Mais um! Quantos será que tem?")
