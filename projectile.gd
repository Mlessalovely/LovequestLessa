class_name Projectile
extends Node3D
## Orbe mágico da Days: persegue levemente o alvo e causa dano ao encostar.

var velocity := Vector3.ZERO
var damage := 10.0
var life := 2.2
var speed := 18.0
var target: Node3D


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 8
	sm.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.88, 0.45)
	sm.material = m
	mi.mesh = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if target != null and is_instance_valid(target):
		var aim := target.global_position + Vector3(0.0, 1.0, 0.0) - global_position
		velocity = velocity.lerp(aim.normalized() * speed, 1.0 - exp(-9.0 * delta))
	global_position += velocity * delta

	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Enemy
		if en == null or en.is_dead():
			continue
		var center := en.global_position + Vector3(0.0, en.center_height, 0.0)
		if center.distance_to(global_position) <= en.body_radius + 0.35:
			en.take_hit(damage, global_position - velocity.normalized() * 2.0, 3.0, true)
			Vfx.burst(get_parent(), global_position, Color(1.0, 0.9, 0.5), 10, 4.0)
			queue_free()
			return
