extends Node
class_name InputManager

## Input Buffer Configuration
@export var buffer_window_frames: int = 8  # 8 frames at 60fps = ~133ms
@export var buffer_window_seconds: float = 0.133

## Input State per Player
var player_inputs: Array[Dictionary] = []
var input_buffers: Array[Array[Dictionary]] = []
var previous_actions: Array[Dictionary] = []
var last_active_device: Array[int] = [] # Track last device for glyphs

## Input Action Names (must match project.godot)
const ACTIONS = [
	"move_left", "move_right", "move_up", "move_down",
	"attack_light", "attack_medium", "attack_heavy", "special",
	"special_neutral", "special_up", "special_down", "special_forward", "special_back",
	"block", "grab", "dash", "jump",
	"node_guard", "node_throw", "node_crush", "node_jump", "node_special",
	"pause", "taunt"
]

@onready var signal_bus: SignalBus = SignalBus

func _ready() -> void:
	initialize_players(4) # Support up to 4 players
	set_process(true)
	set_physics_process(true)

func initialize_players(count: int) -> void:
	player_inputs.resize(count)
	input_buffers.resize(count)
	previous_actions.resize(count)
	last_active_device.resize(count)
	
	for i in range(count):
		player_inputs[i] = {}
		input_buffers[i] = []
		previous_actions[i] = {}
		last_active_device[i] = -1
		
		for action in ACTIONS:
			player_inputs[i][action] = false
			previous_actions[i][action] = false

func _process(delta: float) -> void:
	# Update input state (called every frame for UI responsiveness)
	_update_input_state()
	_update_buffers(delta)
	_detect_device_changes()

func _physics_process(delta: float) -> void:
	# Physics-processed input for gameplay (fixed timestep)
	_update_input_state_physics()

func _update_input_state() -> void:
	for i in range(player_inputs.size()):
		var current = {}
		for action in ACTIONS:
			var pressed = Input.is_action_pressed(action)
			current[action] = pressed
			
			# Detect presses/releases for buffering
			var was_pressed = previous_actions[i].get(action, false)
			if pressed and not was_pressed:
				_on_action_pressed(action, i)
			elif not pressed and was_pressed:
				_on_action_released(action, i)
		
		player_inputs[i] = current
		previous_actions[i] = current.duplicate()

func _update_input_state_physics() -> void:
	# Same as above but for physics frame
	# In practice, you might want to separate raw input from buffered input
	pass

func _update_buffers(delta: float) -> void:
	for i in range(input_buffers.size()):
		var buffer = input_buffers[i]
		var new_buffer = []
		
		for entry in buffer:
			entry.time_remaining -= delta
			if entry.time_remaining > 0:
				new_buffer.append(entry)
		
		input_buffers[i] = new_buffer

func _on_action_pressed(action: String, player_index: int) -> void:
	# Add to input buffer
	var entry = {
		"action": action,
		"time_remaining": buffer_window_seconds,
		"frame": Engine.get_physics_frames(),
		"consumed": false
	}
	input_buffers[player_index].append(entry)
	signal_bus.input_buffered.emit(action, player_index)

func _on_action_released(action: String, player_index: int) -> void:
	# Could add release buffering if needed
	pass

func _detect_device_changes() -> void:
	# Track last active device for glyph display
	for i in range(max(4, Input.get_connected_joypads().size())):
		var joypads = Input.get_connected_joypads()
		for pad in joypads:
			if Input.get_joy_axis(pad, 0) != 0 or Input.get_joy_axis(pad, 1) != 0:
				for action in ACTIONS:
					if Input.is_action_just_pressed(action):
						last_active_device[i] = pad
						break

## Public API

func is_action_pressed(action: String, player_index: int) -> bool:
	if player_index < 0 or player_index >= player_inputs.size():
		return false
	return player_inputs[player_index].get(action, false)

func is_action_just_pressed(action: String, player_index: int) -> bool:
	if player_index < 0 or player_index >= player_inputs.size():
		return false
	return Input.is_action_just_pressed(action)

func is_action_just_released(action: String, player_index: int) -> bool:
	if player_index < 0 or player_index >= player_inputs.size():
		return false
	return Input.is_action_just_released(action)

func get_action_strength(action: String, player_index: int) -> float:
	# For analog actions (movement)
	if player_index < 0 or player_index >= player_inputs.size():
		return 0.0
	return Input.get_action_strength(action)

func get_vector_2d(player_index: int) -> Vector2:
	# Returns normalized movement vector with deadzone handling
	if player_index < 0 or player_index >= player_inputs.size():
		return Vector2.ZERO
	
	var x = 0.0
	var y = 0.0
	
	if is_action_pressed("move_right", player_index):
		x += 1.0
	if is_action_pressed("move_left", player_index):
		x -= 1.0
	if is_action_pressed("move_down", player_index):
		y += 1.0
	if is_action_pressed("move_up", player_index):
		y -= 1.0
	
	var vec = Vector2(x, y)
	if vec.length() > 0:
		vec = vec.normalized()
	
	return vec

func get_vector_2d_raw(player_index: int) -> Vector2:
	# Raw analog input without normalization
	if player_index < 0 or player_index >= player_inputs.size():
		return Vector2.ZERO
	
	var x = Input.get_action_strength("move_right", player_index) - Input.get_action_strength("move_left", player_index)
	var y = Input.get_action_strength("move_down", player_index) - Input.get_action_strength("move_up", player_index)
	
	return Vector2(x, y)

func consume_buffered_input(action: String, player_index: int) -> bool:
	if player_index < 0 or player_index >= input_buffers.size():
		return false
	
	var buffer = input_buffers[player_index]
	for entry in buffer:
		if entry.action == action and not entry.consumed:
			entry.consumed = true
			signal_bus.input_consumed.emit(action, player_index)
			return true
	return false

func has_buffered_input(action: String, player_index: int) -> bool:
	if player_index < 0 or player_index >= input_buffers.size():
		return false
	
	for entry in input_buffers[player_index]:
		if entry.action == action and not entry.consumed:
			return true
	return false

func get_buffered_inputs(player_index: int) -> Array[Dictionary]:
	if player_index < 0 or player_index >= input_buffers.size():
		return []
	return input_buffers[player_index].duplicate()

func clear_buffer(player_index: int) -> void:
	if player_index >= 0 and player_index < input_buffers.size():
		input_buffers[player_index].clear()

func clear_all_buffers() -> void:
	for i in range(input_buffers.size()):
		input_buffers[i].clear()

func get_last_active_device(player_index: int) -> int:
	if player_index < 0 or player_index >= last_active_device.size():
		return -1
	return last_active_device[player_index]

func get_glyph_for_action(action: String, player_index: int) -> String:
	# Returns the appropriate button glyph based on last active device
	var device = get_last_active_device(player_index)
	if device >= 0:
		var joy_name = Input.get_joy_name(device).to_lower()
		if "xbox" in joy_name or "xinput" in joy_name:
			return _get_xbox_glyph(action)
		elif "playstation" in joy_name or "dualshock" in joy_name or "dualsense" in joy_name:
			return _get_playstation_glyph(action)
		elif "switch" in joy_name or "pro controller" in joy_name:
			return _get_switch_glyph(action)
	
	# Default to keyboard
	return _get_keyboard_glyph(action)

func _get_xbox_glyph(action: String) -> String:
	match action:
		"attack_light": return "A"
		"attack_medium": return "B"
		"attack_heavy": return "X"
		"special": return "Y"
		"block": return "LB"
		"grab": return "RB"
		"dash": return "LT"
		"jump": return "RT"
		"node_guard": return "LSB"
		"node_throw": return "RSB"
		"pause": return "Start"
		_: return action

func _get_playstation_glyph(action: String) -> String:
	match action:
		"attack_light": return "✕"
		"attack_medium": return "○"
		"attack_heavy": return "□"
		"special": return "△"
		"block": return "L1"
		"grab": return "R1"
		"dash": return "L2"
		"jump": return "R2"
		"node_guard": return "L3"
		"node_throw": return "R3"
		"pause": return "Options"
		_: return action

func _get_switch_glyph(action: String) -> String:
	match action:
		"attack_light": return "B"
		"attack_medium": return "A"
		"attack_heavy": return "Y"
		"special": return "X"
		"block": return "L"
		"grab": return "R"
		"dash": return "ZL"
		"jump": return "ZR"
		"node_guard": return "L3"
		"node_throw": return "R3"
		"pause": return "+"
		_: return action

func _get_keyboard_glyph(action: String) -> String:
	match action:
		"move_left": return "←"
		"move_right": return "→"
		"move_up": return "↑"
		"move_down": return "↓"
		"attack_light": return "Z"
		"attack_medium": return "X"
		"attack_heavy": return "C"
		"special": return "V"
		"block": return "A"
		"grab": return "S"
		"dash": return "Shift"
		"jump": return "Space"
		"node_guard": return "Q"
		"node_throw": return "W"
		"node_crush": return "E"
		"node_jump": return "R"
		"node_special": return "T"
		"pause": return "Esc"
		"taunt": return "1"
		_: return action

## Rebind System

func rebind_action(action: String, new_event: InputEvent, player_index: int = -1) -> bool:
	# Remove existing binding for this action
	var events = InputMap.action_get_events(action)
	for event in events:
		InputMap.action_erase_event(action, event)
	
	# Add new binding
	InputMap.action_add_event(action, new_event)
	return true

func reset_action_to_default(action: String) -> void:
	# Would need to store defaults - simplified for now
	pass

func get_action_bindings(action: String) -> Array[InputEvent]:
	return InputMap.action_get_events(action)

func save_bindings() -> void:
	InputMap.save("user://input_map.cfg")

func load_bindings() -> void:
	if FileAccess.file_exists("user://input_map.cfg"):
		InputMap.load("user://input_map.cfg")
