extends Node
## Estado global do jogo: tudo o que está em `data` é gravado no save.
## (Sem class_name: o nome GameState vem do autoload.)

const SAVE_VERSION := 2
const MAX_LEVEL := 8
const TOTAL_GIFTS := 12
const TOTAL_EGGS := 5

var data: Dictionary = {}
## Marcado pelo menu quando a jogadora escolhe "Continuar".
var continue_requested := false
## Telas que precisam do mouse livre sem disparar a pausa (ex.: tela final).
var ui_block := false


func _ready() -> void:
	reset()


func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"player": {},     # x, y, z, yaw
		"flags": {},      # marcadores livres
		"quests": {},     # id -> {state, progress{objetivo: n}}
		"inventory": {},  # id -> quantidade
		"eggs": [],       # ids de segredos encontrados
		"stats": {"hp": 100.0, "level": 1, "xp": 0},
		"gifts": [],      # ids de presentes coletados
		"collected": [],  # ids de coletáveis únicos (flores, caixas)
	}


func reset() -> void:
	data = default_data()
	continue_requested = false


## Aplica um save lido do disco, tolerando campos ausentes ou de tipo errado.
func apply_loaded(loaded: Dictionary) -> void:
	var base := default_data()
	for key in base:
		if key == "version" or not loaded.has(key):
			continue
		if typeof(loaded[key]) != typeof(base[key]):
			continue
		if key == "stats":
			var merged: Dictionary = base["stats"]
			for k in loaded["stats"]:
				merged[k] = loaded["stats"][k]
			base["stats"] = merged
		else:
			base[key] = loaded[key]
	data = base


# ------------------------------------------------------------------ flags

func set_flag(id: String, value: Variant = true) -> void:
	data["flags"][id] = value


func get_flag(id: String, default_value: Variant = false) -> Variant:
	return data["flags"].get(id, default_value)


# ------------------------------------------------------------ vida e nível

func level() -> int:
	return int(data["stats"]["level"])


func xp() -> int:
	return int(data["stats"]["xp"])


func max_hp_for(lv: int) -> float:
	var bonus := 30.0 if bool(get_flag("bonus_vida")) else 0.0
	return 100.0 + 20.0 * float(lv - 1) + bonus


func max_hp() -> float:
	return max_hp_for(level())


func xp_needed(lv: int) -> int:
	return 60 + 40 * (lv - 1)


func hp() -> float:
	return float(data["stats"]["hp"])


func set_hp(value: float) -> void:
	data["stats"]["hp"] = clampf(value, 0.0, max_hp())


func player_damage() -> float:
	var bonus := 10.0 if item_count("espada_azevinho") > 0 else 0.0
	if bool(get_flag("bonus_dano")):
		bonus += 6.0
	return 18.0 + 4.0 * float(level() - 1) + bonus


func companion_damage() -> float:
	return 8.0 + 2.0 * float(level() - 1)


func add_xp(amount: int) -> void:
	var st: Dictionary = data["stats"]
	st["xp"] = int(st["xp"]) + amount
	var leveled := false
	while int(st["level"]) < MAX_LEVEL and int(st["xp"]) >= xp_needed(int(st["level"])):
		st["xp"] = int(st["xp"]) - xp_needed(int(st["level"]))
		st["level"] = int(st["level"]) + 1
		leveled = true
	if int(st["level"]) >= MAX_LEVEL:
		st["xp"] = 0
	EventBus.xp_changed.emit(level(), xp(), xp_needed(level()))
	if leveled:
		st["hp"] = max_hp()
		EventBus.level_up.emit(level())


# ------------------------------------------------------------- inventário

func item_count(id: String) -> int:
	return int(data["inventory"].get(id, 0))


func add_item(id: String, amount: int = 1) -> void:
	data["inventory"][id] = item_count(id) + amount
	EventBus.inventory_changed.emit()


func remove_item(id: String, amount: int = 1) -> bool:
	if item_count(id) < amount:
		return false
	var left := item_count(id) - amount
	if left <= 0:
		data["inventory"].erase(id)
	else:
		data["inventory"][id] = left
	EventBus.inventory_changed.emit()
	return true


# ----------------------------------------------- segredos, presentes, coletáveis

func has_egg(id: String) -> bool:
	return data["eggs"].has(id)


## Registra um segredo. Retorna true só na primeira descoberta.
func discover_egg(id: String) -> bool:
	if has_egg(id):
		return false
	data["eggs"].append(id)
	EventBus.egg_found.emit(id)
	EventBus.save_requested.emit()
	return true


func egg_count() -> int:
	return data["eggs"].size()


func gift_count() -> int:
	return data["gifts"].size()


func is_gift_collected(id: String) -> bool:
	return data["gifts"].has(id)


func collect_gift(id: String) -> bool:
	if is_gift_collected(id):
		return false
	data["gifts"].append(id)
	EventBus.gift_collected.emit(gift_count(), TOTAL_GIFTS)
	EventBus.save_requested.emit()
	return true


func is_collected(id: String) -> bool:
	return data["collected"].has(id)


func mark_collected(id: String) -> void:
	if not is_collected(id):
		data["collected"].append(id)
