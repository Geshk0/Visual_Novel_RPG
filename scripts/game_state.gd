extends Node
## Сюжетные флаги и слотовые сохранения в духе классических визуальных новелл.
## Автосохранения нет: игрок сохраняется вручную в один из слотов.

signal flags_changed

const SAVES_DIR := "user://saves"
const SLOT_COUNT := 6

var flags: Dictionary = {}


func start_new() -> void:
	flags = {}
	flags_changed.emit()


func set_flag(flag_name: String, value) -> void:
	flags[flag_name] = value
	flags_changed.emit()


func set_flags(values: Dictionary) -> void:
	for key in values.keys():
		flags[key] = values[key]
	flags_changed.emit()


func get_flag(flag_name: String, default_value = null):
	return flags.get(flag_name, default_value)


func restore_flags(values: Dictionary) -> void:
	flags.clear()
	if typeof(values) == TYPE_DICTIONARY:
		for key in values.keys():
			flags[key] = values[key]
	flags_changed.emit()


func _ensure_saves_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVES_DIR):
		DirAccess.make_dir_recursive_absolute(SAVES_DIR)


func is_valid_slot(slot: int) -> bool:
	return slot >= 1 and slot <= SLOT_COUNT


func slot_data_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVES_DIR, slot]


func slot_image_path(slot: int) -> String:
	return "%s/slot_%d.jpg" % [SAVES_DIR, slot]


func has_slot(slot: int) -> bool:
	return is_valid_slot(slot) and FileAccess.file_exists(slot_data_path(slot))


func get_slot(slot: int) -> Dictionary:
	if not has_slot(slot):
		return {}
	var text := FileAccess.get_file_as_string(slot_data_path(slot))
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	if not parsed.has("node_id") or not parsed.has("line_index") or not parsed.has("flags"):
		return {}
	return parsed


func has_any_slot() -> bool:
	for slot in range(1, SLOT_COUNT + 1):
		if has_slot(slot):
			return true
	return false


func save_slot(slot: int, data: Dictionary) -> bool:
	if not is_valid_slot(slot):
		return false
	_ensure_saves_dir()
	var payload := data.duplicate(true)
	payload["flags"] = flags.duplicate(true)
	var now := Time.get_datetime_dict_from_system()
	payload["saved_at"] = "%02d.%02d.%04d %02d:%02d" % [now.day, now.month, now.year, now.hour, now.minute]
	var file := FileAccess.open(slot_data_path(slot), FileAccess.WRITE)
	if file == null:
		push_warning("Не удалось сохранить слот %d: %s" % [slot, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


func save_slot_thumbnail(slot: int, image: Image) -> void:
	if not is_valid_slot(slot) or image == null or image.is_empty():
		return
	_ensure_saves_dir()
	var copy: Image = image.duplicate()
	var w := copy.get_width()
	var h := copy.get_height()
	if w <= 0 or h <= 0:
		return
	var target_ratio := 16.0 / 9.0
	var ratio := float(w) / float(h)
	if ratio > target_ratio:
		var new_w := int(round(float(h) * target_ratio))
		copy = copy.get_region(Rect2i((w - new_w) / 2, 0, new_w, h))
	else:
		var new_h := int(round(float(w) / target_ratio))
		copy = copy.get_region(Rect2i(0, (h - new_h) / 2, w, new_h))
	copy.resize(384, 216, Image.INTERPOLATE_BILINEAR)
	copy.save_jpg(slot_image_path(slot), 0.85)


func delete_slot(slot: int) -> void:
	if not is_valid_slot(slot):
		return
	for path in [slot_data_path(slot), slot_image_path(slot)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func clear_all_slots() -> void:
	for slot in range(1, SLOT_COUNT + 1):
		delete_slot(slot)
