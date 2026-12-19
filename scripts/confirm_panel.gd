class_name ConfirmPanel
extends Control
## Подтверждение опасного действия (например, выход в главное меню без сохранения).

signal confirmed
signal cancelled

var title_text: String = "Выйти в главное меню?"
var message_text: String = "Несохранённый прогресс будет потерян."
var confirm_text: String = "Выйти"
var cancel_text: String = "Остаться"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 140
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -370
	panel.offset_right = 370
	panel.offset_top = -175
	panel.offset_bottom = 175
	var sb := UITheme.box(Color(0.055, 0.07, 0.13, 0.99), UITheme.COL_GOLD_SOFT, 2, 18, Vector4(36, 22, 36, 22))
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 26
	sb.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)
	var overline := Label.new()
	overline.theme_type_variation = &"OverlineLabel"
	overline.text = "ПОДТВЕРЖДЕНИЕ"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(overline)
	var title := Label.new()
	title.theme_type_variation = &"HeadingLabel"
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(title)
	var message := Label.new()
	message.theme_type_variation = &"BodyLabel"
	message.text = message_text
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(message)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vbox.add_child(row)
	var cancel := Button.new()
	cancel.theme_type_variation = &"MenuBtn"
	cancel.text = cancel_text
	cancel.custom_minimum_size = Vector2(240, 48)
	cancel.add_theme_font_size_override("font_size", 19)
	cancel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cancel.pressed.connect(_on_cancel)
	row.add_child(cancel)
	var confirm := Button.new()
	confirm.theme_type_variation = &"MenuBtn"
	confirm.text = confirm_text
	confirm.custom_minimum_size = Vector2(300, 48)
	confirm.add_theme_font_size_override("font_size", 19)
	confirm.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	confirm.pressed.connect(_on_confirm)
	row.add_child(confirm)
	cancel.call_deferred("grab_focus")


func _on_cancel() -> void:
	Audio.play_sfx("click")
	cancelled.emit()


func _on_confirm() -> void:
	Audio.play_sfx("click")
	confirmed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			_on_cancel()
	get_viewport().set_input_as_handled()
