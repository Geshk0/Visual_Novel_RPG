class_name BattleState
extends RefCounted
## Логика пошагового боя, не зависящая от интерфейса.
## Динамическая очередь ходов (CTB): после хода боец возвращается в очередь
## на позицию по своей инициативе. Способности, откаты, статусы, ИИ врагов.

signal turn_started(unit: BattleUnit)
signal unit_updated(unit: BattleUnit)
signal action_resolved(info: Dictionary)
signal battle_finished(result: String)

const NEGATIVE_STATUSES := ["bleed"]
const SIDE_ALLY := "ally"
const SIDE_ENEMY := "enemy"
const ACTION_BASE := 100.0
const SPEED_BASE := 20.0
const QUEUE_PREVIEW_SLOTS := 10

var abilities: Dictionary = {}
var battle_cfg: Dictionary = {}
var units: Array[BattleUnit] = []
var allies: Array[BattleUnit] = []
var enemies: Array[BattleUnit] = []
var round_number: int = 0
var current_time: float = 0.0
var current: BattleUnit = null
var finished: bool = false
var result: String = ""
var log_entries: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var _next_uid: int = 1


func _init(units_db: Dictionary = {}, abilities_db: Dictionary = {}, cfg: Dictionary = {}, seed_value: int = -1) -> void:
	abilities = abilities_db
	battle_cfg = cfg
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	_create_units(units_db, cfg)


func _create_units(units_db: Dictionary, cfg: Dictionary) -> void:
	units.clear()
	allies.clear()
	enemies.clear()
	_next_uid = 1
	var ally_slot := 0
	for unit_id in cfg.get("allies", []):
		var ally := _spawn_unit(units_db, str(unit_id), SIDE_ALLY, ally_slot)
		ally_slot += 1
		if ally != null:
			allies.append(ally)
			units.append(ally)
	var enemy_slot := 0
	for unit_id in cfg.get("enemies", []):
		var enemy := _spawn_unit(units_db, str(unit_id), SIDE_ENEMY, enemy_slot)
		enemy_slot += 1
		if enemy != null:
			enemies.append(enemy)
			units.append(enemy)


func _spawn_unit(units_db: Dictionary, unit_id: String, side: String, slot: int) -> BattleUnit:
	if not units_db.has(unit_id):
		push_error("BattleState: юнит «%s» не найден в units.json" % unit_id)
		return null
	var data: Dictionary = units_db[unit_id].duplicate(true)
	data["id"] = unit_id
	var unit := BattleUnit.new()
	unit.setup(data, _next_uid, side, slot)
	_next_uid += 1
	return unit


func start() -> void:
	if finished:
		return
	current = null
	current_time = 0.0
	round_number = 1
	for unit in units:
		unit.turns_taken = 0
		unit.next_time = _action_delay(unit) if unit.is_alive() else INF
	_add_log("Засада! Бой начинается.", "system")
	_add_log("— Раунд 1 —", "round")
	_next_turn()


func _action_delay(unit: BattleUnit) -> float:
	return ACTION_BASE / (float(unit.effective_initiative()) + SPEED_BASE)


func _pick_next_unit() -> BattleUnit:
	var best: BattleUnit = null
	for unit in units:
		if not unit.is_alive():
			continue
		if best == null:
			best = unit
			continue
		if unit.next_time < best.next_time - 0.0001:
			best = unit
		elif absf(unit.next_time - best.next_time) <= 0.0001 and unit.uid < best.uid:
			best = unit
	return best


func _update_round() -> void:
	var min_turns := -1
	for unit in units:
		if not unit.is_alive():
			continue
		if min_turns < 0 or unit.turns_taken < min_turns:
			min_turns = unit.turns_taken
	if min_turns < 0:
		return
	var new_round: int = min_turns + 1
	if new_round > round_number:
		round_number = new_round
		_add_log("— Раунд %d —" % round_number, "round")


func _next_turn() -> void:
	if finished:
		return
	if current != null:
		if current.is_alive():
			_tick_end_of_turn(current)
			current.next_time += _action_delay(current)
		current = null
	while true:
		if _check_end():
			return
		var next_unit := _pick_next_unit()
		if next_unit == null:
			_check_end()
			return
		current = next_unit
		current_time = current.next_time
		current.turns_taken += 1
		_update_round()
		_begin_turn(current)
		if _check_end():
			return
		if not current.is_alive():
			current = null
			continue
		turn_started.emit(current)
		return


func _begin_turn(unit: BattleUnit) -> void:
	for ability_id in unit.cooldowns.keys():
		unit.cooldowns[ability_id] = max(0, int(unit.cooldowns[ability_id]) - 1)
	unit_updated.emit(unit)
	var bleeding := unit.statuses.duplicate()
	for status in bleeding:
		if str(status.get("type", "")) != "bleed":
			continue
		var dmg := int(status.get("value", 0))
		if dmg > 0:
			unit.hp = max(0, unit.hp - dmg)
			_add_log("%s теряет %d ОЗ от кровотечения." % [unit.name, dmg], "damage")
		status["turns"] = int(status.get("turns", 0)) - 1
		if int(status["turns"]) <= 0:
			unit.statuses.erase(status)
		unit_updated.emit(unit)
		if unit.hp <= 0:
			_kill(unit)
			break


func _tick_end_of_turn(unit: BattleUnit) -> void:
	var expired: Array[Dictionary] = []
	for status in unit.statuses:
		var status_type := str(status.get("type", ""))
		if status_type == "bleed":
			continue
		if bool(status.get("fresh", false)):
			status["fresh"] = false
			continue
		status["turns"] = int(status.get("turns", 0)) - 1
		if int(status["turns"]) <= 0:
			expired.append(status)
	for status in expired:
		unit.statuses.erase(status)
		var expired_type := str(status.get("type", ""))
		if expired_type == "shield":
			_add_log("Щит %s рассеивается." % unit.name, "status")
		elif expired_type == "initiative_buff":
			_add_log("Воодушевление %s сходит на нет." % unit.name, "status")
	if not expired.is_empty():
		unit_updated.emit(unit)


func _check_end() -> bool:
	if finished:
		return true
	var allies_alive := false
	for unit in allies:
		if unit.is_alive():
			allies_alive = true
			break
	var enemies_alive := false
	for unit in enemies:
		if unit.is_alive():
			enemies_alive = true
			break
	if not enemies_alive:
		_finish("victory")
		return true
	if not allies_alive:
		_finish("defeat")
		return true
	return false


func _finish(res: String) -> void:
	if finished:
		return
	finished = true
	result = res
	current = null
	if res == "victory":
		_add_log("Победа! Разбойники повержены.", "system")
	else:
		_add_log("Отряд разбит. Поражение…", "system")
	battle_finished.emit(res)


func ability_data(ability_id: String) -> Dictionary:
	return abilities.get(ability_id, {})


func ability_is_ready(unit: BattleUnit, ability_id: String) -> bool:
	return int(unit.cooldowns.get(ability_id, 0)) <= 0


func cooldown_left(unit: BattleUnit, ability_id: String) -> int:
	return int(unit.cooldowns.get(ability_id, 0))


func use_ability(actor: BattleUnit, ability_id: String, target: BattleUnit = null) -> bool:
	if finished or actor == null or actor != current or not actor.is_alive():
		return false
	if not actor.abilities.has(ability_id):
		return false
	if int(actor.cooldowns.get(ability_id, 0)) > 0:
		return false
	if not abilities.has(ability_id):
		return false
	var ability: Dictionary = abilities[ability_id]
	var target_type := str(ability.get("target", "single_enemy"))
	var targets: Array[BattleUnit] = []
	match target_type:
		"single_enemy":
			if target == null or target.side == actor.side or not target.is_alive():
				return false
			targets.append(target)
		"multi_enemy":
			if target == null or target.side == actor.side or not target.is_alive():
				return false
			targets = _collect_multi_targets(target, int(ability.get("max_targets", 3)))
		"self":
			targets.append(actor)
		"all_allies_except_self":
			for unit in _side_units(actor.side):
				if unit != actor and unit.is_alive():
					targets.append(unit)
		_:
			return false
	if targets.is_empty():
		return false

	var cooldown := int(ability.get("cooldown", 0))
	if cooldown > 0:
		actor.cooldowns[ability_id] = cooldown

	var info := {
		"actor": actor,
		"ability_id": ability_id,
		"ability_name": str(ability.get("name", "Приём")),
		"targets": targets,
		"hits": [],
		"notes": [],
		"support_targets": [],
		"extra_turn": false,
	}
	_add_log("%s использует «%s»." % [actor.name, info["ability_name"]], "action")

	var on_hit: Array = ability.get("on_hit", [])
	var support_effects: Array = ability.get("support_effects", [])

	for target_unit in targets:
		if target_unit.side == actor.side:
			continue
		var mult := _multiplier_for(actor, ability, target_unit)
		if mult <= 0.0:
			continue
		var hit := _deal_damage(actor, target_unit, mult, info)
		if target_unit.is_alive():
			_apply_on_hit(target_unit, on_hit, info)
		info["hits"].append(hit)

	for target_unit in targets:
		if target_unit.side != actor.side:
			continue
		for effect in support_effects:
			_apply_support_effect(target_unit, effect, info)
		if not info["support_targets"].has(target_unit):
			info["support_targets"].append(target_unit)

	for effect in ability.get("self_effects", []):
		var effect_type := str(effect.get("type", ""))
		if effect_type == "extra_turn":
			info["extra_turn"] = true
		elif effect_type == "initiative_buff":
			_add_status(actor, {
				"type": "initiative_buff",
				"value": int(effect.get("value", 0)),
				"turns": int(effect.get("turns", 1)),
				"fresh": true,
			})
			_add_log("%s воодушевлён: +%d к очкам инициативы." % [actor.name, int(effect.get("value", 0))], "status")
			if not info["support_targets"].has(actor):
				info["support_targets"].append(actor)

	unit_updated.emit(actor)
	for target_unit in targets:
		unit_updated.emit(target_unit)
	action_resolved.emit(info)

	if _check_end():
		return true

	if bool(info["extra_turn"]) and actor.is_alive():
		_begin_turn(actor)
		if _check_end():
			return true
		if not actor.is_alive():
			_next_turn()
			return true
		turn_started.emit(actor)
	else:
		_next_turn()
	return true


func enemy_take_turn() -> bool:
	if finished or current == null or current.side != SIDE_ENEMY:
		return false
	var alive_targets: Array[BattleUnit] = []
	for unit in allies:
		if unit.is_alive():
			alive_targets.append(unit)
	if alive_targets.is_empty():
		_check_end()
		return false
	var target: BattleUnit = alive_targets[0]
	if rng.randf() < 0.6:
		for unit in alive_targets:
			if unit.hp < target.hp:
				target = unit
	else:
		target = alive_targets[rng.randi_range(0, alive_targets.size() - 1)]
	var ability_id := "basic_attack"
	var usable: Array[String] = []
	for candidate in current.abilities:
		if candidate != "basic_attack" and int(current.cooldowns.get(candidate, 0)) == 0:
			usable.append(candidate)
	if not usable.is_empty() and rng.randf() < 0.35:
		ability_id = usable[rng.randi_range(0, usable.size() - 1)]
	return use_ability(current, ability_id, target)


func _multiplier_for(actor: BattleUnit, ability: Dictionary, target: BattleUnit) -> float:
	var mult := float(ability.get("multiplier", 0.0))
	if ability.has("far_multiplier"):
		var front: BattleUnit = null
		for unit in _side_units(target.side):
			if unit.is_alive():
				front = unit
				break
		if front != null and target != front:
			mult = float(ability.get("far_multiplier", mult))
	return mult


func _collect_multi_targets(primary: BattleUnit, max_targets: int) -> Array[BattleUnit]:
	var alive_pool: Array[BattleUnit] = []
	for unit in _side_units(primary.side):
		if unit.is_alive():
			alive_pool.append(unit)
	var selected: Array[BattleUnit] = [primary]
	var idx := alive_pool.find(primary)
	if idx < 0:
		return selected
	var step := 1
	while selected.size() < max_targets:
		var added := false
		if idx - step >= 0:
			selected.append(alive_pool[idx - step])
			added = true
		if selected.size() < max_targets and idx + step < alive_pool.size():
			selected.append(alive_pool[idx + step])
			added = true
		if not added:
			break
		step += 1
	return selected


func _deal_damage(actor: BattleUnit, target: BattleUnit, mult: float, info: Dictionary) -> Dictionary:
	var raw := float(actor.attack) * mult * 100.0 / (100.0 + float(target.physical_defense))
	var damage: int = max(1, int(round(raw)))
	var absorbed := 0
	var hp_damage := damage
	var shield_total := target.shield_value()
	if shield_total > 0:
		absorbed = min(shield_total, hp_damage)
		_consume_shield(target, absorbed)
		hp_damage -= absorbed
	target.hp = max(0, target.hp - hp_damage)
	var hit := {
		"target": target,
		"raw": damage,
		"absorbed": absorbed,
		"damage": hp_damage,
		"killed": false,
	}
	var text := "%s получает %d урона" % [target.name, hp_damage]
	if absorbed > 0:
		text += " (щит поглотил %d)" % absorbed
	text += "."
	_add_log(text, "damage")
	info["notes"].append(text)
	unit_updated.emit(target)
	if target.hp <= 0:
		hit["killed"] = true
		_kill(target)
	return hit


func _apply_on_hit(target: BattleUnit, effects: Array, info: Dictionary) -> void:
	for effect in effects:
		var effect_type := str(effect.get("type", ""))
		if effect_type == "bleed":
			var turns := int(effect.get("turns", 2))
			var dmg: int = max(1, int(round(float(target.max_hp) * float(effect.get("fraction", 0.05)))))
			_add_status(target, {"type": "bleed", "value": dmg, "turns": turns})
			var text := "%s получает кровотечение (%d ОЗ в начале хода, %d хода)." % [target.name, dmg, turns]
			_add_log(text, "status")
			info["notes"].append(text)


func _apply_support_effect(target: BattleUnit, effect: Dictionary, info: Dictionary) -> void:
	var effect_type := str(effect.get("type", ""))
	match effect_type:
		"cleanse":
			var removed := 0
			for status in target.statuses.duplicate():
				if NEGATIVE_STATUSES.has(str(status.get("type", ""))):
					target.statuses.erase(status)
					removed += 1
			if removed > 0:
				var text := "%s: отрицательные эффекты сняты." % target.name
				_add_log(text, "status")
				info["notes"].append(text)
		"shield":
			var shield_value: int = max(1, int(round(float(target.max_hp) * float(effect.get("fraction", 0.2)))))
			var turns := int(effect.get("turns", 3))
			var updated := false
			for status in target.statuses:
				if str(status.get("type", "")) == "shield":
					status["value"] = max(int(status.get("value", 0)), shield_value)
					status["turns"] = max(int(status.get("turns", 0)), turns)
					status["fresh"] = true
					updated = true
					break
			if not updated:
				_add_status(target, {"type": "shield", "value": shield_value, "turns": turns, "fresh": true})
			var text := "%s получает щит на %d ОЗ." % [target.name, shield_value]
			_add_log(text, "status")
			info["notes"].append(text)
		"initiative_buff":
			var value := int(effect.get("value", 0))
			var turns := int(effect.get("turns", 1))
			var old_effective := target.effective_initiative()
			var updated := false
			for status in target.statuses:
				if str(status.get("type", "")) == "initiative_buff":
					status["value"] = max(int(status.get("value", 0)), value)
					status["turns"] = max(int(status.get("turns", 0)), turns)
					updated = true
					break
			if not updated:
				_add_status(target, {"type": "initiative_buff", "value": value, "turns": turns})
			var new_effective := target.effective_initiative()
			if target != current and target.is_alive() and new_effective > old_effective:
				var remaining: float = max(0.0, target.next_time - current_time)
				var factor: float = pow((float(old_effective) + SPEED_BASE) / (float(new_effective) + SPEED_BASE), 2.0)
				target.next_time = current_time + remaining * factor
			var text := "%s воодушевлён: +%d к очкам инициативы на %d хода." % [target.name, value, turns]
			_add_log(text, "status")
			info["notes"].append(text)


func _add_status(target: BattleUnit, status: Dictionary) -> void:
	target.statuses.append(status)


func _consume_shield(target: BattleUnit, amount: int) -> void:
	var remaining := amount
	for status in target.statuses.duplicate():
		if remaining <= 0:
			break
		if str(status.get("type", "")) != "shield":
			continue
		var value := int(status.get("value", 0))
		var used: int = min(value, remaining)
		value -= used
		remaining -= used
		if value <= 0:
			target.statuses.erase(status)
		else:
			status["value"] = value


func _kill(unit: BattleUnit) -> void:
	if not unit.alive:
		return
	unit.hp = 0
	unit.alive = false
	unit.statuses.clear()
	_add_log("%s выбывает из боя." % unit.name, "death")
	unit_updated.emit(unit)


func _side_units(side: String) -> Array[BattleUnit]:
	return allies if side == SIDE_ALLY else enemies


func get_upcoming_order() -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	if finished or units.is_empty():
		return result
	var alive_units: Array[BattleUnit] = []
	var times: Dictionary = {}
	for unit in units:
		if unit.is_alive():
			alive_units.append(unit)
			times[unit.uid] = unit.next_time
	if alive_units.is_empty():
		return result
	if current != null and current.is_alive():
		result.append(current)
		times[current.uid] = float(times.get(current.uid, current.next_time)) + _action_delay(current)
	var safety := 0
	while result.size() < QUEUE_PREVIEW_SLOTS and safety < QUEUE_PREVIEW_SLOTS * 4:
		safety += 1
		var best: BattleUnit = null
		for unit in alive_units:
			if best == null:
				best = unit
				continue
			var unit_time: float = float(times[unit.uid])
			var best_time: float = float(times[best.uid])
			if unit_time < best_time - 0.0001:
				best = unit
			elif absf(unit_time - best_time) <= 0.0001 and unit.uid < best.uid:
				best = unit
		if best == null:
			break
		result.append(best)
		times[best.uid] = float(times[best.uid]) + _action_delay(best)
	return result


func _add_log(text: String, kind: String = "info") -> void:
	log_entries.append({"text": text, "kind": kind, "round": round_number})
