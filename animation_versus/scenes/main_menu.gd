extends Control

@onready var vs_button: Button = $MenuContainer/VSButton
@onready var training_button: Button = $MenuContainer/TrainingButton
@onready var roguelite_button: Button = $MenuContainer/RogueliteButton
@onready var story_button: Button = $MenuContainer/StoryButton
@onready var online_button: Button = $MenuContainer/OnlineButton
@onready var options_button: Button = $MenuContainer/OptionsButton
@onready var quit_button: Button = $MenuContainer/QuitButton

@onready var signal_bus: SignalBus = SignalBus
@onready var save_manager: SaveManager = SaveManager

func _ready() -> void:
	_setup_buttons()
	_load_settings()

func _setup_buttons() -> void:
	vs_button.pressed.connect(_on_vs_pressed)
	training_button.pressed.connect(_on_training_pressed)
	options_button.pressed.connect(_on_options_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

func _load_settings() -> void:
	# Apply saved settings
	var master_vol = save_manager.get_setting("audio", "master_volume", 0.0)
	var music_vol = save_manager.get_setting("audio", "music_volume", 0.0)
	var sfx_vol = save_manager.get_setting("audio", "sfx_volume", 0.0)
	
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), master_vol)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), music_vol)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), sfx_vol)

func _on_vs_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")

func _on_training_pressed() -> void:
	# Go directly to training with default characters
	var game_manager = GameManager
	game_manager.start_match("test_stage", ["tsc", "tsc"], 2)
	get_tree().change_scene_to_file("res://scenes/test_fight.tscn")

func _on_options_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/options_menu.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_quit_pressed()
