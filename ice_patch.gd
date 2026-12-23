class_name IcePatch
extends Node3D
## Chuva de gelo do Guardião: um círculo de aviso no chão e, depois de um instante,
## uma explosão de gelo que machuca quem ainda estiver dentro dele.

var radius := 2.4
var delay := 1.3
var damage := 18.0

var _t := 0.0


func _ready() -> void:
	Vfx.telegraph(get_parent(), global_position, radius, delay, Color(0.55, 0.8, 1.0, 0.45))


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < delay:
		return
	Audio.sfx("slam", -8.0, 1.3)
	Vfx.ring(get_parent(), global_position, radius, Color(0.75, 0.92, 1.0, 0.9), 0.4)
	Vfx.burst(get_parent(), global_position + Vector3(0.0, 0.4, 0.0), Color(0.8, 0.95, 1.0), 20, 6.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and not p.is_dead():
		var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
		if d < radius:
			p.receive_hit(damage, global_position)
	queue_free()
