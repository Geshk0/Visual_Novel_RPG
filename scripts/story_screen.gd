extends Control
## Экран визуальной новеллы: фон, портрет, реплики с печатающимся текстом,
## выборы, переходы между сценами и экран итогов введения.

signal battle_requested(battle_id: String)
signal title_requested
signal restart_requested
signal load_requested(slot: int)

const IMAGES_DIR := "res://assets/images/"

var story_data: Dictionary = {}
var battles_data: Dictionary = {}
var speakers: Dictionary = {}
var engine: StoryEngine = null

var _bg: TextureRect
var _portrait_frame: PanelContainer
var _portrait_rect: TextureRect
var _chapter_panel: PanelContainer
var _chapter_label: Label
var _name_label: RichTextLabel
var _text_label: RichTextLabel
var _continue_label: Label
var _dialogue_panel: PanelContainer
var _choices_layer: Control
var _choices_box: VBoxContainer
var _choices_prompt: Label
var _choice_buttons: Array[Button] = []
var _transition_overlay: ColorRect
var _modal_layer: Control
var _ending_layer: Control = null

var _current_bg: String = ""
var _current_portrait: String = ""
var _portrait_tween: Tween = null
var _typing_tween: Tween = null
var _is_typing: bool = false
var _choices_active: bool = false
var _ending_active: bool = false
var _modal_active: bool = false
var _transition_locked: bool = false
var _history: Array[Dictionary] = []
var _overlay_panel: SaveLoadPanel = null
var _settings_panel: SettingsPanel = null
var _confirm_panel: ConfirmPanel = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func _build_ui() -> void:
	_bg = TextureRect.new()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.07, 0.22)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.anchor_left = 1.0
	_portrait_frame.anchor_right = 1.0
	_portrait_frame.anchor_top = 1.0
	_portrait_frame.anchor_bottom = 1.0
	_portrait_frame.offset_left = -388
	_portrait_frame.offset_right = -30
	_portrait_frame.offset_top = -664
	_portrait_frame.offset_bottom = -216
	_portrait_frame.clip_contents = true
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := UITheme.box(Color(0.045, 0.055, 0.11, 1.0), UITheme.COL_GOLD_SOFT, 2, 16, Vector4(2, 2, 2, 2))
	psb.shadow_color = Color(0, 0, 0, 0.5)
	psb.shadow_size = 16
	psb.shadow_offset = Vector2(0, 6)
	_portrait_frame.add_theme_stylebox_override("panel", psb)
	_portrait_frame.visible = false
	_portrait_frame.modulate.a = 0.0
	add_child(_portrait_frame)
	_portrait_rect = TextureRect.new()
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait_shader := ShaderMaterial.new()
	portrait_shader.shader = load("res://shaders/rounded_mask.gdshader")
	portrait_shader.set_shader_parameter("rect_size", Vector2(354.0, 444.0))
	portrait_shader.set_shader_parameter("radius", 14.0)
	_portrait_rect.material = portrait_shader
	_portrait_frame.add_child(_portrait_rect)

	_chapter_panel = PanelContainer.new()
	_chapter_panel.offset_left = 28
	_chapter_panel.offset_top = 22
	_chapter_panel.offset_right = 200
	_chapter_panel.offset_bottom = 54
	_chapter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.045, 0.055, 0.11, 0.82), Color(0.788, 0.643, 0.361, 0.4), 1, 9, Vector4(14, 6, 14, 6)))
	add_child(_chapter_panel)
	_chapter_label = Label.new()
	_chapter_label.theme_type_variation = &"OverlineLabel"
	_chapter_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_panel.add_child(_chapter_label)
	_fit_chapter_panel()

	var menu_button := UITheme.make_icon_button("res://assets/icons/menu.svg", Vector2(34, 32), 18)
	menu_button.tooltip_text = "Меню (Esc)"
	menu_button.anchor_left = 1.0
	menu_button.anchor_right = 1.0
	menu_button.offset_left = -62
	menu_button.offset_right = -28
	menu_button.offset_top = 22
	menu_button.offset_bottom = 54
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	menu_button.pressed.connect(_open_modal)
	add_child(menu_button)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.0
	_dialogue_panel.anchor_right = 1.0
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_left = 36
	_dialogue_panel.offset_right = -36
	_dialogue_panel.offset_top = -210
	_dialogue_panel.offset_bottom = -20
	_dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dsb := UITheme.box(Color(0.045, 0.055, 0.11, 0.94), Color(0.788, 0.643, 0.361, 0.55), 1, 16, Vector4(0, 0, 0, 0))
	dsb.shadow_color = Color(0, 0, 0, 0.45)
	dsb.shadow_size = 14
	dsb.shadow_offset = Vector2(0, 4)
	_dialogue_panel.add_theme_stylebox_override("panel", dsb)
	add_child(_dialogue_panel)
	# Портрет рисуется поверх окна с текстом, но под вариантами выбора.
	move_child(_portrait_frame, _dialogue_panel.get_index() + 1)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialogue_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	_name_label = RichTextLabel.new()
	_name_label.bbcode_enabled = true
	_name_label.scroll_active = false
	_name_label.fit_content = false
	_name_label.custom_minimum_size = Vector2(0, 28)
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.focus_mode = Control.FOCUS_NONE
	_name_label.add_theme_font_size_override("normal_font_size", 21)
	_name_label.add_theme_font_size_override("bold_font_size", 21)
	_name_label.add_theme_font_size_override("italics_font_size", 21)
	_name_label.add_theme_constant_override("line_separation", 0)
	vbox.add_child(_name_label)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.scroll_active = false
	_text_label.fit_content = false
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_label.focus_mode = Control.FOCUS_NONE
	_text_label.add_theme_font_size_override("normal_font_size", 21)
	_text_label.add_theme_font_size_override("italics_font_size", 21)
	_text_label.add_theme_font_size_override("bold_font_size", 21)
	_text_label.add_theme_constant_override("line_separation", 4)
	vbox.add_child(_text_label)

	var bottom_row := HBoxContainer.new()
	bottom_row.custom_minimum_size = Vector2(0, 14)
	bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(bottom_row)
	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_child(bottom_spacer)
	_continue_label = Label.new()
	_continue_label.text = "▼"
	_continue_label.add_theme_font_size_override("font_size", 14)
	_continue_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_continue_label.visible = false
	_continue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_child(_continue_label)

	_choices_layer = Control.new()
	_choices_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_choices_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices_layer.visible = false
	add_child(_choices_layer)
	var choices_vbox := VBoxContainer.new()
	choices_vbox.anchor_left = 0.5
	choices_vbox.anchor_right = 0.5
	choices_vbox.anchor_top = 1.0
	choices_vbox.anchor_bottom = 1.0
	choices_vbox.offset_left = -392
	choices_vbox.offset_right = 392
	choices_vbox.offset_top = -630
	choices_vbox.offset_bottom = -262
	choices_vbox.alignment = BoxContainer.ALIGNMENT_END
	choices_vbox.add_theme_constant_override("separation", 10)
	choices_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices_layer.add_child(choices_vbox)
	_choices_prompt = Label.new()
	_choices_prompt.theme_type_variation = &"PromptLabel"
	_choices_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_choices_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_choices_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_choices_prompt.add_theme_constant_override("shadow_offset_x", 0)
	_choices_prompt.add_theme_constant_override("shadow_offset_y", 2)
	_choices_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choices_vbox.add_child(_choices_prompt)
	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 8)
	_choices_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choices_vbox.add_child(_choices_box)

	_transition_overlay = ColorRect.new()
	_transition_overlay.color = Color(0.02, 0.025, 0.05, 0.0)
	_transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_overlay.z_index = 50
	add_child(_transition_overlay)

	_build_modal()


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
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -250
	panel.offset_bottom = 250
	var sb := UITheme.box(Color(0.055, 0.07, 0.13, 0.98), UITheme.COL_GOLD_SOFT, 2, 18, Vector4(34, 24, 34, 22))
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
	title.text = "Меню игры"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var note := Label.new()
	note.theme_type_variation = &"SmallLabel"
	note.text = "Автосохранения нет: не забудьте сохраниться перед выходом."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(note)
	vbox.add_child(_make_menu_button("Продолжить", _close_modal))
	vbox.add_child(_make_menu_button("Сохранить игру", _open_save_panel))
	vbox.add_child(_make_menu_button("Загрузить игру", _open_load_panel))
	vbox.add_child(_make_menu_button("Настройки", _open_settings_panel))
	vbox.add_child(_make_menu_button("В главное меню", _ask_leave_to_menu))


func _make_menu_button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.theme_type_variation = &"MenuBtn"
	btn.text = text
	btn.custom_minimum_size = Vector2(360, 46)
	btn.add_theme_font_size_override("font_size", 19)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(callback)
	return btn


func begin(p_story_data: Dictionary, p_battles_data: Dictionary, node_id: String, p_line_index: int = 0) -> void:
	story_data = p_story_data
	battles_data = p_battles_data
	speakers = story_data.get("speakers", {})
	engine = StoryEngine.new(story_data, Game.flags)
	engine.start(node_id, p_line_index)
	var node := engine.current_node()
	_update_chapter_title(str(node.get("title", "")))
	_set_background_instant(str(node.get("background", "")))
	_apply_node_music(node)
	_hide_portrait_instant()
	_show_current_line()


func _update_chapter_title(title: String) -> void:
	_chapter_label.text = title
	call_deferred("_fit_chapter_panel")


func _fit_chapter_panel() -> void:
	if _chapter_panel != null:
		_chapter_panel.reset_size()


func _set_background_instant(tex_name: String) -> void:
	_current_bg = tex_name
	if tex_name == "":
		_bg.texture = null
		return
	var path := IMAGES_DIR + tex_name + ".jpg"
	if ResourceLoader.exists(path):
		_bg.texture = load(path)
	else:
		push_warning("Фон не найден: %s" % path)
		_bg.texture = null


func _hide_portrait_instant() -> void:
	if _portrait_tween != null and _portrait_tween.is_valid():
		_portrait_tween.kill()
	_current_portrait = ""
	_portrait_rect.texture = null
	_portrait_frame.visible = false
	_portrait_frame.modulate.a = 0.0


func _show_portrait(portrait_name: String) -> void:
	if _current_portrait == portrait_name and _portrait_frame.visible:
		return
	var path := IMAGES_DIR + portrait_name + ".jpg"
	if not ResourceLoader.exists(path):
		_hide_portrait()
		return
	_current_portrait = portrait_name
	_portrait_rect.texture = load(path)
	if _portrait_tween != null and _portrait_tween.is_valid():
		_portrait_tween.kill()
	if not _portrait_frame.visible:
		_portrait_frame.modulate.a = 0.0
		_portrait_frame.visible = true
	_portrait_tween = create_tween()
	_portrait_tween.tween_property(_portrait_frame, "modulate:a", 1.0, 0.22)


func _hide_portrait() -> void:
	if _current_portrait == "" and not _portrait_frame.visible:
		return
	_current_portrait = ""
	if _portrait_tween != null and _portrait_tween.is_valid():
		_portrait_tween.kill()
	_portrait_tween = create_tween()
	_portrait_tween.tween_property(_portrait_frame, "modulate:a", 0.0, 0.18)
	_portrait_tween.tween_callback(func(): _portrait_frame.visible = false)


func _show_current_line() -> void:
	if _transition_locked or engine == null:
		return
	var line := engine.current_line()
	if line.is_empty():
		_handle_node_end()
		return
	_hide_choices()
	_display_line(line)


func _display_line(line: Dictionary, instant: bool = false) -> void:
	var speaker := str(line.get("speaker", ""))
	var style := str(line.get("style", "normal"))
	var info: Dictionary = speakers.get(speaker, {})
	var text := str(line.get("text", ""))
	if speaker != "":
		if style == "thought":
			_name_label.text = "[i][color=#9aa7bd]Мысли: %s[/color][/i]" % speaker
		else:
			var speaker_color := str(info.get("color", "#e2b95f"))
			var title_text := str(info.get("title", ""))
			var name_bb := "[color=%s][b]%s[/b][/color]" % [speaker_color, speaker]
			if title_text != "":
				name_bb += "  [color=#a9a394][font_size=15]· %s[/font_size][/color]" % title_text
			_name_label.text = name_bb
		var portrait_name := str(info.get("portrait", ""))
		if portrait_name == "":
			_hide_portrait()
		else:
			_show_portrait(portrait_name)
	else:
		_name_label.text = ""
		_hide_portrait()

	var formatted := ""
	match style:
		"narration":
			formatted = "[i][color=#ded9cc]%s[/color][/i]" % text
		"thought":
			formatted = "[i][color=#d6d0c2](%s)[/color][/i]" % text
		"letter":
			formatted = "[i][color=#d9c9ef]%s[/color][/i]" % text
		_:
			formatted = text
	if _typing_tween != null and _typing_tween.is_valid():
		_typing_tween.kill()
	_continue_label.visible = false
	if instant:
		_text_label.text = formatted
		_text_label.visible_ratio = 1.0
		_is_typing = false
		return
	_text_label.text = formatted
	_text_label.visible_ratio = 0.0
	_is_typing = true
	var duration: float = clampf(float(text.length()) * 0.016 / maxf(0.4, Settings.text_speed), 0.2, 3.5)
	_typing_tween = create_tween()
	_typing_tween.tween_property(_text_label, "visible_ratio", 1.0, duration).set_trans(Tween.TRANS_LINEAR)
	_typing_tween.finished.connect(_finish_typing)


func _finish_typing() -> void:
	if _typing_tween != null and _typing_tween.is_valid():
		_typing_tween.kill()
	if not _is_typing:
		return
	_is_typing = false
	_text_label.visible_ratio = 1.0
	if not _choices_active and not _ending_active:
		_continue_label.visible = true


func _advance_input() -> void:
	if _is_typing:
		if _typing_tween != null and _typing_tween.is_valid():
			_typing_tween.kill()
		_finish_typing()
		return
	if _transition_locked or _choices_active or _ending_active or _modal_active or engine == null:
		return
	if not engine.current_line().is_empty():
		_push_history(engine.current_node_id, engine.line_index)
	engine.advance()
	_show_current_line()


func _push_history(node_id: String, p_line_index: int) -> void:
	if node_id == "" or p_line_index < 0:
		return
	_history.append({
		"node_id": node_id,
		"line_index": p_line_index,
		"flags": Game.flags.duplicate(true),
	})


func _go_back() -> void:
	if _transition_locked or _ending_active or _modal_active or _is_typing or engine == null:
		return
	if _history.is_empty():
		return
	var snapshot: Dictionary = _history.pop_back()
	var saved_flags = snapshot.get("flags", {})
	if typeof(saved_flags) == TYPE_DICTIONARY:
		Game.restore_flags(saved_flags)
	_hide_choices()
	_continue_label.visible = false
	if _typing_tween != null and _typing_tween.is_valid():
		_typing_tween.kill()
	_is_typing = false
	var node_id := str(snapshot.get("node_id", ""))
	var p_line_index := int(snapshot.get("line_index", 0))
	var node: Dictionary = story_data.get("nodes", {}).get(node_id, {})
	if node.is_empty():
		return
	var new_bg := str(node.get("background", ""))
	var new_title := str(node.get("title", ""))
	var needs_fade := new_bg != _current_bg or new_title != _chapter_label.text
	_transition_locked = true
	if needs_fade:
		await _fade_cover(1.0, 0.15)
	engine.start(node_id, p_line_index)
	_update_chapter_title(new_title)
	_apply_node_music(node)
	if new_bg != _current_bg:
		_set_background_instant(new_bg)
	if needs_fade:
		await _fade_cover(0.0, 0.2)
	_transition_locked = false
	var line := engine.current_line()
	if line.is_empty():
		_show_current_line()
		return
	_display_line(line, true)
	_continue_label.visible = true


func _handle_node_end() -> void:
	_continue_label.visible = false
	var outcome := engine.after_lines()
	match str(outcome.get("type", "end")):
		"choices":
			_show_choices()
		"battle":
			_transition_locked = true
			battle_requested.emit(str(outcome.get("id", "")))
		"node":
			_transition_to(str(outcome.get("id", "")))
		_:
			_show_ending(outcome.get("info", {}))


func _fade_cover(target_alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(_transition_overlay, "color:a", target_alpha, duration)
	await tween.finished


func _transition_to(node_id: String) -> void:
	if _transition_locked:
		return
	_transition_locked = true
	_continue_label.visible = false
	_hide_choices()
	_is_typing = false
	if _typing_tween != null and _typing_tween.is_valid():
		_typing_tween.kill()
	await _fade_cover(1.0, 0.2)
	engine.start(node_id, 0)
	var node := engine.current_node()
	_update_chapter_title(str(node.get("title", "")))
	_apply_node_music(node)
	var bg := str(node.get("background", ""))
	if bg != _current_bg:
		_set_background_instant(bg)
	_hide_portrait()
	await _fade_cover(0.0, 0.25)
	_transition_locked = false
	_show_current_line()


func _show_choices() -> void:
	if _choices_active:
		return
	_choices_active = true
	_continue_label.visible = false
	var node_lines := engine.lines()
	if not node_lines.is_empty():
		_display_line(engine.get_line(node_lines.size() - 1), true)
	var options := engine.choices()
	_choices_prompt.text = str(engine.choices_data().get("prompt", ""))
	for child in _choices_box.get_children():
		_choices_box.remove_child(child)
		child.queue_free()
	_choice_buttons.clear()
	for i in options.size():
		var option: Dictionary = options[i]
		var btn := Button.new()
		btn.theme_type_variation = &"ChoiceButton"
		btn.text = "%d.  %s" % [i + 1, str(option.get("text", ""))]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, 54)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(_on_choice_selected.bind(i))
		_choices_box.add_child(btn)
		_choice_buttons.append(btn)
	_choices_layer.visible = true
	_choices_layer.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_choices_layer, "modulate:a", 1.0, 0.25)


func _hide_choices() -> void:
	if not _choices_active and not _choices_layer.visible:
		return
	_choices_active = false
	_choices_layer.visible = false


func _on_choice_selected(index: int) -> void:
	if not _choices_active or _transition_locked:
		return
	_choices_active = false
	_choices_layer.visible = false
	var node_lines := engine.lines()
	if not node_lines.is_empty():
		_push_history(engine.current_node_id, node_lines.size() - 1)
	var next_id := engine.choose(index)
	if next_id == "":
		_handle_node_end()
		return
	_transition_to(next_id)


func _show_ending(info: Dictionary) -> void:
	if _ending_active:
		return
	_ending_active = true
	_continue_label.visible = false
	_hide_choices()
	_ending_layer = Control.new()
	_ending_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_ending_layer.z_index = 60
	_ending_layer.modulate.a = 0.0
	add_child(_ending_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ending_layer.add_child(dim)
	var won := bool(Game.get_flag("ambush_won", false))
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -410
	panel.offset_right = 410
	panel.offset_top = -250
	panel.offset_bottom = 250
	var border_color := UITheme.COL_GOLD_SOFT if won else Color(0.78, 0.42, 0.42, 0.8)
	var sb := UITheme.box(Color(0.055, 0.07, 0.13, 0.98), border_color, 1, 18, Vector4(40, 28, 40, 24))
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", sb)
	_ending_layer.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var overline := Label.new()
	overline.theme_type_variation = &"OverlineLabel"
	overline.text = "ИТОГИ ВВЕДЕНИЯ"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(overline)
	var title := Label.new()
	title.theme_type_variation = &"EndTitleLabel"
	title.text = str(info.get("title", "Конец введения"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var subtitle := Label.new()
	subtitle.theme_type_variation = &"EndSubtitleLabel"
	subtitle.text = str(info.get("subtitle", ""))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", UITheme.COL_GOLD if won else Color(0.9, 0.62, 0.58))
	vbox.add_child(subtitle)
	var divider := ColorRect.new()
	divider.color = Color(0.788, 0.643, 0.361, 0.4)
	divider.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(divider)
	var summary_title := Label.new()
	summary_title.theme_type_variation = &"SubheadingLabel"
	summary_title.text = "Что изменилось в истории"
	summary_title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(summary_title)

	var summary_lines: Array[String] = []
	if Game.flags.has("aurora_warm"):
		if bool(Game.get_flag("aurora_warm")):
			summary_lines.append("• Аврора: вы тепло попрощались со служанкой.")
		else:
			summary_lines.append("• Аврора: вы попросили оставить вас.")
	if bool(Game.get_flag("ambush_won", false)):
		summary_lines.append("• Бой в засаде: победа. Обоз и припасы сохранены.")
	else:
		summary_lines.append("• Бой в засаде: поражение. Обоз потерян, граф ранен.")
	if bool(Game.get_flag("supplies_lost", false)):
		summary_lines.append("• В крепости вас встретят настороженно: доверие командующего подорвано.")
	else:
		summary_lines.append("• В крепости вас встретят как победителя: командующий доволен.")
	for line_text in summary_lines:
		var line_label := Label.new()
		line_label.theme_type_variation = &"BodyLabel"
		line_label.text = line_text
		line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(line_label)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(gap)
	var closing := Label.new()
	closing.theme_type_variation = &"SubtitleLabel"
	closing.text = str(info.get("closing", "Продолжение следует…"))
	closing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(closing)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	vbox.add_child(buttons)
	var to_title := Button.new()
	to_title.theme_type_variation = &"MenuBtn"
	to_title.text = "В главное меню"
	to_title.custom_minimum_size = Vector2(260, 52)
	to_title.add_theme_font_size_override("font_size", 19)
	to_title.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	to_title.pressed.connect(func(): title_requested.emit())
	buttons.add_child(to_title)
	var restart := Button.new()
	restart.theme_type_variation = &"MenuBtn"
	restart.text = "Пройти заново"
	restart.custom_minimum_size = Vector2(260, 52)
	restart.add_theme_font_size_override("font_size", 19)
	restart.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	restart.pressed.connect(func(): restart_requested.emit())
	buttons.add_child(restart)

	var tween := create_tween()
	tween.tween_property(_ending_layer, "modulate:a", 1.0, 0.5)
	to_title.call_deferred("grab_focus")


func _apply_node_music(node: Dictionary) -> void:
	var track := str(node.get("music", ""))
	if track != "":
		Audio.play_music(track)


func _make_save_data() -> Dictionary:
	if engine == null:
		return {}
	var node := engine.current_node()
	var line := engine.current_line()
	var preview := ""
	var speaker := ""
	if not line.is_empty():
		speaker = str(line.get("speaker", ""))
		preview = str(line.get("text", ""))
	elif engine.at_choices():
		preview = str(engine.choices_data().get("prompt", ""))
	if preview.length() > 150:
		preview = preview.substr(0, 149) + "…"
	return {
		"node_id": engine.current_node_id,
		"line_index": engine.line_index,
		"title": str(node.get("title", "")),
		"speaker": speaker,
		"preview": preview,
	}


func _open_save_panel() -> void:
	if _transition_locked or engine == null or _ending_active:
		return
	_close_modal()
	await RenderingServer.frame_post_draw
	var image: Image = null
	var viewport := get_viewport()
	if viewport != null and viewport.get_texture() != null:
		image = viewport.get_texture().get_image()
	_open_save_load_panel("save", image)


func _open_load_panel() -> void:
	if _transition_locked:
		return
	_close_modal()
	_open_save_load_panel("load", null)


func _open_save_load_panel(panel_mode: String, image: Image) -> void:
	if _overlay_panel != null and is_instance_valid(_overlay_panel):
		return
	Audio.play_sfx("click")
	var panel := SaveLoadPanel.new()
	panel.mode = panel_mode
	panel.thumbnail_image = image
	panel.save_data_provider = Callable(self, "_make_save_data")
	panel.load_requested.connect(_on_load_slot_requested)
	panel.closed.connect(_close_overlay_panel)
	_overlay_panel = panel
	add_child(panel)


func _close_overlay_panel() -> void:
	if _overlay_panel != null and is_instance_valid(_overlay_panel):
		_overlay_panel.queue_free()
	_overlay_panel = null


func _on_load_slot_requested(slot: int) -> void:
	_close_overlay_panel()
	load_requested.emit(slot)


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


func _ask_leave_to_menu() -> void:
	if _confirm_panel != null and is_instance_valid(_confirm_panel):
		return
	Audio.play_sfx("click")
	var panel := ConfirmPanel.new()
	panel.title_text = "Выйти в главное меню?"
	panel.message_text = "Несохранённый прогресс будет потерян. Сохранить игру можно в меню паузы."
	panel.confirm_text = "Выйти без сохранения"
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
	if _modal_active or _ending_active or _transition_locked:
		return
	if _confirm_panel != null and is_instance_valid(_confirm_panel):
		return
	if _overlay_panel != null and is_instance_valid(_overlay_panel):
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


func _process(_delta: float) -> void:
	if _continue_label.visible:
		_continue_label.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 170.0)


func _unhandled_input(event: InputEvent) -> void:
	if _modal_active:
		if event is InputEventKey:
			var modal_key := event as InputEventKey
			if modal_key.pressed and not modal_key.echo and modal_key.keycode == KEY_ESCAPE:
				_close_modal()
				get_viewport().set_input_as_handled()
		return
	if _ending_active:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			if key_event.keycode == KEY_ESCAPE:
				_open_modal()
				get_viewport().set_input_as_handled()
				return
			if _choices_active:
				var index := -1
				if key_event.keycode >= KEY_1 and key_event.keycode <= KEY_9:
					index = int(key_event.keycode) - int(KEY_1)
				if index >= 0 and index < _choice_buttons.size():
					_on_choice_selected(index)
					get_viewport().set_input_as_handled()
				return
			if key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
				_advance_input()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if not mouse_event.pressed:
			return
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if _choices_active:
				return
			_advance_input()
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if _choices_active:
				return
			_advance_input()
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP or mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			if _is_typing:
				_finish_typing()
			else:
				_go_back()
