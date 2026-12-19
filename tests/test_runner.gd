extends Node
## Автотесты прототипа. Запуск:
##   godot --headless --path . res://tests/test_runner.tscn
## Проверяют целостность данных, ветвление сюжета и механику боя.

var passed: int = 0
var failed: int = 0
var story: Dictionary
var battles: Dictionary
var units: Dictionary
var abilities: Dictionary


func _ready() -> void:
	story = _load_json("res://data/story.json")
	battles = _load_json("res://data/battles.json")
	units = _load_json("res://data/units.json")
	abilities = _load_json("res://data/abilities.json")

	print("=== Данные и ссылки ===")
	_test_data()
	print("=== Сюжет и флаги ===")
	_test_story()
	print("=== Боевая система ===")
	_test_battle_basics()
	_test_battle_abilities()
	_test_battle_bleed()
	_test_battle_inspire()
	_test_battle_flows()
	_test_defeat_scenario()
	print("=== Сохранение ===")
	_test_save_load()

	print("")
	if failed == 0:
		print("ALL TESTS PASSED (%d checks)" % passed)
		get_tree().quit(0)
	else:
		print("TESTS FAILED: passed=%d failed=%d" % [passed, failed])
		get_tree().quit(1)


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("  FAIL: " + label)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		print("  FAIL: файл не найден " + path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		print("  FAIL: некорректный JSON " + path)
		return {}
	return parsed


func _test_data() -> void:
	check(not story.is_empty(), "story.json загружен")
	check(not battles.is_empty(), "battles.json загружен")
	check(not units.is_empty(), "units.json загружен")
	check(not abilities.is_empty(), "abilities.json загружен")

	var engine := StoryEngine.new(story, {})
	var issues := engine.validate(story, battles, units, abilities)
	for issue in issues:
		print("  ISSUE: " + str(issue))
	check(issues.is_empty(), "ссылки сюжета, боёв и юнитов согласованы")

	var nodes: Dictionary = story.get("nodes", {})
	for node_id in nodes.keys():
		var node: Dictionary = nodes[node_id]
		var bg := str(node.get("background", ""))
		if bg != "":
			check(ResourceLoader.exists("res://assets/images/%s.jpg" % bg), "фон существует: %s (узел %s)" % [bg, node_id])
	var speakers: Dictionary = story.get("speakers", {})
	for speaker_name in speakers.keys():
		var portrait := str(speakers[speaker_name].get("portrait", ""))
		if portrait != "":
			check(ResourceLoader.exists("res://assets/images/%s.jpg" % portrait), "портрет существует: %s" % portrait)
	for battle_id in battles.keys():
		var battle: Dictionary = battles[battle_id]
		var battle_bg := str(battle.get("background", ""))
		if battle_bg != "":
			check(ResourceLoader.exists("res://assets/images/%s.jpg" % battle_bg), "фон боя существует: %s" % battle_bg)
	for unit_id in units.keys():
		var unit: Dictionary = units[unit_id]
		check(int(unit.get("max_hp", 0)) > 0 and int(unit.get("attack", 0)) > 0, "у юнита %s положительные ОЗ и атака" % unit_id)
		check(unit.get("abilities", []).has("basic_attack"), "у юнита %s есть базовая атака" % unit_id)
	for node_id in nodes.keys():
		var node_music := str(nodes[node_id].get("music", ""))
		if node_music != "":
			check(ResourceLoader.exists("res://assets/audio/music/%s.wav" % node_music), "музыка узла %s существует: %s" % [node_id, node_music])
	for battle_id in battles.keys():
		var battle_music := str(battles[battle_id].get("music", ""))
		if battle_music != "":
			check(ResourceLoader.exists("res://assets/audio/music/%s.wav" % battle_music), "музыка боя %s существует: %s" % [battle_id, battle_music])
	for track_name in ["title", "manor", "road", "battle"]:
		var track_path := "res://assets/audio/music/%s.wav" % track_name
		check(ResourceLoader.exists(track_path), "трек существует: %s" % track_name)
		if ResourceLoader.exists(track_path):
			var stream := load(track_path) as AudioStream
			check(stream != null and stream.get_length() >= 150.0, "трек %s длиннее 2,5 минут (%.0f с)" % [track_name, stream.get_length() if stream != null else 0.0])
	for sfx_name in ["click", "hit", "chime"]:
		check(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % sfx_name), "звуковой эффект существует: %s" % sfx_name)


func _advance_to_end(engine: StoryEngine) -> void:
	for i in engine.line_count():
		engine.advance()


func _test_story() -> void:
	var flags := {}
	var engine := StoryEngine.new(story, flags)
	engine.start()
	check(engine.current_node_id == "world", "старт — узел world")
	check(str(engine.current_node().get("title", "")) == "Пролог · Равновесие", "заголовок стартового узла")
	_advance_to_end(engine)
	var outcome := engine.after_lines()
	check(outcome.get("type") == "node" and outcome.get("id") == "county", "world → county")

	flags = {}
	engine = StoryEngine.new(story, flags)
	engine.start("manor", 0)
	check(not engine.lines().is_empty(), "у узла manor есть реплики")
	_advance_to_end(engine)
	check(engine.at_choices(), "в manor доступен выбор")
	check(engine.choices().size() == 2, "в manor два варианта выбора")
	var next_id := engine.choose(0)
	check(next_id == "letter", "выбор 1 ведёт в letter")
	check(bool(flags.get("aurora_warm", false)) == true, "выбор 1 ставит флаг aurora_warm = true")
	engine.start(next_id, 0)
	var variant_line := engine.current_line()
	check(str(variant_line.get("speaker", "")) == "Аврора", "при aurora_warm=true показывается вариант со спикером Аврора")

	var flags_cold := {}
	var engine_cold := StoryEngine.new(story, flags_cold)
	engine_cold.start("manor", 0)
	_advance_to_end(engine_cold)
	engine_cold.choose(1)
	check(flags_cold.has("aurora_warm") and bool(flags_cold["aurora_warm"]) == false, "выбор 2 ставит флаг aurora_warm = false")
	engine_cold.start("letter", 0)
	var base_line := engine_cold.current_line()
	check(str(base_line.get("speaker", "")) == "", "при aurora_warm=false показывается базовая строка-рассказ")
	_advance_to_end(engine_cold)
	outcome = engine_cold.after_lines()
	check(outcome.get("type") == "node" and outcome.get("id") == "road", "letter → road")

	engine_cold.start("road", 0)
	_advance_to_end(engine_cold)
	outcome = engine_cold.after_lines()
	check(outcome.get("type") == "battle" and outcome.get("id") == "ambush", "road запускает бой ambush")

	var victory_flags := {"ambush_won": true}
	var engine_v := StoryEngine.new(story, victory_flags)
	engine_v.start("victory_road", 0)
	_advance_to_end(engine_v)
	outcome = engine_v.after_lines()
	check(outcome.get("type") == "node" and outcome.get("id") == "fortress_victory", "ветка победы: victory_road → fortress_victory")
	engine_v.start("fortress_victory", 0)
	_advance_to_end(engine_v)
	outcome = engine_v.after_lines()
	check(outcome.get("type") == "end" and str(outcome.get("info", {}).get("id", "")) == "victory", "ветка победы заканчивается концовкой victory")

	var defeat_flags := {"ambush_lost": true}
	var engine_d := StoryEngine.new(story, defeat_flags)
	engine_d.start("defeat_road", 0)
	_advance_to_end(engine_d)
	outcome = engine_d.after_lines()
	check(outcome.get("type") == "node" and outcome.get("id") == "fortress_defeat", "ветка поражения: defeat_road → fortress_defeat")
	engine_d.start("fortress_defeat", 0)
	_advance_to_end(engine_d)
	outcome = engine_d.after_lines()
	check(outcome.get("type") == "end" and str(outcome.get("info", {}).get("id", "")) == "defeat", "ветка поражения заканчивается концовкой defeat")


func _test_battle_basics() -> void:
	var state := BattleState.new(units, abilities, battles["ambush"], 12345)
	check(state.allies.size() == 5, "в засаде 5 союзников")
	check(state.enemies.size() == 3, "в засаде 3 врага")
	var turn_log: Array[String] = []
	state.turn_started.connect(func(u: BattleUnit): turn_log.append(u.data_id))
	state.start()
	check(state.round_number == 1, "бой начинается с 1 раунда")
	check(turn_log.size() == 1 and turn_log[0] == "count", "первым ходит Граф (инициатива 20)")
	var count: BattleUnit = state.allies[0]
	var axe: BattleUnit = state.enemies[0]
	check(state.current == count, "текущий участник — Граф")
	var hp_before := axe.hp
	var ok := state.use_ability(count, "count_thrust", axe)
	check(ok, "Выпад успешно применён")
	var expected: int = int(round(float(count.attack) * 1.4 * 100.0 / (100.0 + float(axe.physical_defense))))
	check(hp_before - axe.hp == expected, "урон Выпада по формуле (ожидалось %d, получено %d)" % [expected, hp_before - axe.hp])
	check(state.cooldown_left(count, "count_thrust") == 2, "откат Выпада равен 2")
	check(state.current != null and state.current.data_id == "bandit_bow", "после Графа ходит Бандит с луком (БИ 17)")
	check(not state.use_ability(count, "count_thrust", axe), "нельзя ходить вне очереди")

	# Проверка недоступности способности на откате и снижения отката в свой ход.
	var s2 := BattleState.new(units, abilities, {"allies": ["count"], "enemies": ["bandit_axe", "bandit_sword"]}, 5)
	s2.start()
	var c2: BattleUnit = s2.current
	check(c2.data_id == "count", "в тестовой сцене первым ходит Граф")
	check(s2.use_ability(c2, "count_thrust", s2.enemies[0]), "Выпад применён")
	check(not s2.ability_is_ready(c2, "count_thrust"), "после применения Выпад на откате")
	s2.enemy_take_turn()
	s2.enemy_take_turn()
	check(s2.current == c2, "Граф ходит снова в следующем раунде")
	check(s2.cooldown_left(c2, "count_thrust") == 1, "откат уменьшился до 1 на следующем ходу")
	check(s2.use_ability(c2, "count_thrust", s2.enemies[0]) == false, "Выпад ещё недоступен при откате 1 (нужен откат 2 хода)")


func _test_battle_abilities() -> void:
	# Взмах по трём целям
	var s := BattleState.new(units, abilities, battles["ambush"], 7)
	s.start()
	var count: BattleUnit = s.current
	check(count.data_id == "count", "Граф действует первым")
	var axe: BattleUnit = s.enemies[0]
	var sword: BattleUnit = s.enemies[1]
	var bow: BattleUnit = s.enemies[2]
	var hp_axe := axe.hp
	var hp_sword := sword.hp
	var hp_bow := bow.hp
	check(s.use_ability(count, "count_sweep", sword), "Взмах применён по средней цели")
	check(s.enemies[0].hp < hp_axe and s.enemies[1].hp < hp_sword and s.enemies[2].hp < hp_bow, "Взмах задевает основную цель и двух соседних")
	check(hp_axe - axe.hp == int(round(float(count.attack) * 0.6 * 100.0 / (100.0 + float(axe.physical_defense)))), "урон Взмаха по топорщику")
	check(hp_bow - bow.hp == int(round(float(count.attack) * 0.6 * 100.0 / (100.0 + float(bow.physical_defense)))), "урон Взмаха по лучнику")

	# Натиск: дальняя цель получает больше урона
	var s_charge := BattleState.new(units, abilities, {"allies": ["guardsman"], "enemies": ["bandit_bow"]}, 2)
	# у лучника инициатива выше — сначала враг, затем гвардеец
	s_charge.start()
	check(s_charge.current.side == "enemy", "бандит с луком ходит раньше гвардейца")
	s_charge.enemy_take_turn()
	var guardsman: BattleUnit = s_charge.allies[0]
	check(s_charge.current == guardsman, "ход перешёл к гвардейцу")
	var front_hp := s_charge.enemies[0].hp
	s_charge.use_ability(guardsman, "basic_attack", s_charge.enemies[0])
	check(front_hp - s_charge.enemies[0].hp == int(round(float(guardsman.attack) * 100.0 / (100.0 + float(s_charge.enemies[0].physical_defense)))), "обычная атака гвардейца")

	# Оборона + щит + доп. ход стражника + поглощение урона щитом
	var s2 := BattleState.new(units, abilities, {"allies": ["guard"], "enemies": ["bandit_bow"]}, 3)
	var seen: Array[String] = []
	s2.turn_started.connect(func(u: BattleUnit): seen.append(u.data_id))
	s2.start()
	check(seen == ["bandit_bow"], "иннициативный бандит с луком ходит раньше стражника")
	check(s2.enemy_take_turn(), "бандит атакует")
	check(seen.size() == 2 and seen[1] == "guard", "после врага ходит стражник")
	var guard: BattleUnit = s2.allies[0]
	check(s2.use_ability(guard, "guard_stab", s2.enemies[0]), "Укол применён")
	check(seen.size() == 3 and seen[2] == "guard" and s2.current == guard, "Укол даёт стражнику дополнительный ход")
	check(s2.use_ability(guard, "guard_defend", null), "Оборона применена")
	var expected_shield: int = int(round(float(guard.max_hp) * 0.2))
	check(guard.shield_value() == expected_shield, "щит равен 20%% максимальных ОЗ (%d)" % expected_shield)
	var hp_before := guard.hp
	var shield_before := guard.shield_value()
	var bow_attack: float = float(s2.enemies[0].attack)
	var expected_bow_damage: int = int(round(bow_attack * 100.0 / (100.0 + float(guard.physical_defense))))
	check(s2.enemy_take_turn(), "бандит атакует под щитом")
	var absorbed_by_shield: int = min(shield_before, expected_bow_damage)
	check(absorbed_by_shield > 0, "щит принял часть удара на себя")
	check(guard.hp == hp_before - (expected_bow_damage - absorbed_by_shield), "урон сверх щита прошёл по ОЗ")
	check(guard.shield_value() == shield_before - absorbed_by_shield, "щит уменьшился на поглощённый урон")
	check(not s2.ability_is_ready(guard, "guard_stab"), "Укол на откате")


func _test_battle_bleed() -> void:
	var s := BattleState.new(units, abilities, {"allies": ["captain"], "enemies": ["bandit_axe"]}, 4)
	s.start()
	var captain: BattleUnit = s.current
	check(captain.data_id == "captain", "капитан ходит первым")
	var axe: BattleUnit = s.enemies[0]
	var hp0 := axe.hp
	var resolved: Array = []
	s.action_resolved.connect(func(info: Dictionary): resolved.append(info))
	check(s.use_ability(captain, "captain_slash", axe), "Рассечение применено")
	check(axe.has_status("bleed"), "на цель наложено кровотечение")
	var expected_hit: int = int(round(float(captain.attack) * 1.3 * 100.0 / (100.0 + float(axe.physical_defense))))
	check(resolved.size() == 1 and int(resolved[0]["hits"][0]["damage"]) == expected_hit, "урон Рассечения по формуле")
	var bleed_tick: int = int(round(float(axe.max_hp) * 0.05))
	check(s.current == axe, "ход перешёл к топорщику")
	check(axe.hp == hp0 - expected_hit - bleed_tick, "кровотечение сработало в начале хода цели (5%% ОЗ)")
	check(s.enemy_take_turn(), "топорщик атакует капитана")


func _test_battle_inspire() -> void:
	var s := BattleState.new(units, abilities, {"allies": ["count", "guard", "guardsman"], "enemies": ["bandit_bow"]}, 6)
	var seen: Array[String] = []
	s.turn_started.connect(func(u: BattleUnit): seen.append(u.data_id))
	s.start()
	check(seen == ["count"], "первым ходит Граф")
	var count: BattleUnit = s.current
	var guard: BattleUnit = s.allies[1]
	var guardsman: BattleUnit = s.allies[2]
	check(s.use_ability(count, "count_inspire", null), "Воодушевление применено")
	check(guard.initiative_bonus() == 50 and guardsman.initiative_bonus() == 50, "союзники получили +50 к инициативе")
	check(count.initiative_bonus() == 0, "на самого графа эффект не действует")
	check(s.current == guard and seen.size() == 2, "после Воодушевления ход сразу переходит к стражнику (БИ 63)")
	var order := s.get_upcoming_order()
	check(order.size() >= 2 and order[0] == guard and order[1] == guardsman, "в очереди ходов союзники идут раньше врага")
	s.use_ability(guard, "basic_attack", s.enemies[0])
	check(s.current == guardsman, "затем ходит гвардеец (БИ 60)")
	s.use_ability(guardsman, "basic_attack", s.enemies[0])
	check(s.current != null and s.current.side == "enemy", "только после союзников ходит враг")


func _pick_target(state: BattleState, ability_id: String) -> BattleUnit:
	var alive: Array[BattleUnit] = []
	for enemy in state.enemies:
		if enemy.is_alive():
			alive.append(enemy)
	if alive.is_empty():
		return null
	var ability := state.ability_data(ability_id)
	if str(ability.get("target", "")) == "multi_enemy" or ability.has("far_multiplier"):
		# выбираем середину/дальний край, чтобы задеть больше целей
		if ability.has("far_multiplier"):
			return alive[alive.size() - 1]
		return alive[int(alive.size() / 2)]
	var best: BattleUnit = alive[0]
	for enemy in alive:
		if enemy.hp < best.hp:
			best = enemy
	return best


func _auto_battle(state: BattleState, smart: bool) -> String:
	var steps := 0
	while not state.finished and steps < 400:
		steps += 1
		var actor := state.current
		if actor == null:
			break
		if actor.side == "enemy":
			if not state.enemy_take_turn():
				break
			continue
		var acted := false
		if smart:
			for ability_id in ["count_inspire", "count_thrust", "count_sweep", "guard_stab", "guardsman_charge", "guardsman_sweep", "guard_defend", "basic_attack"]:
				if not actor.abilities.has(ability_id) or not state.ability_is_ready(actor, ability_id):
					continue
				if ability_id == "guard_defend" and actor.hp_ratio() > 0.55:
					continue
				var ability := state.ability_data(ability_id)
				var target_type := str(ability.get("target", "single_enemy"))
				if target_type == "single_enemy" or target_type == "multi_enemy":
					var target := _pick_target(state, ability_id)
					if target != null:
						acted = state.use_ability(actor, ability_id, target)
				else:
					acted = state.use_ability(actor, ability_id, null)
				if acted:
					break
		if not acted:
			var target := _pick_target(state, "basic_attack")
			if target == null:
				break
			acted = state.use_ability(actor, "basic_attack", target)
		if not acted:
			break
	return state.result


func _test_battle_flows() -> void:
	var smart_wins := 0
	var basic_wins := 0
	var total := 30
	for seed_value in range(1, total + 1):
		var s_smart := BattleState.new(units, abilities, battles["ambush"], seed_value)
		s_smart.start()
		var r1 := _auto_battle(s_smart, true)
		check(r1 == "victory" or r1 == "defeat", "умный бой (сид %d) завершается исходом %s" % [seed_value, r1])
		if r1 == "victory":
			smart_wins += 1
		var s_basic := BattleState.new(units, abilities, battles["ambush"], seed_value)
		s_basic.start()
		var r2 := _auto_battle(s_basic, false)
		check(r2 == "victory" or r2 == "defeat", "бой базовыми атаками (сид %d) завершается исходом %s" % [seed_value, r2])
		if r2 == "victory":
			basic_wins += 1
		check(s_smart.log_entries.size() > 0, "журнал боя заполнен")
	print("  [баланс засады] тактика: побед %d/%d; только базовые атаки: побед %d/%d" % [smart_wins, total, basic_wins, total])
	check(smart_wins >= int(total * 0.8), "тактичная игра уверенно приводит к победе в засаде")


func _test_defeat_scenario() -> void:
	var s := BattleState.new(units, abilities, {"allies": ["archer"], "enemies": ["bandit_axe", "bandit_sword", "bandit_bow"]}, 9)
	s.start()
	var result := _auto_battle(s, false)
	check(result == "defeat", "одиночный лучник против троих бандитов проигрывает (ветка поражения достижима)")
	check(s.finished, "бой завершён")
	var enemies_alive := 0
	for enemy in s.enemies:
		if enemy.is_alive():
			enemies_alive += 1
	check(enemies_alive > 0, "после поражения враги живы")


func _test_save_load() -> void:
	Game.clear_all_slots()
	check(not Game.has_any_slot(), "слотов сохранений нет")
	Game.start_new()
	Game.set_flag("aurora_warm", true)
	Game.set_flags({"ambush_won": true, "supplies_lost": false})
	var data := {
		"node_id": "fortress_victory",
		"line_index": 2,
		"title": "Крепость · Встреча",
		"speaker": "Капитан стражи",
		"preview": "Позвольте проводить вас к командующему.",
	}
	check(Game.save_slot(2, data), "слот 2 сохранён")
	check(Game.has_slot(2), "слот 2 существует")
	check(not Game.has_slot(1), "пустой слот не считается сохранением")
	check(Game.has_any_slot(), "есть хотя бы одно сохранение")
	var loaded := Game.get_slot(2)
	check(str(loaded.get("node_id", "")) == "fortress_victory" and int(loaded.get("line_index", -1)) == 2, "узел и строка восстановлены из слота")
	check(str(loaded.get("title", "")) == "Крепость · Встреча", "название сцены в слоте")
	check(bool(loaded.get("flags", {}).get("aurora_warm", false)) == true, "флаги в слоте")
	check(str(loaded.get("saved_at", "")) != "", "дата сохранения записана")
	Game.start_new()
	check(Game.flags.is_empty(), "новая игра очищает флаги")
	Game.restore_flags(loaded.get("flags", {}))
	check(bool(Game.get_flag("ambush_won", false)) == true, "загрузка слота восстанавливает флаги")
	Game.delete_slot(2)
	check(not Game.has_slot(2), "слот удалён")
	Game.clear_all_slots()
