extends Node
class_name StateMachine

## Simple state machine for character states

var current_state: String = "idle"
var previous_state: String = "idle"
var state_data: Dictionary = {}

## State callbacks: { state_name: { enter: Callable, exit: Callable, update: Callable } }
var state_callbacks: Dictionary = {}

signal state_changed(new_state: String, old_state: String)

func _ready() -> void:
	_register_default_states()

func _register_default_states() -> void:
	# These can be overridden by character scripts
	state_callbacks = {
		"idle": { "enter": Callable(self, "_enter_idle"), "exit": Callable(self, "_exit_idle"), "update": Callable(self, "_update_idle") },
		"walk": { "enter": Callable(self, "_enter_walk"), "exit": Callable(self, "_exit_walk"), "update": Callable(self, "_update_walk") },
		"run": { "enter": Callable(self, "_enter_run"), "exit": Callable(self, "_exit_run"), "update": Callable(self, "_update_run") },
		"jump_start": { "enter": Callable(self, "_enter_jump_start"), "exit": Callable(self, "_exit_jump_start"), "update": Callable(self, "_update_jump_start") },
		"jump_rising": { "enter": Callable(self, "_enter_jump_rising"), "exit": Callable(self, "_exit_jump_rising"), "update": Callable(self, "_update_jump_rising") },
		"jump_peak": { "enter": Callable(self, "_enter_jump_peak"), "exit": Callable(self, "_exit_jump_peak"), "update": Callable(self, "_update_jump_peak") },
		"jump_falling": { "enter": Callable(self, "_enter_jump_falling"), "exit": Callable(self, "_exit_jump_falling"), "update": Callable(self, "_update_jump_falling") },
		"double_jump": { "enter": Callable(self, "_enter_double_jump"), "exit": Callable(self, "_exit_double_jump"), "update": Callable(self, "_update_double_jump") },
		"air_dash": { "enter": Callable(self, "_enter_air_dash"), "exit": Callable(self, "_exit_air_dash"), "update": Callable(self, "_update_air_dash") },
		"wall_jump": { "enter": Callable(self, "_enter_wall_jump"), "exit": Callable(self, "_exit_wall_jump"), "update": Callable(self, "_update_wall_jump") },
		"attack": { "enter": Callable(self, "_enter_attack"), "exit": Callable(self, "_exit_attack"), "update": Callable(self, "_update_attack") },
		"hitstun": { "enter": Callable(self, "_enter_hitstun"), "exit": Callable(self, "_exit_hitstun"), "update": Callable(self, "_update_hitstun") },
		"blockstun": { "enter": Callable(self, "_enter_blockstun"), "exit": Callable(self, "_exit_blockstun"), "update": Callable(self, "_update_blockstun") },
		"knockdown": { "enter": Callable(self, "_enter_knockdown"), "exit": Callable(self, "_exit_knockdown"), "update": Callable(self, "_update_knockdown") },
		"getup": { "enter": Callable(self, "_enter_getup"), "exit": Callable(self, "_exit_getup"), "update": Callable(self, "_update_getup") },
		"stunned": { "enter": Callable(self, "_enter_stunned"), "exit": Callable(self, "_exit_stunned"), "update": Callable(self, "_update_stunned") },
		"node_guard": { "enter": Callable(self, "_enter_node_guard"), "exit": Callable(self, "_exit_node_guard"), "update": Callable(self, "_update_node_guard") },
		"dead": { "enter": Callable(self, "_enter_dead"), "exit": Callable(self, "_exit_dead"), "update": Callable(self, "_update_dead") },
	}

func transition_to(new_state: String) -> bool:
	if new_state == current_state:
		return false
	
	if not state_callbacks.has(new_state):
		push_warning("Unknown state: ", new_state)
		return false
	
	# Exit current state
	if state_callbacks.has(current_state) and state_callbacks[current_state].has("exit"):
		var exit_callback = state_callbacks[current_state]["exit"]
		if exit_callback.is_valid():
			exit_callback.call()
	
	previous_state = current_state
	current_state = new_state
	state_data.clear()
	
	# Enter new state
	if state_callbacks.has(current_state) and state_callbacks[current_state].has("enter"):
		var enter_callback = state_callbacks[current_state]["enter"]
		if enter_callback.is_valid():
			enter_callback.call()
	
	emit_signal("state_changed", current_state, previous_state)
	return true

func update(delta: float) -> void:
	if state_callbacks.has(current_state) and state_callbacks[current_state].has("update"):
		var update_callback = state_callbacks[current_state]["update"]
		if update_callback.is_valid():
			update_callback.call(delta)

func get_state() -> String:
	return current_state

func get_previous_state() -> String:
	return previous_state

func set_state_data(key: String, value) -> void:
	state_data[key] = value

func get_state_data(key: String, default = null):
	return state_data.get(key, default)

func is_in_state(state: String) -> bool:
	return current_state == state

func was_in_state(state: String) -> bool:
	return previous_state == state

## Default State Implementations (override in character)

func _enter_idle() -> void:
	pass

func _exit_idle() -> void:
	pass

func _update_idle(delta: float) -> void:
	pass

func _enter_walk() -> void:
	pass

func _exit_walk() -> void:
	pass

func _update_walk(delta: float) -> void:
	pass

func _enter_run() -> void:
	pass

func _exit_run() -> void:
	pass

func _update_run(delta: float) -> void:
	pass

func _enter_jump_start() -> void:
	pass

func _exit_jump_start() -> void:
	pass

func _update_jump_start(delta: float) -> void:
	pass

func _enter_jump_rising() -> void:
	pass

func _exit_jump_rising() -> void:
	pass

func _update_jump_rising(delta: float) -> void:
	pass

func _enter_jump_peak() -> void:
	pass

func _exit_jump_peak() -> void:
	pass

func _update_jump_peak(delta: float) -> void:
	pass

func _enter_jump_falling() -> void:
	pass

func _exit_jump_falling() -> void:
	pass

func _update_jump_falling(delta: float) -> void:
	pass

func _enter_double_jump() -> void:
	pass

func _exit_double_jump() -> void:
	pass

func _update_double_jump(delta: float) -> void:
	pass

func _enter_air_dash() -> void:
	pass

func _exit_air_dash() -> void:
	pass

func _update_air_dash(delta: float) -> void:
	pass

func _enter_wall_jump() -> void:
	pass

func _exit_wall_jump() -> void:
	pass

func _update_wall_jump(delta: float) -> void:
	pass

func _enter_attack() -> void:
	pass

func _exit_attack() -> void:
	pass

func _update_attack(delta: float) -> void:
	pass

func _enter_hitstun() -> void:
	pass

func _exit_hitstun() -> void:
	pass

func _update_hitstun(delta: float) -> void:
	pass

func _enter_blockstun() -> void:
	pass

func _exit_blockstun() -> void:
	pass

func _update_blockstun(delta: float) -> void:
	pass

func _enter_knockdown() -> void:
	pass

func _exit_knockdown() -> void:
	pass

func _update_knockdown(delta: float) -> void:
	pass

func _enter_getup() -> void:
	pass

func _exit_getup() -> void:
	pass

func _update_getup(delta: float) -> void:
	pass

func _enter_stunned() -> void:
	pass

func _exit_stunned() -> void:
	pass

func _update_stunned(delta: float) -> void:
	pass

func _enter_node_guard() -> void:
	pass

func _exit_node_guard() -> void:
	pass

func _update_node_guard(delta: float) -> void:
	pass

func _enter_dead() -> void:
	pass

func _exit_dead() -> void:
	pass

func _update_dead(delta: float) -> void:
	pass

## Custom State Registration

func register_state(state_name: String, enter_callback: Callable = null, exit_callback: Callable = null, update_callback: Callable = null) -> void:
	state_callbacks[state_name] = {}
	if enter_callback:
		state_callbacks[state_name]["enter"] = enter_callback
	if exit_callback:
		state_callbacks[state_name]["exit"] = exit_callback
	if update_callback:
		state_callbacks[state_name]["update"] = update_callback

func unregister_state(state_name: String) -> void:
	state_callbacks.erase(state_name)
