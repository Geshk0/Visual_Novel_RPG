class_name SettingsPanel
extends Control
## Оверлей настроек: громкость музыки и звуков, скорость текста, полный экран, обучение.

signal closed

var _music_slider: HSlider
var _sfx_slider: HSlider
var _speed_slider: HSlider
var _music_value: Label
var _sfx_value: Label
var _speed_value: Label
var _fullscreen_button: Button
var _tutorial_button: Button
var _syncing: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 130
	_build_ui()
	_refresh_from_settings()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.84)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -380
	panel.offset_right = 380
	panel.offset_top = -280
	panel.offset_bottom = 280
	var sb := UITheme.box(Color(0.055, 0.07, 0.13, 0.98), UITheme.COL_GOLD_SOFT, 2, 18, Vector4(36, 22, 36, 22))
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	var overline := Label.new()
	overline.theme_type_variation = &"OverlineLabel"
	overline.text = "НАСТРОЙКИ"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(overline)
	var title := Label.new()
	title.theme_type_variation = &"HeadingLabel"
	title.text = "Настройки игры"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var divider := ColorRect.new()
	divider.color = Color(0.788, 0.643, 0.361, 0.4)
	divider.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(divider)

	_music_slider = _add_slider_row(vbox, "Громкость музыки", 0.0, 100.0, 1.0, &"music")
	_sfx_slider = _add_slider_row(vbox, "Громкость звуков", 0.0, 100.0, 1.0, &"sfx")
	_speed_slider = _add_slider_row(vbox, "Скорость текста", 0.5, 2.0, 0.25, &"speed")
	_music_slider.value_changed.connect(_on_slider_changed.bind(_music_slider))
	_sfx_slider.value_changed.connect(_on_slider_changed.bind(_sfx_slider))
	_speed_slider.value_changed.connect(_on_slider_changed.bind(_speed_slider))
	_sfx_slider.drag_ended.connect(_on_sfx_drag_ended)

	_fullscreen_button = _add_toggle_row(vbox, "Полноэкранный режим")
	_fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	_tutorial_button = _add_toggle_row(vbox, "Показывать обучение перед боем")
	_tutorial_button.pressed.connect(_on_tutorial_pressed)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	vbox.add_child(buttons)
	var reset_button := Button.new()
	reset_button.theme_type_variation = &"SmallButton"
	reset_button.text = "Сбросить настройки"
	reset_button.custom_minimum_size = Vector2(220, 46)
	reset_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reset_button.pressed.connect(_on_reset_pressed)
	buttons.add_child(reset_button)
	var close_button := Button.new()
	close_button.theme_type_variation = &"MenuBtn"
	close_button.text = "Закрыть"
	close_button.custom_minimum_size = Vector2(220, 46)
	close_button.add_theme_font_size_override("font_size", 19)
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.pressed.connect(_close)
	buttons.add_child(close_button)


func _add_slider_row(parent: VBoxContainer, title: String, min_value: float, max_value: float, step: float, key: StringName) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var label := Label.new()
	label.theme_type_variation = &"BodyLabel"
	label.text = title
	label.custom_minimum_size = Vector2(270, 0)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 30)
	slider.focus_mode = Control.FOCUS_NONE
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_child(slider)
	var value_label := Label.new()
	value_label.theme_type_variation = &"SmallLabel"
	value_label.custom_minimum_size = Vector2(100, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	match key:
		&"music":
			_music_value = value_label
		&"sfx":
			_sfx_value = value_label
		_:
			_speed_value = value_label
	return slider


func _add_toggle_row(parent: VBoxContainer, title: String) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var label := Label.new()
	label.theme_type_variation = &"BodyLabel"
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button := Button.new()
	button.theme_type_variation = &"SmallButton"
	button.custom_minimum_size = Vector2(120, 36)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_child(button)
	return button


func _on_slider_changed(value: float, slider: HSlider) -> void:
	if _syncing:
		return
	if slider == _music_slider:
		Settings.set_music_volume(value / 100.0)
		_music_value.text = "%d%%" % int(round(value))
	elif slider == _sfx_slider:
		Settings.set_sfx_volume(value / 100.0)
		_sfx_value.text = "%d%%" % int(round(value))
	elif slider == _speed_slider:
		Settings.set_text_speed(value)
		_speed_value.text = _speed_text(value)


func _speed_text(value: float) -> String:
	if value <= 0.75:
		return "Медленно"
	if value <= 1.0:
		return "Обычно"
	if value <= 1.5:
		return "Быстро"
	return "Очень быстро"


func _refresh_from_settings() -> void:
	_syncing = true
	_music_slider.value = Settings.music_volume * 100.0
	_music_value.text = "%d%%" % int(round(Settings.music_volume * 100.0))
	_sfx_slider.value = Settings.sfx_volume * 100.0
	_sfx_value.text = "%d%%" % int(round(Settings.sfx_volume * 100.0))
	_speed_slider.value = Settings.text_speed
	_speed_value.text = _speed_text(Settings.text_speed)
	_fullscreen_button.text = "Вкл" if Settings.fullscreen else "Выкл"
	_tutorial_button.text = "Вкл" if Settings.show_tutorial else "Выкл"
	_syncing = false


func _on_fullscreen_pressed() -> void:
	Audio.play_sfx("click")
	Settings.set_fullscreen(not Settings.fullscreen)
	_refresh_from_settings()


func _on_tutorial_pressed() -> void:
	Audio.play_sfx("click")
	Settings.set_show_tutorial(not Settings.show_tutorial)
	_refresh_from_settings()


func _on_reset_pressed() -> void:
	Audio.play_sfx("click")
	Settings.reset_defaults()
	_refresh_from_settings()


func _on_sfx_drag_ended(_value_changed: bool) -> void:
	Audio.play_sfx("click")


func _close() -> void:
	Audio.play_sfx("click")
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			_close()
	get_viewport().set_input_as_handled()
