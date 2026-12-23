class_name HealthComponent
extends Node
## Vida reutilizável (Vanessa, inimigos, chefe).

signal changed(hp: float, max_hp: float)
signal damaged(amount: float, from_pos: Vector3)
signal died

var max_hp := 100.0
var hp := 100.0


func setup(new_max: float) -> void:
	max_hp = new_max
	hp = new_max


func is_dead() -> bool:
	return hp <= 0.0


func ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)


## Retorna o dano realmente aplicado.
func take_damage(amount: float, from_pos: Vector3 = Vector3.ZERO) -> float:
	if hp <= 0.0 or amount <= 0.0:
		return 0.0
	hp = maxf(0.0, hp - amount)
	damaged.emit(amount, from_pos)
	changed.emit(hp, max_hp)
	if hp <= 0.0:
		died.emit()
	return amount


func heal(amount: float) -> void:
	if hp <= 0.0:
		return
	hp = minf(max_hp, hp + amount)
	changed.emit(hp, max_hp)


func refill() -> void:
	hp = max_hp
	changed.emit(hp, max_hp)
