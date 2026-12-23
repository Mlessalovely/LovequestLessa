class_name StageRig
extends Node3D
## Câmera de cena: move posição e ponto de mira juntas, com suavidade.

var cam: Camera3D
var _a_pos := Vector3.ZERO
var _b_pos := Vector3.ZERO
var _a_look := Vector3.ZERO
var _b_look := Vector3.ZERO
var _look := Vector3.ZERO

func setup(pos: Vector3, look: Vector3, fov: float = 55.0) -> void:
	cam = Camera3D.new()
	cam.fov = fov
	add_child(cam)
	cam.global_position = pos
	_look = look
	_b_pos = pos
	_b_look = look
	cam.look_at(look, Vector3.UP)

func activate() -> void:
	cam.current = true

## Vai até (pos, look) em `seconds`. Retorna o Tween para quem quiser esperar.
func move(pos: Vector3, look: Vector3, seconds: float) -> Tween:
	_a_pos = cam.global_position
	_a_look = _look
	_b_pos = pos
	_b_look = look
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(_step, 0.0, 1.0, seconds)
	return tw

func _step(t: float) -> void:
	cam.global_position = _a_pos.lerp(_b_pos, t)
	_look = _a_look.lerp(_b_look, t)
	cam.look_at(_look, Vector3.UP)
