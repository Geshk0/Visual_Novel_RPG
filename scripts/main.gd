extends Control
## Корневой узел игры: загрузка данных, переключение экранов с затемнением,
## применение исхода боя к сюжетным флагам, сохранение и продолжение.

const STORY_PATH := "res://data/story.json"
const BATTLES_PATH := "res://data/battles.json"
const UNITS_PATH := "res://data/units.json"
const ABILITIES_PATH := "res://data/abilities.json"

const TITLE_SCENE := preload("res://scenes/title_screen.tscn")
const STORY_SCENE := preload("res://scenes/story_screen.tscn")
const BATTLE_SCENE := preload("res://scenes/battle_screen.tscn")

var story_data: Dictionary = {}
var battles_data: Dictionary = {}
var units_data: Dictionary = {}
var abilities_data: Dictionary = {}

var current_screen: Control = null
var fade_layer: ColorRect
var transitioning: bool = false
var pending_battle_id: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.build()
	_load_data()
	_build_fade_layer()
	_show_title(true)


func _load_data() -> void:
	story_data = _load_json(STORY_PATH)
	battles_data = _load_json(BATTLES_PATH)
	units_data = _load_json(UNITS_PATH)
	abilities_data = _load_json(ABILITIES_PATH)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Файл данных не найден: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Не удалось открыть файл данных: %s" % path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Некорректный JSON: %s" % path)
		return {}
	return parsed


func _build_fade_layer() -> void:
	fade_layer = ColorRect.new()
	fade_layer.color = Color(0.02, 0.03, 0.06, 1.0)
	fade_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_layer.modulate.a = 0.0
	fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.z_index = 200
	add_child(fade_layer)


func _fade_to(alpha: float, duration: float) -> void:
	if fade_layer == null:
		return
	fade_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(fade_layer, "modulate:a", alpha, duration)
	await tween.finished
	if alpha <= 0.001:
		fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _free_current() -> void:
	if current_screen != null:
		current_screen.queue_free()
		current_screen = null


func _show_title(first: bool = false) -> void:
	if transitioning and not first:
		return
	transitioning = true
	if not first:
		await _fade_to(1.0, 0.2)
	_free_current()
	var screen := TITLE_SCENE.instantiate()
	screen.new_game_requested.connect(_on_new_game)
	screen.load_game_requested.connect(_on_load_game_requested)
	screen.quit_requested.connect(_on_quit)
	current_screen = screen
	add_child(screen)
	move_child(screen, 0)
	if not first:
		await _fade_to(0.0, 0.26)
	else:
		fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transitioning = false


func _start_story(node_id: String, line_index: int = 0) -> void:
	if transitioning:
		return
	transitioning = true
	await _fade_to(1.0, 0.2)
	_free_current()
	var screen := STORY_SCENE.instantiate()
	screen.battle_requested.connect(_on_battle_requested)
	screen.title_requested.connect(_on_back_to_title)
	screen.restart_requested.connect(_on_restart)
	screen.load_requested.connect(_on_load_game_requested)
	current_screen = screen
	add_child(screen)
	move_child(screen, 0)
	screen.begin(story_data, battles_data, node_id, line_index)
	await _fade_to(0.0, 0.26)
	transitioning = false


func _start_battle(battle_id: String) -> void:
	if transitioning:
		return
	var cfg: Dictionary = battles_data.get(battle_id, {})
	if cfg.is_empty():
		push_error("Бой «%s» не найден в battles.json" % battle_id)
		return
	pending_battle_id = battle_id
	transitioning = true
	await _fade_to(1.0, 0.2)
	_free_current()
	var screen := BATTLE_SCENE.instantiate()
	screen.battle_finished.connect(_on_battle_finished)
	screen.title_requested.connect(_on_back_to_title)
	current_screen = screen
	add_child(screen)
	move_child(screen, 0)
	screen.begin(units_data, abilities_data, cfg)
	await _fade_to(0.0, 0.26)
	transitioning = false


func _on_new_game() -> void:
	if transitioning:
		return
	Game.start_new()
	_start_story(str(story_data.get("start", "")), 0)


func _on_load_game_requested(slot: int) -> void:
	if transitioning:
		return
	var data := Game.get_slot(slot)
	if data.is_empty():
		return
	Game.restore_flags(data.get("flags", {}))
	var node_id := str(data.get("node_id", ""))
	var line_index := int(data.get("line_index", 0))
	var node: Dictionary = story_data.get("nodes", {}).get(node_id, {})
	if node.is_empty():
		_on_new_game()
		return
	var node_lines: Array = node.get("lines", [])
	if line_index > node_lines.size():
		line_index = node_lines.size()
	if node.has("battle") and line_index >= node_lines.size():
		_start_battle(str(node["battle"]))
		return
	_start_story(node_id, line_index)


func _on_battle_requested(battle_id: String) -> void:
	_start_battle(battle_id)


func _on_battle_finished(result: String) -> void:
	var cfg: Dictionary = battles_data.get(pending_battle_id, {})
	var result_flag := str(cfg.get("result_flag", "battle_%s_result" % pending_battle_id))
	Game.set_flag(result_flag, result)
	var extra_key := "victory_flags" if result == "victory" else "defeat_flags"
	var extra_flags = cfg.get(extra_key, {})
	if typeof(extra_flags) == TYPE_DICTIONARY:
		Game.set_flags(extra_flags)
	var next_node := str(cfg.get("victory_node" if result == "victory" else "defeat_node", ""))
	pending_battle_id = ""
	if next_node == "":
		_on_back_to_title()
		return
	_start_story(next_node, 0)


func _on_restart() -> void:
	if transitioning:
		return
	Game.start_new()
	_start_story(str(story_data.get("start", "")), 0)


func _on_back_to_title() -> void:
	_show_title()


func _on_quit() -> void:
	get_tree().quit()
