class_name InteractionManager
extends Node
## Escolhe o interagível mais próximo da Vanessa, mostra o aviso "E ..." e
## dispara a interação quando a tecla E é apertada.

var player: Player
var hud: Hud
var dialogue: DialogueBox

var _current: Interactable
var _acc := 0.0


func _process(delta: float) -> void:
	if player == null or hud == null or dialogue == null:
		return
	_acc += delta
	if _acc < 0.1:
		return
	_acc = 0.0

	var best: Interactable = null
	if not dialogue.is_active() and not player.is_dead():
		var p := player.global_position
		var best_d := INF
		for n in get_tree().get_nodes_in_group("interactable"):
			var it := n as Interactable
			if it == null or not it.can_interact():
				continue
			var d := Vector2(it.global_position.x - p.x, it.global_position.z - p.z).length()
			if d <= it.radius and d < best_d:
				best_d = d
				best = it
	_current = best
	hud.set_prompt("" if best == null else "E  " + best.get_prompt())


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if _current == null or dialogue.is_active() or player.is_dead():
		return
	# Evita reabrir a conversa no mesmo toque que acabou de fechá-la.
	if Time.get_ticks_msec() - dialogue.last_closed_ms < 250:
		return
	var target := _current
	hud.set_prompt("")
	target.interact(player)
	get_viewport().set_input_as_handled()
