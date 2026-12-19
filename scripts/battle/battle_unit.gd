class_name BattleUnit
extends RefCounted
## Боевая единица (союзник или враг): характеристики, способности, статусы.

var uid: int = 0
var data_id: String = ""
var name: String = ""
var short_name: String = ""
var role: String = ""
var side: String = "ally"
var max_hp: int = 100
var hp: int = 100
var attack: int = 10
var physical_defense: int = 0
var magic_defense: int = 0
var initiative: int = 10
var abilities: Array[String] = []
var cooldowns: Dictionary = {}
var statuses: Array[Dictionary] = []
var alive: bool = true
var slot: int = 0
var next_time: float = 0.0
var turns_taken: int = 0


func setup(data: Dictionary, p_uid: int, p_side: String, p_slot: int) -> void:
	uid = p_uid
	data_id = str(data.get("id", ""))
	name = str(data.get("name", "Без имени"))
	short_name = str(data.get("short", name))
	role = str(data.get("role", ""))
	side = p_side
	max_hp = int(data.get("max_hp", 100))
	hp = max_hp
	attack = int(data.get("attack", 10))
	physical_defense = int(data.get("physical_defense", 0))
	magic_defense = int(data.get("magic_defense", 0))
	initiative = int(data.get("initiative", 10))
	abilities.clear()
	for ability_id in data.get("abilities", []):
		abilities.append(str(ability_id))
	cooldowns.clear()
	for ability_id in abilities:
		cooldowns[ability_id] = 0
	statuses.clear()
	alive = true
	slot = p_slot
	next_time = 0.0
	turns_taken = 0


func is_alive() -> bool:
	return alive and hp > 0


func effective_initiative() -> int:
	var total := initiative
	for status in statuses:
		if str(status.get("type", "")) == "initiative_buff":
			total += int(status.get("value", 0))
	return total


func initiative_bonus() -> int:
	var total := 0
	for status in statuses:
		if str(status.get("type", "")) == "initiative_buff":
			total += int(status.get("value", 0))
	return total


func shield_value() -> int:
	var total := 0
	for status in statuses:
		if str(status.get("type", "")) == "shield":
			total += int(status.get("value", 0))
	return total


func has_status(status_type: String) -> bool:
	for status in statuses:
		if str(status.get("type", "")) == status_type:
			return true
	return false


func hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return clampf(float(hp) / float(max_hp), 0.0, 1.0)
