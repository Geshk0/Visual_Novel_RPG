extends Control
## Боевой экран: карточки союзников и врагов, очередь ходов, журнал боя,
## панель способностей, выбор цели, всплывающие числа урона и экран результата.

signal battle_finished(result: String)
signal title_requested

const IMAGES_DIR := "res://assets/images/"
const CARD_SCENE := preload("res://scenes/unit_card.tscn")
const DEFAULT_HINT := "Выберите способность (описание — при наведении). Урон указан в % от атаки бойца."

var state: BattleState = null
var battle_cfg: Dictionary = {}
var units_db: Dictionary = {}
var abilities_db: Dictionary = {}

var _bg: TextureRect
var _title_label: Label
var _subtitle_label: Label
var _round_label: Label
var _order_box: HBoxContainer
var _ally_column: VBoxContainer
var _enemy_column: VBoxContainer
var _log_scroll: ScrollContainer
var _log_label: RichTextLabel
var _actor_label: Label
var _action_body: VBoxContainer
var _hint_label: Label
var _modal_layer: Control
var _help_layer: Control = null
var _help_confirm_button: Button = null
var _help_visible: bool = false
var _battle_started: bool = false
var _settings_panel: SettingsPanel = null
var _confirm_panel: ConfirmPanel = null
var _result_layer: Control = null

var _card_by_uid: Dictionary = {}
var _ally_cards: Array[UnitCard] = []
var _enemy_cards: Array[UnitCard] = []
var _shown_log_count: int = 0
var _log_bbcode: String = ""
var _ability_buttons: Array[Button] = []
var _ability_ids: Array[String] = []
var _selected_ability: String = ""
var _targeting: bool = false
var _input_locked: bool = true
var _turn_seq: int = 0
var _battle_result: String = ""
var _result_shown: bool = false
var _finished_emitted: bool = false
var _modal_active: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 16
	top_bar.offset_right = -16
	top_bar.offset_top = 10
	top_bar.offset_bottom = 96
	var bar_sb := UITheme.box(Color(0.05, 0.065, 0.125, 0.94), Color(0.788, 0.643, 0.361, 0.45), 1, 12, Vector4(18, 8, 18, 14))
	bar_sb.shadow_color = Color(0, 0, 0, 0.4)
	bar_sb.shadow_size = 8
	bar_sb.shadow_offset = Vector2(0, 3)
	top_bar.add_theme_stylebox_override("panel", bar_sb)
	add_child(top_bar)
	var bar_vbox := VBoxContainer.new()
	bar_vbox.add_theme_constant_override("separation", 5)
	top_bar.add_child(bar_vbox)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	bar_vbox.add_child(row1)
	_title_label = Label.new()
	_title_label.theme_type_variation = &"SubheadingLabel"
	_title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row1.add_child(_title_label)
	_subtitle_label = Label.new()
	_subtitle_label.theme_type_variation = &"SmallLabel"
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(_subtitle_label)
	_round_label = Label.new()
	_round_label.theme_type_variation = &"BodyBoldLabel"
	_round_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_round_label.custom_minimum_size = Vector2(110, 0)
	_round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_round_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row1.add_child(_round_label)
	var help_button := Button.new()
	help_button.theme_type_variation = &"IconButton"
	help_button.text = "?"
	help_button.add_theme_font_size_override("font_size", 19)
	help_button.tooltip_text = "Правила боя"
	help_button.custom_minimum_size = Vector2(34, 32)
	help_button.focus_mode = Control.FOCUS_NONE
	help_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	help_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	help_button.pressed.connect(_on_help_button_pressed)
	row1.add_child(help_button)
	var menu_button := UITheme.make_icon_button("res://assets/icons/menu.svg", Vector2(34, 32), 18)
	menu_button.tooltip_text = "Меню (Esc)"
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_button.pressed.connect(_open_modal)
	row1.add_child(menu_button)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	bar_vbox.add_child(row2)
	var order_caption := Label.new()
	order_caption.theme_type_variation = &"SmallLabel"
	order_caption.text = "Очередь ходов:"
	order_caption.add_theme_font_size_override("font_size", 13)
	order_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row2.add_child(order_caption)
	_order_box = HBoxContainer.new()
	_order_box.add_theme_constant_override("separation", 5)
	_order_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_order_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(_order_box)

	_ally_column = VBoxContainer.new()
	_ally_column.anchor_left = 0.0
	_ally_column.anchor_right = 0.0
	_ally_column.anchor_top = 0.0
	_ally_column.anchor_bottom = 1.0
	_ally_column.offset_left = 20
	_ally_column.offset_right = 336
	_ally_column.offset_top = 108
	_ally_column.offset_bottom = -12
	_ally_column.add_theme_constant_override("separation", 6)
	add_child(_ally_column)
	var ally_header := Label.new()
	ally_header.theme_type_variation = &"OverlineLabel"
	ally_header.text = "ВАШ ОТРЯД"
	_ally_column.add_child(ally_header)

	_enemy_column = VBoxContainer.new()
	_enemy_column.anchor_left = 1.0
	_enemy_column.anchor_right = 1.0
	_enemy_column.anchor_top = 0.0
	_enemy_column.anchor_bottom = 1.0
	_enemy_column.offset_left = -336
	_enemy_column.offset_right = -20
	_enemy_column.offset_top = 108
	_enemy_column.offset_bottom = -12
	_enemy_column.add_theme_constant_override("separation", 6)
	add_child(_enemy_column)
	var enemy_header := Label.new()
	enemy_header.theme_type_variation = &"OverlineLabel"
	enemy_header.text = "ПРОТИВНИКИ"
	enemy_header.add_theme_color_override("font_color", Color(0.85, 0.55, 0.5))
	_enemy_column.add_child(enemy_header)

	var log_panel := PanelContainer.new()
	log_panel.anchor_left = 0.5
	log_panel.anchor_right = 0.5
	log_panel.offset_left = -292
	log_panel.offset_right = 292
	log_panel.offset_top = 108
	log_panel.offset_bottom = 466
	var log_sb := UITheme.box(Color(0.05, 0.065, 0.125, 0.9), Color(0.788, 0.643, 0.361, 0.35), 1, 12, Vector4(16, 10, 16, 10))
	log_panel.add_theme_stylebox_override("panel", log_sb)
	add_child(log_panel)
	var log_vbox := VBoxContainer.new()
	log_vbox.add_theme_constant_override("separation", 4)
	log_panel.add_child(log_vbox)
	var log_header := Label.new()
	log_header.theme_type_variation = &"OverlineLabel"
	log_header.text = "ХОД БОЯ"
	log_vbox.add_child(log_header)
	_log_scroll = ScrollContainer.new()
	_log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_log_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	log_vbox.add_child(_log_scroll)
	_log_label = RichTextLabel.new()
	_log_label.bbcode_enabled = true
	_log_label.fit_content = true
	_log_label.scroll_active = false
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_label.focus_mode = Control.FOCUS_NONE
	_log_label.add_theme_font_size_override("normal_font_size", 16)
	_log_label.add_theme_font_size_override("bold_font_size", 16)
	_log_label.add_theme_font_size_override("italics_font_size", 16)
	_log_label.add_theme_constant_override("line_separation", 3)
	_log_scroll.add_child(_log_label)

	var action_panel := PanelContainer.new()
	action_panel.anchor_left = 0.5
	action_panel.anchor_right = 0.5
	action_panel.anchor_top = 1.0
	action_panel.anchor_bottom = 1.0
	action_panel.offset_left = -292
	action_panel.offset_right = 292
	action_panel.offset_top = -238
	action_panel.offset_bottom = -16
	var action_sb := UITheme.box(Color(0.05, 0.065, 0.125, 0.94), Color(0.788, 0.643, 0.361, 0.5), 1, 12, Vector4(16, 10, 16, 8))
	action_sb.shadow_color = Color(0, 0, 0, 0.4)
	action_sb.shadow_size = 10
	action_sb.shadow_offset = Vector2(0, 3)
	action_panel.add_theme_stylebox_override("panel", action_sb)
	add_child(action_panel)
	var action_vbox := VBoxContainer.new()
	action_vbox.add_theme_constant_override("separation", 6)
	action_panel.add_child(action_vbox)
	_actor_label = Label.new()
	_actor_label.theme_type_variation = &"BodyBoldLabel"
	_actor_label.custom_minimum_size = Vector2(0, 26)
	action_vbox.add_child(_actor_label)
	_action_body = VBoxContainer.new()
	_action_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_vbox.add_child(_action_body)
	_hint_label = Label.new()
	_hint_label.theme_type_variation = &"SmallLabel"
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.custom_minimum_size = Vector2(0, 34)
	_hint_label.text = DEFAULT_HINT
	action_vbox.add_child(_hint_label)

	_build_modal()
	_build_help()


func _build_help() -> void:
	_help_layer = Control.new()
	_help_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_help_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_help_layer.z_index = 95
	_help_layer.visible = false
	add_child(_help_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_help_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -410
	panel.offset_right = 410
	panel.offset_top = -342
	panel.offset_bottom = 342
	var sb := UITheme.box(Color(0.055, 0.07, 0.13, 0.98), UITheme.COL_GOLD_SOFT, 2, 18, Vector4(34, 18, 34, 16))
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", sb)
	_help_layer.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)
	var overline := Label.new()
	overline.theme_type_variation = &"OverlineLabel"
	overline.text = "ПРАВИЛА БОЯ"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(overline)
	var title := Label.new()
	title.theme_type_variation = &"HeadingLabel"
	title.text = "Как идёт сражение"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var divider := ColorRect.new()
	divider.color = Color(0.788, 0.643, 0.361, 0.4)
	divider.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(divider)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.focus_mode = Control.FOCUS_NONE
	text.add_theme_font_size_override("normal_font_size", 17)
	text.add_theme_font_size_override("bold_font_size", 17)
	text.add_theme_font_size_override("italics_font_size", 17)
	text.add_theme_constant_override("line_separation", 5)
	text.text = "[b]Очередь ходов.[/b] Она строится по очкам инициативы (ОИ): быстрые бойцы ходят раньше и чаще. После хода боец возвращается в очередь на место по своей инициативе.\n\n" \
		+ "[b]Ваш ход.[/b] Нажмите на способность (или клавиши 1–4), затем на карту противника. Esc — отмена выбора цели.\n\n" \
		+ "[b]Урон.[/b] Проценты показывают долю от атаки бойца: «140% атаки» — в 1,4 раза сильнее обычного удара. Защита цели снижает урон.\n\n" \
		+ "[b]Перезарядка.[/b] Число своих ходов, через которое приём снова доступен; кнопка показывает остаток.\n\n" \
		+ "[b]Тактика.[/b] «Воодушевление» графа ускоряет союзников и снимает эффекты; «Оборона» стражника даёт щит (20% ОЗ — очков здоровья); «Укол» — дополнительный ход; «Натиск» гвардейца сильнее по дальней цели; «Взмах» задевает до трёх врагов.\n\n" \
		+ "[b]Исход.[/b] Победа и поражение ведут к разным веткам сюжета — бой меняет историю."
	vbox.add_child(text)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)
	_help_confirm_button = Button.new()
	_help_confirm_button.theme_type_variation = &"MenuBtn"
	_help_confirm_button.text = "Начать бой"
	_help_confirm_button.custom_minimum_size = Vector2(340, 52)
	_help_confirm_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_help_confirm_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_help_confirm_button.pressed.connect(_on_help_confirm)
	vbox.add_child(_help_confirm_button)


func _build_modal() -> void:
	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.z_index = 100
	_modal_layer.visible = false
	add_child(_modal_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -340
	panel.offset_right = 340
	panel.offset_top = -205
	panel.offset_bottom = 205
	var sb := UITheme.box(Color(0.055, 0.07, 0.13, 0.98), UITheme.COL_GOLD_SOFT, 2, 18, Vector4(34, 22, 34, 20))
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", sb)
	_modal_layer.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)
	var overline := Label.new()
	overline.theme_type_variation = &"OverlineLabel"
	overline.text = "ПАУЗА"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(overline)
	var title := Label.new()
	title.theme_type_variation = &"HeadingLabel"
	title.text = "Меню боя"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var note := Label.new()
	note.theme_type_variation = &"SmallLabel"
	note.text = "Сохранение во время боя недоступно. Прогресс боя не сохраняется."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(note)
	vbox.add_child(_make_modal_button("Продолжить бой", _close_modal))
	vbox.add_child(_make_modal_button("Настройки", _open_settings_panel))
	vbox.add_child(_make_modal_button("В главное меню", _ask_leave_to_menu))


func _make_modal_button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.theme_type_variation = &"MenuBtn"
	btn.text = text
	btn.custom_minimum_size = Vector2(360, 46)
	btn.add_theme_font_size_override("font_size", 19)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(callback)
	return btn


func _open_settings_panel() -> void:
	_close_modal()
	if _settings_panel != null and is_instance_valid(_settings_panel):
		return
	Audio.play_sfx("click")
	_settings_panel = SettingsPanel.new()
	_settings_panel.closed.connect(_close_settings_panel)
	add_child(_settings_panel)


func _close_settings_panel() -> void:
	if _settings_panel != null and is_instance_valid(_settings_panel):
		_settings_panel.queue_free()
	_settings_panel = null


func begin(p_units_db: Dictionary, p_abilities_db: Dictionary, cfg: Dictionary) -> void:
	units_db = p_units_db
	abilities_db = p_abilities_db
	battle_cfg = cfg
	Audio.play_music(str(cfg.get("music", "battle")))
	_title_label.text = str(cfg.get("title", "Бой"))
	_subtitle_label.text = str(cfg.get("subtitle", ""))
	_hint_label.text = str(cfg.get("hint", ""))
	var bg_name := str(cfg.get("background", ""))
	if bg_name != "" and ResourceLoader.exists(IMAGES_DIR + bg_name + ".jpg"):
		_bg.texture = load(IMAGES_DIR + bg_name + ".jpg")
	_clear_cards()
	_clear_action_body()
	_ability_buttons.clear()
	_ability_ids.clear()
	_selected_ability = ""
	_targeting = false
	_result_shown = false
	_finished_emitted = false
	_battle_result = ""
	_turn_seq = 0
	_shown_log_count = 0
	_log_bbcode = ""
	_log_label.text = ""
	if _round_label != null:
		_round_label.text = "Раунд 1"
	state = BattleState.new(units_db, abilities_db, battle_cfg)
	state.turn_started.connect(_on_turn_started)
	state.unit_updated.connect(_on_unit_updated)
	state.action_resolved.connect(_on_action_resolved)
	state.battle_finished.connect(_on_battle_finished_state)
	for unit in state.allies:
		_add_card(unit, _ally_column, true)
	for unit in state.enemies:
		_add_card(unit, _enemy_column, false)
	_battle_started = false
	_help_visible = false
	if _help_layer != null:
		_help_layer.visible = false
	_input_locked = true
	if bool(cfg.get("tutorial", true)) and Settings.show_tutorial:
		_show_help(true)
	else:
		_battle_started = true
		_input_locked = false
		state.start()


func _show_help(starting_battle: bool) -> void:
	if _help_layer == null or _result_shown:
		return
	_help_visible = true
	_help_confirm_button.text = "Начать бой" if starting_battle else "Продолжить бой"
	_help_layer.visible = true
	_help_layer.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_help_layer, "modulate:a", 1.0, 0.2)
	_help_confirm_button.call_deferred("grab_focus")


func _on_help_button_pressed() -> void:
	if _result_shown or _help_visible or not _battle_started:
		return
	if _input_locked or _targeting or state == null or state.finished:
		return
	if state.current == null or state.current.side != "ally":
		return
	_input_locked = true
	_show_help(false)


func _on_help_confirm() -> void:
	if not _help_visible:
		return
	_help_visible = false
	_help_layer.visible = false
	if not _battle_started:
		_battle_started = true
		_input_locked = false
		state.start()
	else:
		_input_locked = false


func _add_card(unit: BattleUnit, column: VBoxContainer, is_ally: bool) -> void:
	var card := CARD_SCENE.instantiate() as UnitCard
	column.add_child(card)
	card.setup(unit)
	card.clicked.connect(_on_card_clicked)
	_card_by_uid[unit.uid] = card
	if is_ally:
		_ally_cards.append(card)
	else:
		_enemy_cards.append(card)


func _clear_cards() -> void:
	for card in _ally_cards:
		if is_instance_valid(card):
			if card.get_parent() != null:
				card.get_parent().remove_child(card)
			card.queue_free()
	for card in _enemy_cards:
		if is_instance_valid(card):
			if card.get_parent() != null:
				card.get_parent().remove_child(card)
			card.queue_free()
	_ally_cards.clear()
	_enemy_cards.clear()
	_card_by_uid.clear()
	if _order_box != null:
		for child in _order_box.get_children():
			_order_box.remove_child(child)
			child.queue_free()


func _on_turn_started(unit: BattleUnit) -> void:
	_turn_seq += 1
	_present_turn(unit, _turn_seq)


func _present_turn(unit: BattleUnit, seq: int) -> void:
	while _input_locked:
		await get_tree().create_timer(0.05).timeout
	if seq != _turn_seq or state == null or state.finished:
		return
	_sync_log()
	_refresh_all_cards()
	_update_turn_order()
	_set_active_card(unit)
	_round_label.text = "Раунд %d" % state.round_number
	_selected_ability = ""
	_targeting = false
	_clear_target_highlights()
	if unit.side == "enemy":
		_show_enemy_panel(unit)
		await get_tree().create_timer(0.8).timeout
		if seq != _turn_seq or state == null or state.finished or state.current != unit:
			return
		_input_locked = true
		_build_waiting_panel("Противник действует…")
		state.enemy_take_turn()
	else:
		_input_locked = false
		_build_ability_panel(unit)


func _on_unit_updated(unit: BattleUnit) -> void:
	if unit != null and _card_by_uid.has(unit.uid):
		var card: UnitCard = _card_by_uid[unit.uid]
		if is_instance_valid(card):
			card.refresh()


func _on_action_resolved(info: Dictionary) -> void:
	_input_locked = true
	_sync_log()
	_refresh_all_cards()
	var hits: Array = info.get("hits", [])
	for hit in hits:
		var target = hit.get("target")
		if target == null or not _card_by_uid.has(target.uid):
			continue
		var card: UnitCard = _card_by_uid[target.uid]
		if not is_instance_valid(card):
			continue
		var center := card.global_position + Vector2(card.size.x * 0.5, 24)
		if int(hit.get("absorbed", 0)) > 0:
			_spawn_float("Щит −%d" % int(hit["absorbed"]), center + Vector2(-30, -16), Color(0.6, 0.82, 1.0), 20)
		if int(hit.get("damage", 0)) > 0:
			var col := Color(1.0, 0.86, 0.55) if target.side == "enemy" else Color(1.0, 0.55, 0.55)
			_spawn_float("−%d" % int(hit["damage"]), center, col, 26)
		card.pulse(Color(1.0, 0.78, 0.6, 1.0) if target.side == "enemy" else Color(1.0, 0.55, 0.55, 1.0))
	var support_text := _support_float_text(info)
	if not hits.is_empty():
		Audio.play_sfx("hit", 0.9)
	elif support_text != "":
		Audio.play_sfx("chime", 0.8)
	if support_text != "":
		for target in info.get("support_targets", []):
			if target == null or not _card_by_uid.has(target.uid):
				continue
			var support_card: UnitCard = _card_by_uid[target.uid]
			if not is_instance_valid(support_card):
				continue
			var support_center := support_card.global_position + Vector2(support_card.size.x * 0.5, 24)
			_spawn_float(support_text, support_center + Vector2(-20, 0), Color(0.68, 0.88, 1.0), 20)
			support_card.pulse(Color(0.65, 0.85, 1.0, 1.0))
	await get_tree().create_timer(0.85).timeout
	_input_locked = false


func _support_float_text(info: Dictionary) -> String:
	if state == null:
		return ""
	var ability: Dictionary = state.ability_data(str(info.get("ability_id", "")))
	var result := ""
	for effect in ability.get("support_effects", []):
		var effect_type := str(effect.get("type", ""))
		if effect_type == "shield":
			return "+Щит"
		if effect_type == "initiative_buff":
			result = "+%d ОИ" % int(effect.get("value", 0))
		elif effect_type == "cleanse" and result == "":
			result = "Очищение"
	return result


func _on_battle_finished_state(result: String) -> void:
	_battle_result = result
	_sync_log()
	_refresh_all_cards()
	_update_turn_order()
	_flush_result_when_ready()


func _flush_result_when_ready() -> void:
	while _input_locked:
		await get_tree().create_timer(0.05).timeout
	if _result_shown or _battle_result == "":
		return
	await get_tree().create_timer(0.55).timeout
	if not _result_shown:
		_show_result(_battle_result)


func _build_ability_panel(unit: BattleUnit) -> void:
	_actor_label.text = "Ход: %s (атака %d)" % [unit.name, unit.attack]
	_hint_label.text = DEFAULT_HINT
	_clear_action_body()
	_ability_buttons.clear()
	_ability_ids.clear()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_action_body.add_child(grid)
	for ability_id in unit.abilities:
		var ability: Dictionary = state.ability_data(ability_id)
		if ability.is_empty():
			continue
		var cooldown := state.cooldown_left(unit, ability_id)
		var btn := Button.new()
		btn.theme_type_variation = &"AbilityButton"
		btn.custom_minimum_size = Vector2(0, 58)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if cooldown > 0:
			btn.text = "%s · откат %d" % [str(ability.get("name", ability_id)), cooldown]
			btn.disabled = true
		else:
			var ability_name := str(ability.get("name", ability_id))
			var short := _ability_short(ability)
			var btn_text := ability_name if short == "" else "%s · %s" % [ability_name, short]
			var font := UITheme.font_bold()
			if font.get_string_size(btn_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 236.0:
				short = short.replace(" атаки", "")
				btn_text = ability_name if short == "" else "%s · %s" % [ability_name, short]
			if font.get_string_size(btn_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 236.0 and short.contains("по "):
				short = "%d%% · ×%d" % [int(round(float(ability.get("multiplier", 0.0)) * 100.0)), int(ability.get("max_targets", 0))]
				btn_text = "%s · %s" % [ability_name, short]
			btn.text = btn_text
			btn.disabled = false
		btn.tooltip_text = str(ability.get("description", ""))
		btn.mouse_entered.connect(_on_ability_hover.bind(ability_id))
		btn.mouse_exited.connect(_on_ability_unhover)
		btn.pressed.connect(_on_ability_pressed.bind(ability_id))
		grid.add_child(btn)
		_ability_buttons.append(btn)
		_ability_ids.append(ability_id)


func _ability_short(ability: Dictionary) -> String:
	var parts: Array[String] = []
	var mult := float(ability.get("multiplier", 0.0))
	if mult > 0.0:
		if ability.has("far_multiplier"):
			parts.append("%d–%d%% атаки" % [int(round(mult * 100.0)), int(round(float(ability["far_multiplier"]) * 100.0))])
		elif int(ability.get("max_targets", 0)) > 0:
			parts.append("%d%% по %d целям" % [int(round(mult * 100.0)), int(ability["max_targets"])])
		else:
			parts.append("%d%% атаки" % int(round(mult * 100.0)))
	for effect in ability.get("support_effects", []):
		var effect_type := str(effect.get("type", ""))
		if effect_type == "shield":
			parts.append("щит %d%% ОЗ" % int(round(float(effect.get("fraction", 0.2)) * 100.0)))
		elif effect_type == "initiative_buff":
			parts.append("+%d ОИ" % int(effect.get("value", 0)))
	for effect in ability.get("self_effects", []):
		var effect_type := str(effect.get("type", ""))
		if effect_type == "extra_turn":
			parts.append("доп. ход")
		elif effect_type == "initiative_buff":
			parts.append("+%d ОИ" % int(effect.get("value", 0)))
	if parts.is_empty():
		for effect in ability.get("support_effects", []):
			if str(effect.get("type", "")) == "cleanse":
				parts.append("снятие эффектов")
	return " · ".join(parts)


func _on_ability_hover(ability_id: String) -> void:
	if _input_locked or _targeting or state == null:
		return
	var ability: Dictionary = state.ability_data(ability_id)
	if not ability.is_empty():
		_hint_label.text = str(ability.get("description", ""))


func _on_ability_unhover() -> void:
	if _input_locked or _targeting:
		return
	if _hint_label != null and state != null and not state.finished and state.current != null and state.current.side == "ally":
		_hint_label.text = DEFAULT_HINT


func _on_ability_pressed(ability_id: String) -> void:
	if _input_locked or _targeting or state == null or state.finished:
		return
	var actor := state.current
	if actor == null or actor.side != "ally" or not actor.is_alive():
		return
	if not state.ability_is_ready(actor, ability_id):
		return
	var ability: Dictionary = state.ability_data(ability_id)
	if ability.is_empty():
		return
	var target_type := str(ability.get("target", "single_enemy"))
	if target_type == "single_enemy" or target_type == "multi_enemy":
		_selected_ability = ability_id
		_targeting = true
		_build_targeting_panel(ability)
		_set_targets_highlight(true)
	else:
		_selected_ability = ""
		_targeting = false
		_input_locked = true
		_actor_label.text = "Ход: %s" % actor.name
		_build_waiting_panel("Применяем «%s»…" % str(ability.get("name", "")))
		state.use_ability(actor, ability_id, null)


func _build_targeting_panel(ability: Dictionary) -> void:
	_actor_label.text = "«%s» — выберите цель" % str(ability.get("name", ""))
	_clear_action_body()
	var is_multi := str(ability.get("target", "")) == "multi_enemy"
	var info_text := "Нажмите на карту противника. Esc или «Отмена» — вернуться к способностям."
	if is_multi:
		info_text = "Основная цель и до %d соседних врагов. Нажмите на карту цели. Esc — отмена." % max(0, int(ability.get("max_targets", 3)) - 1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_action_body.add_child(row)
	var lbl := Label.new()
	lbl.text = info_text
	lbl.theme_type_variation = &"BodyLabel"
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lbl)
	var cancel := Button.new()
	cancel.theme_type_variation = &"SmallButton"
	cancel.text = "Отмена (Esc)"
	cancel.custom_minimum_size = Vector2(140, 46)
	cancel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cancel.pressed.connect(_cancel_targeting)
	row.add_child(cancel)
	_hint_label.text = str(ability.get("description", ""))


func _cancel_targeting() -> void:
	if not _targeting:
		return
	_targeting = false
	_selected_ability = ""
	_clear_target_highlights()
	if state != null and not state.finished and state.current != null and state.current.side == "ally" and not _input_locked:
		_build_ability_panel(state.current)


func _set_targets_highlight(enabled: bool) -> void:
	for card in _enemy_cards:
		if is_instance_valid(card) and card.unit != null and card.unit.is_alive():
			card.set_targetable(enabled)


func _clear_target_highlights() -> void:
	for card in _ally_cards:
		if is_instance_valid(card):
			card.set_targetable(false)
	for card in _enemy_cards:
		if is_instance_valid(card):
			card.set_targetable(false)


func _on_card_clicked(card: UnitCard) -> void:
	if _input_locked or not _targeting or _selected_ability == "" or state == null or state.finished:
		return
	var actor := state.current
	if actor == null or card.unit == null or card.unit.side == actor.side or not card.unit.is_alive():
		return
	var ability_id := _selected_ability
	_selected_ability = ""
	_targeting = false
	_clear_target_highlights()
	_input_locked = true
	var ability: Dictionary = state.ability_data(ability_id)
	_actor_label.text = "Ход: %s" % actor.name
	_build_waiting_panel("Применяем «%s»…" % str(ability.get("name", "")))
	state.use_ability(actor, ability_id, card.unit)


func _build_waiting_panel(text: String) -> void:
	_clear_action_body()
	var lbl := Label.new()
	lbl.text = text
	lbl.theme_type_variation = &"BodyLabel"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_action_body.add_child(lbl)


func _show_enemy_panel(unit: BattleUnit) -> void:
	_actor_label.text = "Ход противника: %s" % unit.name
	_build_waiting_panel("Противник готовит удар…")
	_hint_label.text = str(battle_cfg.get("hint", ""))


func _clear_action_body() -> void:
	for child in _action_body.get_children():
		_action_body.remove_child(child)
		child.queue_free()


func _update_turn_order() -> void:
	if _order_box == null:
		return
	for child in _order_box.get_children():
		_order_box.remove_child(child)
		child.queue_free()
	if state == null:
		return
	var queue_units: Array[BattleUnit] = state.get_upcoming_order()
	for index in queue_units.size():
		var unit: BattleUnit = queue_units[index]
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ally := unit.side == "ally"
		var is_current := index == 0 and state.current != null and not state.finished and state.current == unit
		var bg := Color(0.12, 0.17, 0.30, 0.95) if ally else Color(0.28, 0.13, 0.14, 0.95)
		var border := UITheme.COL_GOLD if is_current else (Color(0.45, 0.6, 0.85, 0.45) if ally else Color(0.85, 0.42, 0.42, 0.45))
		chip.add_theme_stylebox_override("panel", UITheme.box(bg, border, 2 if is_current else 1, 6, Vector4(8, 3, 8, 3)))
		var lbl := Label.new()
		lbl.text = unit.short_name
		lbl.add_theme_font_override("font", UITheme.font_bold() if is_current else UITheme.font_regular())
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", UITheme.COL_GOLD if is_current else UITheme.COL_TEXT)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(lbl)
		_order_box.add_child(chip)


func _set_active_card(unit: BattleUnit) -> void:
	for card in _ally_cards + _enemy_cards:
		if is_instance_valid(card):
			card.set_active(card.unit == unit)


func _refresh_all_cards() -> void:
	for card in _ally_cards + _enemy_cards:
		if is_instance_valid(card):
			card.refresh()


func _sync_log() -> void:
	if state == null or _log_label == null:
		return
	while _shown_log_count < state.log_entries.size():
		var entry: Dictionary = state.log_entries[_shown_log_count]
		_shown_log_count += 1
		_append_log_line(str(entry.get("text", "")), str(entry.get("kind", "info")))


func _append_log_line(text: String, kind: String) -> void:
	var formatted := text
	match kind:
		"system":
			formatted = "[color=#e2b95f][b]%s[/b][/color]" % text
		"round":
			formatted = "[center][color=#8fb4e8]%s[/color][/center]" % text
		"action":
			formatted = "[color=#fff3d6][b]%s[/b][/color]" % text
		"damage":
			formatted = "[color=#e8b2a8]%s[/color]" % text
		"status":
			formatted = "[color=#9cc7e8]%s[/color]" % text
		"death":
			formatted = "[color=#e07a7a][b]%s[/b][/color]" % text
		_:
			formatted = "[color=#f0ead9]%s[/color]" % text
	if _log_bbcode != "":
		_log_bbcode += "\n"
	_log_bbcode += formatted
	_log_label.text = _log_bbcode
	call_deferred("_scroll_log_to_bottom")


func _scroll_log_to_bottom() -> void:
	if _log_scroll == null:
		return
	var scrollbar := _log_scroll.get_v_scroll_bar()
	_log_scroll.scroll_vertical = int(scrollbar.max_value)


func _spawn_float(text: String, center: Vector2, color: Color, font_size: int) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.z_index = 80
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", UITheme.font_bold())
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
	lbl.add_theme_constant_override("outline_size", 6)
	add_child(lbl)
	lbl.position = center - Vector2(28, 18)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.finished.connect(func(): lbl.queue_free())


func _show_result(result: String) -> void:
	if _result_shown:
		return
	_result_shown = true
	_input_locked = true
	_targeting = false
	_clear_target_highlights()
	var won := result == "victory"
	Audio.play_sfx("chime" if won else "hit", 0.8)
	_result_layer = Control.new()
	_result_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_result_layer.z_index = 90
	_result_layer.modulate.a = 0.0
	add_child(_result_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.84)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_result_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -370
	panel.offset_right = 370
	panel.offset_top = -230
	panel.offset_bottom = 230
	var border_color := UITheme.COL_GOLD if won else Color(0.85, 0.45, 0.45)
	var sb := UITheme.box(Color(0.055, 0.07, 0.13, 0.98), border_color, 2, 18, Vector4(36, 26, 36, 24))
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", sb)
	_result_layer.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)
	var overline := Label.new()
	overline.theme_type_variation = &"OverlineLabel"
	overline.text = "ИТОГ БОЯ"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(overline)
	var title := Label.new()
	title.theme_type_variation = &"EndTitleLabel"
	title.text = "Победа!" if won else "Поражение"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UITheme.COL_GOLD if won else Color(0.9, 0.5, 0.48))
	vbox.add_child(title)
	var text_label := Label.new()
	text_label.theme_type_variation = &"BodyLabel"
	text_label.text = "Разбойники повержены. Обоз и припасы спасены." if won else "Отряд разбит, а обоз разграблен. Но история на этом не заканчивается."
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(text_label)
	var note := Label.new()
	note.theme_type_variation = &"SmallLabel"
	note.text = "Исход боя записан в сюжетные флаги и определит следующую сцену."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(note)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)
	var rounds_label := Label.new()
	rounds_label.theme_type_variation = &"SmallLabel"
	rounds_label.text = "Раундов: %d" % (state.round_number if state != null else 1)
	rounds_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(rounds_label)
	var btn := Button.new()
	btn.theme_type_variation = &"MenuBtn"
	btn.text = "Продолжить историю"
	btn.custom_minimum_size = Vector2(360, 54)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(_on_result_continue)
	vbox.add_child(btn)
	var tween := create_tween()
	tween.tween_property(_result_layer, "modulate:a", 1.0, 0.35)
	btn.call_deferred("grab_focus")


func _on_result_continue() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	battle_finished.emit(_battle_result)


func _ask_leave_to_menu() -> void:
	if _confirm_panel != null and is_instance_valid(_confirm_panel):
		return
	Audio.play_sfx("click")
	var panel := ConfirmPanel.new()
	panel.title_text = "Выйти в главное меню?"
	panel.message_text = "Прогресс боя не сохраняется и будет потерян."
	panel.confirm_text = "Выйти"
	panel.cancel_text = "Остаться"
	panel.confirmed.connect(_confirm_leave_to_menu)
	panel.cancelled.connect(_close_confirm_panel)
	_confirm_panel = panel
	add_child(panel)


func _close_confirm_panel() -> void:
	if _confirm_panel != null and is_instance_valid(_confirm_panel):
		_confirm_panel.queue_free()
	_confirm_panel = null


func _confirm_leave_to_menu() -> void:
	_close_confirm_panel()
	_leave_to_title()


func _open_modal() -> void:
	if _modal_active or _result_shown or _help_visible:
		return
	if _confirm_panel != null and is_instance_valid(_confirm_panel):
		return
	if _input_locked or _targeting or not _battle_started:
		return
	if state == null or state.finished or state.current == null or state.current.side != "ally":
		return
	if _settings_panel != null and is_instance_valid(_settings_panel):
		return
	_modal_active = true
	_modal_layer.visible = true
	_modal_layer.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_modal_layer, "modulate:a", 1.0, 0.15)


func _close_modal() -> void:
	if not _modal_active:
		return
	_modal_active = false
	_modal_layer.visible = false


func _leave_to_title() -> void:
	_modal_active = false
	_modal_layer.visible = false
	title_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if _modal_active:
		if event is InputEventKey:
			var modal_key := event as InputEventKey
			if modal_key.pressed and not modal_key.echo and modal_key.keycode == KEY_ESCAPE:
				_close_modal()
				get_viewport().set_input_as_handled()
		return
	if _help_visible:
		if event is InputEventKey:
			var help_key := event as InputEventKey
			if help_key.pressed and not help_key.echo and help_key.keycode == KEY_ESCAPE and _battle_started:
				_on_help_confirm()
				get_viewport().set_input_as_handled()
		return
	if _result_shown:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_ESCAPE:
				if _targeting:
					_cancel_targeting()
				else:
					_open_modal()
				get_viewport().set_input_as_handled()
				return
			if not _input_locked and not _targeting and state != null and not state.finished and state.current != null and state.current.side == "ally":
				if key_event.keycode >= KEY_1 and key_event.keycode <= KEY_9:
					var index := int(key_event.keycode) - int(KEY_1)
					if index >= 0 and index < _ability_buttons.size() and index < _ability_ids.size():
						var btn := _ability_buttons[index]
						if btn != null and is_instance_valid(btn) and not btn.disabled:
							_on_ability_pressed(_ability_ids[index])
							get_viewport().set_input_as_handled()
