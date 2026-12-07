extends Control

@onready var character_grid: GridContainer = $CharacterGrid
@onready var confirm_button: Button = $ConfirmButton
@onready var back_button: Button = $BackButton
@onready var p1_label: Label = $P1Label
@onready var p2_label: Label = $P2Label

@onready var save_manager: SaveManager = SaveManager
@onready var signal_bus: SignalBus = SignalBus

var characters: Array[Dictionary] = [
	{ "id": "tsc", "name": "The Second Coming", "archetype": "All-Rounder", "button_path": "TSCButton", "unlocked": true },
	{ "id": "red", "name": "Red", "archetype": "Rushdown", "button_path": "RedButton", "unlocked": true },
	{ "id": "yellow", "name": "Yellow", "archetype": "Zoner", "button_path": "YellowButton", "unlocked": true },
	{ "id": "green", "name": "Green", "archetype": "Hybrid", "button_path": "GreenButton", "unlocked": true },
	{ "id": "blue", "name": "Blue", "archetype": "Zoner/Combo", "button_path": "BlueButton", "unlocked": true },
	{ "id": "purple", "name": "Purple", "archetype": "Aerial", "button_path": "PurpleButton", "unlocked": true },
]

var p1_selection: String = ""
var p2_selection: String = ""
var current_player: int = 1  # 1 or 2
var buttons: Array[Button] = []

func _ready() -> void:
	_setup_character_buttons()
	_setup_ui()
	_update_unlocks()

func _setup_character_buttons() -> void:
	for char in characters:
		var button = character_grid.get_node_or_null(char.button_path)
		if button:
			buttons.append(button)
			button.pressed.connect(_on_character_pressed.bind(char.id))
			if not char.unlocked:
				button.disabled = true
				button.tooltip_text += "\n[LOCKED]"

func _setup_ui() -> void:
	confirm_button.pressed.connect(_on_confirm_pressed)
	back_button.pressed.connect(_on_back_pressed)
	confirm_button.disabled = true

func _update_unlocks() -> void:
	for char in characters:
		char.unlocked = save_manager.is_character_unlocked(char.id)
		var button = character_grid.get_node_or_null(char.button_path)
		if button:
			button.disabled = not char.unlocked

func _on_character_pressed(character_id: String) -> void:
	if current_player == 1:
		p1_selection = character_id
		p1_label.text = "PLAYER 1: " + _get_character_name(character_id)
		p1_label.add_theme_color_override("font_color", Color(0.3, 0.7, 1, 1))
		current_player = 2
		p2_label.add_theme_color_override("font_color", Color(1, 0.9, 0.3, 1))
	else:
		p2_selection = character_id
		p2_label.text = "PLAYER 2: " + _get_character_name(character_id)
		p2_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3, 1))
		confirm_button.disabled = false
	
	_update_button_highlights()

func _update_button_highlights() -> void:
	for button in buttons:
		button.remove_theme_color_override("modulate")
	
	if p1_selection != "":
		var btn = character_grid.get_node_or_null(_get_button_path(p1_selection))
		if btn:
			btn.add_theme_color_override("modulate", Color(0.3, 0.7, 1, 1))
	
	if p2_selection != "":
		var btn = character_grid.get_node_or_null(_get_button_path(p2_selection))
		if btn:
			btn.add_theme_color_override("modulate", Color(1, 0.3, 0.3, 1))

func _get_button_path(character_id: String) -> String:
	for char in characters:
		if char.id == character_id:
			return char.button_path
	return ""

func _get_character_name(character_id: String) -> String:
	for char in characters:
		if char.id == character_id:
			return char.name
	return character_id

func _on_confirm_pressed() -> void:
	if p1_selection == "" or p2_selection == "":
		return
	
	var game_manager = GameManager
	game_manager.start_match("alanspc", [p1_selection, p2_selection], 2)
	get_tree().change_scene_to_file("res://scenes/test_fight.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
