extends Node
## Визуальная проверка: запускает игру с реальным окном, проходит по ключевым экранам
## и сохраняет скриншоты в /tmp/visual. Не входит в сборку игры.

const OUTPUT_DIR := "/tmp/visual"

var main: Control


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	main = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.2).timeout
	print("UI check: title music=", Audio.current_track)
	await _shot("01_title.png")
	var title_screen = main.current_screen
	title_screen._open_settings_panel()
	await get_tree().create_timer(0.45).timeout
	await _shot("01b_settings.png")
	title_screen._close_settings_panel()
	await get_tree().create_timer(0.3).timeout

	main._on_new_game()
	await get_tree().create_timer(1.6).timeout
	await _shot("02_world.png")

	# Оформление реплики-мысли.
	main._start_story("road", 1)
	await get_tree().create_timer(1.4).timeout
	if main.current_screen != null and main.current_screen.has_method("_finish_typing"):
		main.current_screen._finish_typing()
	await get_tree().create_timer(0.45).timeout
	await _shot("02b_thought.png")

	main._start_story("manor", 0)
	await get_tree().create_timer(1.4).timeout
	var story_screen = main.current_screen

	# Проверяем настоящие клики мыши через систему ввода (ЛКМ — вперёд, ПКМ — назад).
	var line_0: int = story_screen.engine.line_index
	await _send_mouse_click(MOUSE_BUTTON_LEFT, Vector2(640, 360))
	await get_tree().create_timer(0.9).timeout
	if story_screen._is_typing:
		story_screen._finish_typing()
		await _send_mouse_click(MOUSE_BUTTON_LEFT, Vector2(640, 360))
		await get_tree().create_timer(0.9).timeout
	var line_after_lmb: int = story_screen.engine.line_index
	await _send_mouse_click(MOUSE_BUTTON_RIGHT, Vector2(640, 360))
	await get_tree().create_timer(0.45).timeout
	print("UI check: LMB ", line_0, " -> ", line_after_lmb, "; RMB -> ", story_screen.engine.line_index)

	story_screen._finish_typing()
	await get_tree().create_timer(0.4).timeout
	await _shot("03_dialogue.png")

	# Пауза, сохранение в слот 2 со скриншотом.
	story_screen._open_modal()
	await get_tree().create_timer(0.4).timeout
	await _shot("03c_pause_menu.png")
	story_screen._ask_leave_to_menu()
	await get_tree().create_timer(0.4).timeout
	await _shot("03c2_leave_confirm.png")
	print("UI check: leave confirm opened=", story_screen._confirm_panel != null)
	story_screen._close_confirm_panel()
	story_screen._close_modal()
	await get_tree().create_timer(0.2).timeout
	story_screen._open_save_panel()
	await get_tree().create_timer(0.9).timeout
	await _shot("03d_save_panel.png")
	var save_panel = story_screen._overlay_panel
	if save_panel != null:
		save_panel._on_slot_pressed(2)
		await get_tree().create_timer(0.45).timeout
		await _shot("03e_save_panel_saved.png")
		var saved_data := Game.get_slot(2)
		print("UI check: save slot 2 -> node=", saved_data.get("node_id", "?"), " line=", saved_data.get("line_index", -1))
		save_panel._close()
		await get_tree().create_timer(0.3).timeout
	else:
		print("UI check: ERROR save panel not opened")

	# Длинная реплика графа (строка 5) — проверяем, что текст помещается в компактное окно.
	for i in 5:
		story_screen._finish_typing()
		story_screen._advance_input()
		await get_tree().process_frame
	story_screen._finish_typing()
	await get_tree().create_timer(0.4).timeout
	await _shot("03b_long_line.png")

	# ПКМ — на одну реплику назад, затем снова вперёд.
	var rmb := InputEventMouseButton.new()
	rmb.button_index = MOUSE_BUTTON_RIGHT
	rmb.pressed = true
	var before_rmb: int = story_screen.engine.line_index
	story_screen._unhandled_input(rmb)
	await get_tree().create_timer(0.3).timeout
	print("UI check: RMB back ", before_rmb, " -> ", story_screen.engine.line_index)
	story_screen._advance_input()
	await get_tree().create_timer(0.2).timeout

	# Пролистываем до выборов.
	var guard := 0
	while not story_screen._choices_active and guard < 100:
		guard += 1
		story_screen._finish_typing()
		story_screen._advance_input()
		await get_tree().process_frame
		await get_tree().create_timer(0.05).timeout
	await get_tree().create_timer(0.4).timeout

	# Возврат на одну реплику назад и снова вперёд (как колесом мыши вверх/вниз).
	story_screen._go_back()
	await get_tree().create_timer(0.35).timeout
	print("UI check: back → line=", story_screen.engine.line_index, " choices=", story_screen._choices_active)
	story_screen._advance_input()
	await get_tree().create_timer(0.35).timeout
	if not story_screen._choices_active:
		story_screen._finish_typing()
		story_screen._advance_input()
		await get_tree().create_timer(0.35).timeout
	await _shot("04_choices.png")

	# Выбор варианта, затем возврат назад: флаг должен откатиться.
	story_screen._on_choice_selected(0)
	await get_tree().create_timer(1.3).timeout
	print("UI check: after choice flags=", Game.flags, " node=", story_screen.engine.current_node_id)
	story_screen._go_back()
	await get_tree().create_timer(0.8).timeout
	print("UI check: after back flags=", Game.flags, " node=", story_screen.engine.current_node_id, " choices=", story_screen._choices_active)
	story_screen._advance_input()
	await get_tree().create_timer(0.4).timeout
	if not story_screen._choices_active:
		story_screen._finish_typing()
		story_screen._advance_input()
		await get_tree().create_timer(0.4).timeout
	story_screen._on_choice_selected(0)
	await get_tree().create_timer(1.3).timeout

	# Возвращаемся в главное меню и загружаем слот 2 через экран загрузки, как игрок.
	main._show_title()
	await get_tree().create_timer(1.3).timeout
	var title_screen2 = main.current_screen
	print("UI check: title music=", Audio.current_track, " load_button_enabled=", not title_screen2._load_button.disabled)
	title_screen2._open_load_panel()
	await get_tree().create_timer(0.5).timeout
	await _shot("03f_load_panel.png")
	if title_screen2._load_panel != null:
		title_screen2._load_panel._on_slot_pressed(2)
	await get_tree().create_timer(1.5).timeout
	if main.current_screen != null and main.current_screen.engine != null:
		print("UI check: loaded slot 2 -> node=", main.current_screen.engine.current_node_id, " line=", main.current_screen.engine.line_index, " flags=", Game.flags, " music=", Audio.current_track)
		await _shot("03g_loaded_from_slot.png")

	main._start_battle("ambush")
	await get_tree().create_timer(1.6).timeout
	await _shot("05_tutorial.png")

	var battle_screen = main.current_screen
	print("UI check: battle music=", Audio.current_track)
	battle_screen._on_help_confirm()
	await get_tree().create_timer(1.0).timeout
	await _shot("05_battle_start.png")

	# Кнопка «?» открывает правила прямо в бою.
	battle_screen._on_help_button_pressed()
	await get_tree().create_timer(0.35).timeout
	print("UI check: help opened=", battle_screen._help_visible)
	battle_screen._on_help_confirm()
	await get_tree().create_timer(0.35).timeout
	print("UI check: help closed=", not battle_screen._help_visible, " locked=", battle_screen._input_locked)

	# Подтверждение выхода из боя в главное меню.
	battle_screen._open_modal()
	await get_tree().create_timer(0.35).timeout
	battle_screen._ask_leave_to_menu()
	await get_tree().create_timer(0.4).timeout
	await _shot("05c_battle_leave_confirm.png")
	print("UI check: battle leave confirm opened=", battle_screen._confirm_panel != null)
	battle_screen._close_confirm_panel()
	battle_screen._close_modal()
	await get_tree().create_timer(0.3).timeout

	if battle_screen != null and battle_screen.has_method("_on_ability_pressed"):
		battle_screen._on_ability_pressed("count_sweep")
		await get_tree().create_timer(0.4).timeout
		await _shot("06_targeting.png")
		battle_screen._on_card_clicked(battle_screen._enemy_cards[1])
		await get_tree().create_timer(0.35).timeout
		await _shot("07_action.png")

	Engine.time_scale = 2.6
	await _auto_play_battle(battle_screen)
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.7).timeout
	await _shot("08_battle_result.png")

	if battle_screen != null and battle_screen._result_shown:
		battle_screen._on_result_continue()
		await get_tree().create_timer(1.5).timeout
		await _shot("09_victory_branch.png")

	main._start_story("fortress_victory", 999)
	await get_tree().create_timer(1.8).timeout
	await _shot("10_ending_victory.png")

	Game.set_flags({"aurora_warm": false, "ambush_won": false, "ambush_lost": true, "supplies_lost": true, "wounded": true})
	main._start_story("fortress_defeat", 999)
	await get_tree().create_timer(1.8).timeout
	await _shot("11_ending_defeat.png")

	Game.clear_all_slots()
	print("VISUAL CHECK DONE")
	get_tree().quit(0)


func _send_mouse_click(button_index: int, pos: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button_index
		event.pressed = pressed
		event.position = pos
		event.global_position = pos
		Input.parse_input_event(event)
		await get_tree().process_frame


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(OUTPUT_DIR + "/" + file_name)
	print("saved ", file_name, " ", image.get_size())


func _auto_play_battle(battle_screen) -> void:
	var iterations := 0
	while iterations < 500:
		iterations += 1
		await get_tree().create_timer(0.15).timeout
		if battle_screen == null or not is_instance_valid(battle_screen):
			break
		if battle_screen._result_shown:
			break
		if battle_screen.state == null or battle_screen.state.finished:
			continue
		if battle_screen._input_locked or battle_screen._targeting:
			continue
		var actor = battle_screen.state.current
		if actor == null or actor.side != "ally":
			continue
		var chosen := ""
		for ability_id in ["count_inspire", "count_thrust", "count_sweep", "guard_stab", "guardsman_charge", "guardsman_sweep", "guard_defend", "basic_attack"]:
			if not actor.abilities.has(ability_id) or not battle_screen.state.ability_is_ready(actor, ability_id):
				continue
			if ability_id == "guard_defend" and actor.hp_ratio() > 0.55:
				continue
			chosen = ability_id
			break
		if chosen == "":
			chosen = "basic_attack"
		battle_screen._on_ability_pressed(chosen)
		if battle_screen._targeting:
			var card = _pick_enemy_card(battle_screen, chosen)
			if card != null:
				battle_screen._on_card_clicked(card)


func _pick_enemy_card(battle_screen, ability_id: String):
	var ability: Dictionary = battle_screen.state.ability_data(ability_id)
	var alive: Array = []
	for card in battle_screen._enemy_cards:
		if card.unit != null and card.unit.is_alive():
			alive.append(card)
	if alive.is_empty():
		return null
	if ability.has("far_multiplier"):
		return alive[alive.size() - 1]
	if str(ability.get("target", "")) == "multi_enemy":
		return alive[int(alive.size() / 2)]
	var best = alive[0]
	for card in alive:
		if card.unit.hp < best.unit.hp:
			best = card
	return best
