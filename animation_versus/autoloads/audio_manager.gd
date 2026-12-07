extends Node
class_name AudioManager

## Audio Buses (configured in Project Settings > Audio)
# Master, Music, SFX, Voice, UI, Ambience

@export var max_sfx_instances: int = 32
@export var max_voice_instances: int = 8

## Sound Pool
var sfx_pool: Array[AudioStreamPlayer2D] = []
var voice_pool: Array[AudioStreamPlayer2D] = []
var music_player: AudioStreamPlayer = null
var current_music: String = ""
var music_fade_tween: Tween = null

@onready var signal_bus: SignalBus = SignalBus

func _ready() -> void:
	_setup_pools()
	_setup_music_player()
	
	signal_bus.play_sound.connect(_on_play_sound)
	signal_bus.play_music.connect(_on_play_music)
	signal_bus.stop_music.connect(_on_stop_music)

func _setup_pools() -> void:
	# SFX Pool
	for i in range(max_sfx_instances):
		var player = AudioStreamPlayer2D.new()
		player.bus = "SFX"
		add_child(player)
		sfx_pool.append(player)
	
	# Voice Pool
	for i in range(max_voice_instances):
		var player = AudioStreamPlayer2D.new()
		player.bus = "Voice"
		add_child(player)
		voice_pool.append(player)

func _setup_music_player() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	music_player.autoplay = false
	add_child(music_player)

func _on_play_sound(sound_name: String, position: Vector2 = Vector2.ZERO, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var player = _get_free_sfx_player()
	if not player:
		return
	
	var stream = _load_sound(sound_name)
	if not stream:
		push_warning("Sound not found: ", sound_name)
		return
	
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.global_position = position
	player.play()

func _on_play_music(track_name: String, fade_time: float = 1.0) -> void:
	if current_music == track_name and music_player.playing:
		return
	
	var stream = _load_music(track_name)
	if not stream:
		push_warning("Music track not found: ", track_name)
		return
	
	if music_fade_tween and music_fade_tween.is_valid():
		music_fade_tween.kill()
	
	if music_player.playing:
		music_fade_tween = create_tween()
		music_fade_tween.tween_property(music_player, "volume_db", -80.0, fade_time)
		music_fade_tween.tween_callback(_switch_music.bind(stream, track_name, fade_time))
	else:
		_switch_music(stream, track_name, fade_time)

func _switch_music(stream: AudioStream, track_name: String, fade_time: float) -> void:
	music_player.stream = stream
	music_player.volume_db = -80.0
	music_player.play()
	current_music = track_name
	
	music_fade_tween = create_tween()
	music_fade_tween.tween_property(music_player, "volume_db", 0.0, fade_time)

func _on_stop_music(fade_time: float = 1.0) -> void:
	if music_fade_tween and music_fade_tween.is_valid():
		music_fade_tween.kill()
	
	if music_player.playing:
		music_fade_tween = create_tween()
		music_fade_tween.tween_property(music_player, "volume_db", -80.0, fade_time)
		music_fade_tween.tween_callback(_stop_music_callback)
	else:
		_stop_music_callback()

func _stop_music_callback() -> void:
	music_player.stop()
	music_player.stream = null
	current_music = ""

func _get_free_sfx_player() -> AudioStreamPlayer2D:
	for player in sfx_pool:
		if not player.playing:
			return player
	
	# All busy - steal oldest
	var oldest = sfx_pool[0]
	var oldest_time = oldest.get_playback_position()
	for player in sfx_pool:
		var time = player.get_playback_position()
		if time > oldest_time:
			oldest = player
			oldest_time = time
	return oldest

func _get_free_voice_player() -> AudioStreamPlayer2D:
	for player in voice_pool:
		if not player.playing:
			return player
	
	# Steal oldest
	var oldest = voice_pool[0]
	var oldest_time = oldest.get_playback_position()
	for player in voice_pool:
		var time = player.get_playback_position()
		if time > oldest_time:
			oldest = player
			oldest_time = time
	return oldest

func play_voice(sound_name: String, position: Vector2 = Vector2.ZERO, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var player = _get_free_voice_player()
	if not player:
		return
	
	var stream = _load_sound(sound_name)
	if not stream:
		push_warning("Voice sound not found: ", sound_name)
		return
	
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.global_position = position
	player.play()

func play_ui_sound(sound_name: String, volume_db: float = 0.0) -> void:
	var stream = _load_sound(sound_name)
	if not stream:
		return
	
	var player = AudioStreamPlayer.new()
	player.bus = "UI"
	player.stream = stream
	player.volume_db = volume_db
	player.autoplay = true
	add_child(player)
	
	# Clean up after playing
	await player.finished
	player.queue_free()

func _load_sound(name: String) -> AudioStream:
	# Load from resource path - in practice, use a preloaded dictionary or ResourceLoader
	var path = "res://assets/audio/sfx/%s.ogg" % name
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path)
	
	# Try wav
	path = "res://assets/audio/sfx/%s.wav" % name
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path)
	
	return null

func _load_music(name: String) -> AudioStream:
	var path = "res://assets/audio/music/%s.ogg" % name
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path)
	return null

func set_sfx_volume(db: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), db)

func set_music_volume(db: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), db)

func set_master_volume(db: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), db)

func get_sfx_volume() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))

func get_music_volume() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))

func get_master_volume() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))

func stop_all_sfx() -> void:
	for player in sfx_pool:
		player.stop()

func stop_all_voice() -> void:
	for player in voice_pool:
		player.stop()

func pause_all() -> void:
	for player in sfx_pool:
		if player.playing:
			player.stream_paused = true
	for player in voice_pool:
		if player.playing:
			player.stream_paused = true
	if music_player.playing:
		music_player.stream_paused = true

func resume_all() -> void:
	for player in sfx_pool:
		player.stream_paused = false
	for player in voice_pool:
		player.stream_paused = false
	if music_player.playing:
		music_player.stream_paused = false
