extends RefCounted
class_name InputBuffer

## Game-time based input buffer that survives hit-stop
## Uses physics frames for consistent timing

@export var buffer_window: int = 8  # frames at 60fps
@export var max_buffer_size: int = 16

var buffered_inputs: Array[Dictionary] = []
var current_frame: int = 0

func _init() -> void:
	buffered_inputs = []

func buffer_input(action: String, player_index: int) -> void:
	var entry = {
		"action": action,
		"player_index": player_index,
		"frame": current_frame,
		"consumed": false
	}
	
	buffered_inputs.append(entry)
	
	# Limit buffer size
	if buffered_inputs.size() > max_buffer_size:
		buffered_inputs.remove_at(0)

func consume_buffered_input(action: String, player_index: int) -> bool:
	for entry in buffered_inputs:
		if entry.action == action and entry.player_index == player_index and not entry.consumed:
			entry.consumed = true
			return true
	return false

func has_buffered_input(action: String, player_index: int) -> bool:
	for entry in buffered_inputs:
		if entry.action == action and entry.player_index == player_index and not entry.consumed:
			# Check if within buffer window
			if current_frame - entry.frame <= buffer_window:
				return true
	return false

func get_buffered_inputs(player_index: int) -> Array[Dictionary]:
	var result = []
	for entry in buffered_inputs:
		if entry.player_index == player_index and not entry.consumed:
			if current_frame - entry.frame <= buffer_window:
				result.append(entry.duplicate())
	return result

func clear_buffer(player_index: int) -> void:
	for entry in buffered_inputs:
		if entry.player_index == player_index:
			entry.consumed = true

func clear_all() -> void:
	buffered_inputs.clear()

func advance_frame() -> void:
	current_frame += 1
	
	# Clean up old entries
	var new_buffer = []
	for entry in buffered_inputs:
		if current_frame - entry.frame <= buffer_window:
			new_buffer.append(entry)
	buffered_inputs = new_buffer

func get_buffer_window_seconds() -> float:
	return buffer_window / 60.0

func set_buffer_window(frames: int) -> void:
	buffer_window = max(1, frames)
