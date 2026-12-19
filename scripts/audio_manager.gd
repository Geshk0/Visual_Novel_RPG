extends Node
## Фоновая музыка с плавной сменой треков и короткие звуковые эффекты.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const FADE_TIME := 1.2
const SILENT_DB := -60.0
const TRACK_GAIN_DB := {"title": 0.0, "manor": 0.0, "road": 1.0, "battle": 5.0}

var current_track: String = ""
var _players: Array[AudioStreamPlayer] = []
var _active_index: int = -1
var _fade_tween: Tween = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	for i in 4:
		var sfx := AudioStreamPlayer.new()
		sfx.bus = "Master"
		add_child(sfx)
		_sfx_players.append(sfx)
	Settings.changed.connect(_on_settings_changed)


func _music_db(track: String) -> float:
	if Settings.music_volume <= 0.001:
		return SILENT_DB
	return linear_to_db(Settings.music_volume) - 3.0 + float(TRACK_GAIN_DB.get(track, 0.0))


func _on_settings_changed() -> void:
	if _active_index >= 0:
		var player := _players[_active_index]
		if player.playing:
			player.volume_db = _music_db(current_track)


func play_music(track: String) -> void:
	if track == current_track:
		return
	current_track = track
	if track == "":
		stop_music()
		return
	var stream := _load_music(track)
	if stream == null:
		return
	var new_index := 1 if _active_index == 0 else 0
	var old_index := _active_index
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var new_player := _players[new_index]
	new_player.stream = stream
	new_player.volume_db = SILENT_DB
	new_player.play()
	_active_index = new_index
	_fade_tween = create_tween()
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(new_player, "volume_db", _music_db(track), FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if old_index >= 0 and old_index != new_index:
		var old_player := _players[old_index]
		_fade_tween.tween_property(old_player, "volume_db", SILENT_DB, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_fade_tween.tween_callback(old_player.stop).set_delay(FADE_TIME + 0.05)


func stop_music() -> void:
	current_track = ""
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_active_index = -1
	for player in _players:
		if player.playing:
			var tween := create_tween()
			tween.tween_property(player, "volume_db", SILENT_DB, 0.4)
			tween.tween_callback(player.stop)


func _load_music(track: String) -> AudioStream:
	var path := MUSIC_DIR + track + ".wav"
	if not ResourceLoader.exists(path):
		push_warning("Музыка не найдена: %s" % path)
		return null
	var loaded := load(path) as AudioStream
	if loaded is AudioStreamWAV:
		var wav := (loaded as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		return wav
	return loaded


func play_sfx(sfx_name: String, volume_scale: float = 1.0) -> void:
	if Settings.sfx_volume <= 0.001:
		return
	var path := SFX_DIR + sfx_name + ".wav"
	if not ResourceLoader.exists(path):
		return
	var player := _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	player.stream = load(path)
	player.volume_db = linear_to_db(clampf(Settings.sfx_volume * volume_scale, 0.001, 1.0)) - 4.0
	player.play()
