extends Node
## Leitura e escrita do save em user:// (no navegador, vira IndexedDB).

const SAVE_PATH := "user://love_quest_save.json"


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Não foi possível salvar (erro %d)." % FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(GameState.data, "\t"))
	f.close()
	return true


## Lê o save para dentro do GameState. Retorna false se não existir ou estiver ilegível.
func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("Save ilegível; ignorando.")
		return false
	GameState.apply_loaded(json.data)
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)
