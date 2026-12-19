extends Node
## Пользовательские настройки (звук, скорость текста, экран, обучение).
## Хранятся в user://settings.cfg.

signal changed

const CONFIG_PATH := "user://settings.cfg"
const DEFAULTS := {
	"music_volume": 0.7,
	"sfx_volume": 0.8,
	"text_speed": 1.0,
	"fullscreen": false,
	"show_tutorial": true,
}

var music_volume: float = 0.7
var sfx_volume: float = 0.8
var text_speed: float = 1.0
var fullscreen: bool = false
var show_tutorial: bool = true


func _ready() -> void:
	load_settings()
	apply_fullscreen()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	text_speed = clampf(float(cfg.get_value("game", "text_speed", text_speed)), 0.5, 2.0)
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	show_tutorial = bool(cfg.get_value("game", "show_tutorial", show_tutorial))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("game", "text_speed", text_speed)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("game", "show_tutorial", show_tutorial)
	var err := cfg.save(CONFIG_PATH)
	if err != OK:
		push_warning("Не удалось сохранить настройки: %s" % error_string(err))


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	save_settings()
	changed.emit()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	save_settings()
	changed.emit()


func set_text_speed(value: float) -> void:
	text_speed = clampf(value, 0.5, 2.0)
	save_settings()
	changed.emit()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	apply_fullscreen()
	save_settings()
	changed.emit()


func set_show_tutorial(enabled: bool) -> void:
	show_tutorial = enabled
	save_settings()
	changed.emit()


func reset_defaults() -> void:
	music_volume = float(DEFAULTS["music_volume"])
	sfx_volume = float(DEFAULTS["sfx_volume"])
	text_speed = float(DEFAULTS["text_speed"])
	show_tutorial = bool(DEFAULTS["show_tutorial"])
	if fullscreen != bool(DEFAULTS["fullscreen"]):
		fullscreen = bool(DEFAULTS["fullscreen"])
		apply_fullscreen()
	save_settings()
	changed.emit()


func apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)
