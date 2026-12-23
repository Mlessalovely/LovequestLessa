class_name IceShard
extends Node3D
## Estilhaço de gelo lançado pelo Guardião da Geada. Voa reto e machuca a Vanessa ao encostar.

var velocity := Vector3.ZERO
var damage := 14.0
var life := 2.6
var origin := Vector3.ZERO


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.26, 0.9, 0.26)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 0.9, 1.0)
	pm.material = m
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a ponta do prisma aponta para a frente (-Z do nó) depois de deitar o prisma
	mi.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	add_child(mi)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	global_position += velocity * delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.is_dead():
		return
	var c := p.global_position + Vector3(0.0, 1.0, 0.0)
	if c.distance_to(global_position) < 0.9:
		p.receive_hit(damage, origin)
		Vfx.burst(get_parent(), global_position, Color(0.75, 0.92, 1.0), 10, 4.0)
		queue_free()
