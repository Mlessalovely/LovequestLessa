class_name Interactable
extends Node3D
## Base de tudo que a jogadora pode usar com a tecla E (NPCs, baús, objetos).
## Basta herdar, definir `prompt` e `radius` e sobrescrever `interact()`.

signal interacted(who: Node3D)

var prompt := "Interagir"
var radius := 3.0
var enabled := true


func _ready() -> void:
	add_to_group("interactable")


func can_interact() -> bool:
	return enabled


func get_prompt() -> String:
	return prompt


func interact(who: Node3D) -> void:
	interacted.emit(who)
