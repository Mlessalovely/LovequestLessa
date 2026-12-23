extends Node
## Canal de sinais globais. Sistemas se avisam por aqui, sem depender uns dos outros.

signal toast(text: String)
signal bark(speaker: String, text: String)
signal hp_changed(hp: float, max_hp: float)
signal xp_changed(level: int, xp: int, xp_needed: int)
signal level_up(level: int)
signal inventory_changed
signal quest_changed(id: String)
signal enemy_killed(enemy_id: String)
signal boss_bar(visible_flag: bool, boss_name: String, hp: float, max_hp: float)
signal player_died
signal player_respawned
signal egg_found(id: String)
signal gift_collected(count: int, total: int)
signal save_requested
signal ending_requested
signal tree_restored
