extends Node
class_name SaveManager

## Save Slots
const SAVE_SLOTS = 3
const SETTINGS_FILE = "user://settings.cfg"
const PROFILE_FILE = "user://profile.cfg"

var current_slot: int = 0

## Default Settings
var settings: Dictionary = {
	"video": {
		"fullscreen": true,
		"vsync": true,
		"resolution": Vector2(1280, 720),
		"texture_filter": "nearest"
	},
	"audio": {
		"master_volume": 0.0,
		"music_volume": 0.0,
		"sfx_volume": 0.0,
		"voice_volume": 0.0
	},
	"gameplay": {
		"input_buffer_frames": 8,
		"hit_stop_enabled": true,
		"screen_shake_intensity": 1.0,
		"hit_flash_enabled": true,
		"damage_numbers": true
	},
	"accessibility": {
		"reduce_screen_shake": 0.0,
		"reduce_flashing": false,
		"colorblind_mode": "none",
		"font_size": 1.0,
		"auto_block": false,
		"simplified_controls": false
	},
	"controls": {
		"keyboard_layout": "default",
		"gamepad_layout": "xbox"
	}
}

var profile: Dictionary = {
	"player_name": "Player",
	"unlocked_characters": ["tsc", "red", "yellow", "green", "blue", "purple"],
	"unlocked_stages": ["alanspc", "lake", "city"],
	"unlocked_colors": {},
	"statistics": {
		"total_matches": 0,
		"wins": 0,
		"losses": 0,
		"play_time": 0.0,
		"characters_played": {}
	},
	"meta_progression": {
		"currency": 0,
		"perks": [],
		"starting_relics": []
	}
}

@onready var signal_bus: SignalBus = SignalBus

func _ready() -> void:
	load_settings()
	load_profile()
	InputMap.load("user://input_map.cfg")

func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_FILE):
		var file = FileAccess.open(SETTINGS_FILE, FileAccess.READ)
		if file:
			var json = file.get_as_text()
			file.close()
			var parsed = JSON.parse_string(json)
			if not parsed.error:
				settings = parsed.value
				_apply_settings()

func save_settings() -> void:
	var file = FileAccess.open(SETTINGS_FILE, FileAccess.WRITE)
	if file:
		var json = JSON.stringify(settings, "\t")
		file.store_string(json)
		file.close()
	_apply_settings()

func _apply_settings() -> void:
	# Video
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.video.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.video.vsync else DisplayServer.VSYNC_DISABLED)
	
	# Audio
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), settings.audio.master_volume)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), settings.audio.music_volume)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), settings.audio.sfx_volume)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), settings.audio.voice_volume)
	
	# Accessibility
	# These would be applied by individual systems reading settings

func load_profile() -> void:
	if FileAccess.file_exists(PROFILE_FILE):
		var file = FileAccess.open(PROFILE_FILE, FileAccess.READ)
		if file:
			var json = file.get_as_text()
			file.close()
			var parsed = JSON.parse_string(json)
			if not parsed.error:
				profile = parsed.value

func save_profile() -> void:
	var file = FileAccess.open(PROFILE_FILE, FileAccess.WRITE)
	if file:
		var json = JSON.stringify(profile, "\t")
		file.store_string(json)
		file.close()

func save_game(slot: int) -> bool:
	if slot < 0 or slot >= SAVE_SLOTS:
		return false
	
	var save_data = {
		"version": 1,
		"timestamp": Time.get_unix_time_from_datetime(Time.get_datetime_now()),
		"game_data": _collect_game_data()
	}
	
	var file = FileAccess.open("user://save_slot_%d.sav" % slot, FileAccess.WRITE)
	if file:
		var json = JSON.stringify(save_data, "\t")
		file.store_string(json)
		file.close()
		return true
	return false

func load_game(slot: int) -> Dictionary:
	if slot < 0 or slot >= SAVE_SLOTS:
		return {}
	
	var path = "user://save_slot_%d.sav" % slot
	if not FileAccess.file_exists(path):
		return {}
	
	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		var json = file.get_as_text()
		file.close()
		var parsed = JSON.parse_string(json)
		if not parsed.error:
			return parsed.value.get("game_data", {})
	return {}

func delete_save(slot: int) -> bool:
	if slot < 0 or slot >= SAVE_SLOTS:
		return false
	
	var path = "user://save_slot_%d.sav" % slot
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		return true
	return false

func get_save_info(slot: int) -> Dictionary:
	var path = "user://save_slot_%d.sav" % slot
	if not FileAccess.file_exists(path):
		return {"empty": true}
	
	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		var json = file.get_as_text()
		file.close()
		var parsed = JSON.parse_string(json)
		if not parsed.error:
			var data = parsed.value
			return {
				"empty": false,
				"version": data.get("version", 0),
				"timestamp": data.get("timestamp", 0),
				"play_time": data.get("game_data", {}).get("play_time", 0)
			}
	return {"empty": true}

func _collect_game_data() -> Dictionary:
	# Collect data from various managers
	return {
		"play_time": profile.statistics.play_time,
		"current_stage": "placeholder",
		"player_data": {}
	}

## Settings Accessors

func get_setting(category: String, key: String, default = null):
	if settings.has(category) and settings[category].has(key):
		return settings[category][key]
	return default

func set_setting(category: String, key: String, value) -> void:
	if not settings.has(category):
		settings[category] = {}
	settings[category][key] = value
	save_settings()

func get_profile_value(key: String, default = null):
	return profile.get(key, default)

func set_profile_value(key: String, value) -> void:
	profile[key] = value
	save_profile()

func unlock_character(character_id: String) -> void:
	if character_id not in profile.unlocked_characters:
		profile.unlocked_characters.append(character_id)
		save_profile()

func unlock_stage(stage_id: String) -> void:
	if stage_id not in profile.unlocked_stages:
		profile.unlocked_stages.append(stage_id)
		save_profile()

func unlock_color(character_id: String, color_index: int) -> void:
	if not profile.unlocked_colors.has(character_id):
		profile.unlocked_colors[character_id] = []
	if color_index not in profile.unlocked_colors[character_id]:
		profile.unlocked_colors[character_id].append(color_index)
		save_profile()

func is_character_unlocked(character_id: String) -> bool:
	return character_id in profile.unlocked_characters

func is_stage_unlocked(stage_id: String) -> bool:
	return stage_id in profile.unlocked_stages

func is_color_unlocked(character_id: String, color_index: int) -> bool:
	return profile.unlocked_colors.has(character_id) and color_index in profile.unlocked_colors[character_id]

func add_currency(amount: int) -> void:
	profile.meta_progression.currency += amount
	save_profile()

func spend_currency(amount: int) -> bool:
	if profile.meta_progression.currency >= amount:
		profile.meta_progression.currency -= amount
		save_profile()
		return true
	return false

func add_perk(perk_id: String) -> void:
	if perk_id not in profile.meta_progression.perks:
		profile.meta_progression.perks.append(perk_id)
		save_profile()

func has_perk(perk_id: String) -> bool:
	return perk_id in profile.meta_progression.perks

func add_starting_relic(relic_id: String) -> void:
	if relic_id not in profile.meta_progression.starting_relics:
		profile.meta_progression.starting_relics.append(relic_id)
		save_profile()

func record_match_result(won: bool, character: String, duration: float) -> void:
	profile.statistics.total_matches += 1
	if won:
		profile.statistics.wins += 1
	else:
		profile.statistics.losses += 1
	profile.statistics.play_time += duration
	
	if not profile.statistics.characters_played.has(character):
		profile.statistics.characters_played[character] = {"matches": 0, "wins": 0, "time": 0.0}
	
	profile.statistics.characters_played[character].matches += 1
	if won:
		profile.statistics.characters_played[character].wins += 1
	profile.statistics.characters_played[character].time += duration
	
	save_profile()
