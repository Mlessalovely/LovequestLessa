class_name Spot
extends Interactable
## Ponto de interação genérico: ao apertar E, chama a função `handler`.
## Usado nos segredos, no portão do castelo e em qualquer objeto avulso.

var handler := Callable()


func interact(who: Node3D) -> void:
	if handler.is_valid():
		handler.call(who)
	super(who)


## Registra um segredo e avisa a jogadora (só na primeira vez).
static func found(egg_id: String) -> void:
	if GameState.discover_egg(egg_id):
		Audio.sfx("secret")
		EventBus.toast.emit("Segredo encontrado (%d/%d)" % [GameState.egg_count(), GameState.TOTAL_EGGS])


## Abre uma conversa pelo id. Retorna false se já há uma conversa aberta.
static func say(tree: SceneTree, dialogue_id: String, on_done: Callable = Callable()) -> bool:
	var box := tree.get_first_node_in_group("dialogue_box") as DialogueBox
	if box == null or box.is_active():
		return false
	box.start(Dialogues.get_lines(dialogue_id), on_done)
	return true
