extends Control
## Титульный экран: арт, название, меню (новая игра, загрузка, настройки, выход).

signal new_game_requested
signal load_game_requested(slot: int)
signal quit_requested

var _new_button: Button
var _load_button: Button
var _settings_button: Button
var _load_panel: SaveLoadPanel = null
var _settings_panel: SettingsPanel = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_build_ui()
	Audio.play_music("title")


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/images/bg_title.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.pivot_offset = Vector2(640, 360)
	var zoom_tween := create_tween().set_loops()
	zoom_tween.tween_property(bg, "scale", Vector2(1.045, 1.045), 20.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom_tween.tween_property(bg, "scale", Vector2(1.0, 1.0), 20.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.07, 0.25)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.025, 0.035, 0.08, 0.94))
	gradient.set_color(1, Color(0.025, 0.035, 0.08, 0.0))
	var gradient_tex := GradientTexture2D.new()
	gradient_tex.gradient = gradient
	gradient_tex.width = 860
	gradient_tex.height = 720
	gradient_tex.fill_from = Vector2(0, 0.5)
	gradient_tex.fill_to = Vector2(1, 0.5)
	var left_shade := TextureRect.new()
	left_shade.texture = gradient_tex
	left_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_shade.stretch_mode = TextureRect.STRETCH_SCALE
	left_shade.anchor_left = 0.0
	left_shade.anchor_top = 0.0
	left_shade.anchor_right = 0.0
	left_shade.anchor_bottom = 1.0
	left_shade.offset_left = 0
	left_shade.offset_top = 0
	left_shade.offset_right = 860
	left_shade.offset_bottom = 0
	left_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_shade)

	var content := VBoxContainer.new()
	content.anchor_left = 0.0
	content.anchor_top = 0.0
	content.offset_left = 84
	content.offset_top = 84
	content.offset_right = 740
	content.offset_bottom = 690
	content.add_theme_constant_override("separation", 10)
	add_child(content)

	var overline := Label.new()
	overline.theme_type_variation = &"OverlineLabel"
	overline.text = "ВИЗУАЛЬНАЯ НОВЕЛЛА  ·  ПОШАГОВАЯ БОЕВАЯ СИСТЕМА"
	content.add_child(overline)

	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.text = "РАВНОВЕСИЕ"
	title.add_theme_font_size_override("font_size", 78)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	content.add_child(title)

	var subtitle := Label.new()
	subtitle.theme_type_variation = &"SubtitleLabel"
	subtitle.text = "Мир на грани. Исход боя — тоже выбор."
	content.add_child(subtitle)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	content.add_child(gap)

	var divider := ColorRect.new()
	divider.color = Color(0.886, 0.725, 0.373, 0.75)
	divider.custom_minimum_size = Vector2(140, 2)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(divider)

	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(menu)

	_new_button = _make_button("Новая игра")
	_new_button.pressed.connect(_on_new_pressed)
	menu.add_child(_new_button)

	_load_button = _make_button("Загрузить")
	var has_saves := Game.has_any_slot()
	_load_button.disabled = not has_saves
	_load_button.tooltip_text = "Открыть сохранения" if has_saves else "Сохранений пока нет"
	if has_saves:
		_load_button.pressed.connect(_open_load_panel)
	menu.add_child(_load_button)

	_settings_button = _make_button("Настройки")
	_settings_button.pressed.connect(_open_settings_panel)
	menu.add_child(_settings_button)

	var quit_button := _make_button("Выход")
	quit_button.pressed.connect(func(): quit_requested.emit())
	menu.add_child(quit_button)

	var footer := HBoxContainer.new()
	footer.anchor_left = 0.0
	footer.anchor_right = 1.0
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_left = 30
	footer.offset_right = -30
	footer.offset_top = -46
	footer.offset_bottom = -18
	add_child(footer)
	var left := Label.new()
	left.theme_type_variation = &"SmallLabel"
	left.text = "Godot 4.8 · v0.3"
	footer.add_child(left)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var right := Label.new()
	right.theme_type_variation = &"SmallLabel"
	right.text = "«Равновесие»"
	footer.add_child(right)

	call_deferred("_focus_default")


func _make_button(text: String) -> Button:
	var btn := Button.new()
	btn.theme_type_variation = &"MenuBtn"
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(340, 54)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return btn


func _focus_default() -> void:
	if _new_button != null:
		_new_button.grab_focus()


func _on_new_pressed() -> void:
	Audio.play_sfx("click")
	new_game_requested.emit()


func _open_load_panel() -> void:
	if _load_panel != null and is_instance_valid(_load_panel):
		return
	Audio.play_sfx("click")
	_load_panel = SaveLoadPanel.new()
	_load_panel.mode = "load"
	_load_panel.load_requested.connect(_on_load_slot_selected)
	_load_panel.closed.connect(_close_load_panel)
	add_child(_load_panel)


func _close_load_panel() -> void:
	if _load_panel != null and is_instance_valid(_load_panel):
		_load_panel.queue_free()
	_load_panel = null


func _on_load_slot_selected(slot: int) -> void:
	load_game_requested.emit(slot)


func _open_settings_panel() -> void:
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
