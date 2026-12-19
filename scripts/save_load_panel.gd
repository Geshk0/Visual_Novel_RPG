class_name SaveLoadPanel
extends Control
## Оверлей сохранения/загрузки: 6 слотов со скриншотами, сценой, репликой и датой.

signal load_requested(slot: int)
signal closed

var mode: String = "load"
var save_data_provider: Callable = Callable()
var thumbnail_image: Image = null

var _title_label: Label
var _note_label: Label
var _grid: GridContainer
var _status_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 120
	_build_ui()
	_refresh_slots()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -500
	panel.offset_right = 500
	panel.offset_top = -345
	panel.offset_bottom = 345
	var sb := UITheme.box(Color(0.055, 0.07, 0.13, 0.98), UITheme.COL_GOLD_SOFT, 2, 18, Vector4(30, 20, 30, 18))
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)
	_title_label = Label.new()
	_title_label.theme_type_variation = &"HeadingLabel"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_title_label)
	_note_label = Label.new()
	_note_label.theme_type_variation = &"SmallLabel"
	_note_label.add_theme_font_size_override("font_size", 14)
	_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_note_label)
	var divider := ColorRect.new()
	divider.color = Color(0.788, 0.643, 0.361, 0.4)
	divider.custom_minimum_size = Vector2(0, 1)
	vbox.add_child(divider)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 10)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_grid)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)
	_status_label = Label.new()
	_status_label.theme_type_variation = &"SmallLabel"
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_status_label)
	var back := Button.new()
	back.theme_type_variation = &"MenuBtn"
	back.text = "Назад"
	back.custom_minimum_size = Vector2(200, 46)
	back.add_theme_font_size_override("font_size", 19)
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back.pressed.connect(_close)
	footer.add_child(back)


func _refresh_slots() -> void:
	_title_label.text = "Сохранить игру" if mode == "save" else "Загрузить игру"
	_note_label.text = "Нажмите на слот, чтобы сохранить текущий момент." if mode == "save" else "Выберите сохранение, чтобы загрузить игру."
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for slot in range(1, Game.SLOT_COUNT + 1):
		_grid.add_child(_build_slot_card(slot, Game.get_slot(slot)))


func _build_slot_card(slot: int, data: Dictionary) -> Button:
	var btn := Button.new()
	btn.theme_type_variation = &"SlotButton"
	btn.custom_minimum_size = Vector2(464, 154)
	btn.text = ""
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var occupied := not data.is_empty()
	if mode == "load" and not occupied:
		btn.disabled = true
	btn.pressed.connect(_on_slot_pressed.bind(slot))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var thumb_frame := PanelContainer.new()
	thumb_frame.custom_minimum_size = Vector2(208, 117)
	thumb_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thumb_frame.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.04, 0.08, 0.95), Color(0.788, 0.643, 0.361, 0.3), 1, 8, Vector4(0, 0, 0, 0)))
	thumb_frame.clip_contents = true
	thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(thumb_frame)
	if occupied:
		var texture := _load_thumbnail(slot)
		if texture != null:
			var rect := TextureRect.new()
			rect.texture = texture
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			thumb_frame.add_child(rect)
		else:
			thumb_frame.add_child(_centered_caption("Без кадра"))
	else:
		thumb_frame.add_child(_centered_caption("Пусто"))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	var slot_label := Label.new()
	slot_label.theme_type_variation = &"OverlineLabel"
	slot_label.add_theme_font_size_override("font_size", 12)
	slot_label.text = "СЛОТ %d" % slot
	slot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(slot_label)
	if occupied:
		var title_text := str(data.get("title", ""))
		if title_text == "":
			title_text = "Сохранение"
		var title_label := Label.new()
		title_label.theme_type_variation = &"BodyBoldLabel"
		title_label.add_theme_font_size_override("font_size", 16)
		title_label.text = title_text
		title_label.clip_text = true
		title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(title_label)
		var preview := str(data.get("preview", ""))
		var speaker := str(data.get("speaker", ""))
		if speaker != "":
			preview = "%s: %s" % [speaker, preview]
		var preview_label := Label.new()
		preview_label.theme_type_variation = &"SmallLabel"
		preview_label.add_theme_font_size_override("font_size", 13)
		preview_label.text = preview
		preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		preview_label.max_lines_visible = 3
		preview_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		preview_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(preview_label)
		var date_label := Label.new()
		date_label.theme_type_variation = &"SmallLabel"
		date_label.add_theme_font_size_override("font_size", 12)
		date_label.text = str(data.get("saved_at", ""))
		date_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(date_label)
	else:
		var empty_title := Label.new()
		empty_title.theme_type_variation = &"BodyBoldLabel"
		empty_title.add_theme_font_size_override("font_size", 16)
		empty_title.add_theme_color_override("font_color", UITheme.COL_MUTED)
		empty_title.text = "Нет сохранения"
		empty_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(empty_title)
		var empty_hint := Label.new()
		empty_hint.theme_type_variation = &"SmallLabel"
		empty_hint.add_theme_font_size_override("font_size", 13)
		empty_hint.text = "Нажмите, чтобы сохранить сюда." if mode == "save" else "Этот слот пуст."
		empty_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(empty_hint)
	return btn


func _centered_caption(text: String) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"SmallLabel"
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _load_thumbnail(slot: int) -> Texture2D:
	var path := ProjectSettings.globalize_path(Game.slot_image_path(slot))
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


func _on_slot_pressed(slot: int) -> void:
	if mode == "save":
		if not save_data_provider.is_valid():
			return
		var data: Dictionary = save_data_provider.call()
		if data.is_empty():
			_status_label.text = "Не удалось получить данные для сохранения."
			return
		var had_slot := Game.has_slot(slot)
		if not Game.save_slot(slot, data):
			_status_label.text = "Ошибка сохранения."
			return
		Game.save_slot_thumbnail(slot, thumbnail_image)
		Audio.play_sfx("click")
		_status_label.text = "Сохранено в слот %d%s." % [slot, " (перезаписано)" if had_slot else ""]
		_refresh_slots()
	elif mode == "load":
		var loaded := Game.get_slot(slot)
		if loaded.is_empty():
			return
		Audio.play_sfx("click")
		load_requested.emit(slot)


func _close() -> void:
	Audio.play_sfx("click")
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			_close()
	get_viewport().set_input_as_handled()
