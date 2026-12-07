extends Node
class_name FrameDataLoader

## Loads move data from CSV files for designer iteration

const CSV_DELIMITER = ","
const REQUIRED_COLUMNS = [
	"move_name", "startup_frames", "active_frames", "recovery_frames",
	"damage", "knockback_x", "knockback_y", "hitstop_frames",
	"hitstun_frames", "blockstun_frames", "guard_type",
	"cancel_window_start", "cancel_window_end", "special_cancelable",
	"super_cancelable", "jump_cancelable", "dash_cancelable",
	"node_meter_gain_on_hit", "node_meter_gain_on_block", "stun_meter_damage",
	"hitbox_offset_x", "hitbox_offset_y", "hitbox_size_x", "hitbox_size_y",
	"hitbox_shape", "hitbox_angle",
	"hit_spark_type", "hit_sound", "hit_effect", "screen_shake_trauma",
	"is_projectile", "projectile_speed", "projectile_lifetime",
	"is_throw", "throw_tech_window", "is_command_grab",
	"armor_frames", "invincible_frames", "airborne_frames",
	"ground_bounce", "wall_bounce", "wall_splat", "hard_knockdown",
	"launch_angle", "hit_count", "multi_hit_gap",
	"requires_ground", "requires_air", "requires_node_meter", "consumes_node_meter",
	"animation_name", "animation_speed"
]

var move_database: Dictionary = {}  # character_id -> { move_name -> MoveData }

func load_character_data(character_id: String, csv_path: String) -> bool:
	var file = FileAccess.open(csv_path, FileAccess.READ)
	if not file:
		push_error("Could not open frame data CSV: ", csv_path)
		return false
	
	var header_line = file.get_line().strip()
	var headers = header_line.split(CSV_DELIMITER)
	
	# Validate headers
	for col in REQUIRED_COLUMNS:
		if col not in headers:
			push_error("Missing required column in CSV: ", col)
			file.close()
			return false
	
	var moves: Dictionary = {}
	
	while not file.eof_reached():
		var line = file.get_line().strip()
		if line.empty() or line.begins_with("#"):
			continue
		
		var values = _parse_csv_line(line)
		if values.size() != headers.size():
			push_warning("Skipping malformed line: ", line)
			continue
		
		var move_data = MoveData.new()
		var move_name = ""
		
		for i in range(headers.size()):
			var header = headers[i]
			var value = values[i]
			_set_move_property(move_data, header, value)
			
			if header == "move_name":
				move_name = value
		
		if move_name.empty():
			push_warning("Move missing name, skipping")
			continue
		
		moves[move_name] = move_data
	
	file.close()
	move_database[character_id] = moves
	return true

func _parse_csv_line(line: String) -> Array[String]:
	var result = []
	var current = ""
	var in_quotes = false
	
	for char in line:
		if char == "\"":
			in_quotes = not in_quotes
		elif char == CSV_DELIMITER and not in_quotes:
			result.append(current.strip())
			current = ""
		else:
			current += char
	
	result.append(current.strip())
	return result

func _set_move_property(move_data: MoveData, property: String, value: String) -> void:
	if value.empty():
		return
	
	match property:
		"move_name":
			pass  # Handled separately
		"startup_frames":
			move_data.startup_frames = value.to_int()
		"active_frames":
			move_data.active_frames = value.to_int()
		"recovery_frames":
			move_data.recovery_frames = value.to_int()
		"damage":
			move_data.damage = value.to_int()
		"knockback_x":
			move_data.knockback.x = value.to_float()
		"knockback_y":
			move_data.knockback.y = value.to_float()
		"hitstop_frames":
			move_data.hitstop_frames = value.to_int()
		"hitstun_frames":
			move_data.hitstun_frames = value.to_int()
		"blockstun_frames":
			move_data.blockstun_frames = value.to_int()
		"guard_type":
			move_data.guard_type = value.to_int()
		"cancel_window_start":
			move_data.cancel_window_start = value.to_int()
		"cancel_window_end":
			move_data.cancel_window_end = value.to_int()
		"special_cancelable":
			move_data.special_cancelable = value.to_bool()
		"super_cancelable":
			move_data.super_cancelable = value.to_bool()
		"jump_cancelable":
			move_data.jump_cancelable = value.to_bool()
		"dash_cancelable":
			move_data.dash_cancelable = value.to_bool()
		"node_meter_gain_on_hit":
			move_data.node_meter_gain_on_hit = value.to_int()
		"node_meter_gain_on_block":
			move_data.node_meter_gain_on_block = value.to_int()
		"stun_meter_damage":
			move_data.stun_meter_damage = value.to_float()
		"hitbox_offset_x":
			move_data.hitbox_offset.x = value.to_float()
		"hitbox_offset_y":
			move_data.hitbox_offset.y = value.to_float()
		"hitbox_size_x":
			move_data.hitbox_size.x = value.to_float()
		"hitbox_size_y":
			move_data.hitbox_size.y = value.to_float()
		"hitbox_shape":
			move_data.hitbox_shape = value.to_int()
		"hitbox_angle":
			move_data.hitbox_angle = value.to_float()
		"hit_spark_type":
			move_data.hit_spark_type = value
		"hit_sound":
			move_data.hit_sound = value
		"hit_effect":
			move_data.hit_effect = value
		"screen_shake_trauma":
			move_data.screen_shake_trauma = value.to_float()
		"is_projectile":
			move_data.is_projectile = value.to_bool()
		"projectile_speed":
			move_data.projectile_speed = value.to_float()
		"projectile_lifetime":
			move_data.projectile_lifetime = value.to_float()
		"is_throw":
			move_data.is_throw = value.to_bool()
		"throw_tech_window":
			move_data.throw_tech_window = value.to_int()
		"is_command_grab":
			move_data.is_command_grab = value.to_bool()
		"armor_frames":
			move_data.armor_frames = value.to_int()
		"invincible_frames":
			move_data.invincible_frames = value.to_int()
		"airborne_frames":
			move_data.airborne_frames = value.to_int()
		"ground_bounce":
			move_data.ground_bounce = value.to_bool()
		"wall_bounce":
			move_data.wall_bounce = value.to_bool()
		"wall_splat":
			move_data.wall_splat = value.to_bool()
		"hard_knockdown":
			move_data.hard_knockdown = value.to_bool()
		"launch_angle":
			move_data.launch_angle = value.to_float()
		"hit_count":
			move_data.hit_count = value.to_int()
		"multi_hit_gap":
			move_data.multi_hit_gap = value.to_int()
		"requires_ground":
			move_data.requires_ground = value.to_bool()
		"requires_air":
			move_data.requires_air = value.to_bool()
		"requires_node_meter":
			move_data.requires_node_meter = value.to_int()
		"consumes_node_meter":
			move_data.consumes_node_meter = value.to_int()
		"animation_name":
			move_data.animation_name = value
		"animation_speed":
			move_data.animation_speed = value.to_float()
		_:
			push_warning("Unknown CSV column: ", property)

func get_move(character_id: String, move_name: String) -> MoveData:
	if move_database.has(character_id) and move_database[character_id].has(move_name):
		return move_database[character_id][move_name]
	return null

func get_all_moves(character_id: String) -> Dictionary:
	return move_database.get(character_id, {})

func has_character(character_id: String) -> bool:
	return move_database.has(character_id)

func create_template_csv(path: String) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		push_error("Could not create template CSV: ", path)
		return
	
	file.store_line(REQUIRED_COLUMNS.join(CSV_DELIMITER))
	
	# Example row for 5A (standing light attack)
	var example = [
		"5A", "5", "3", "8",
		"200", "100", "100", "4",
		"12", "8", "0",
		"0", "0", "true", "true", "false", "false",
		"1", "0", "10.0",
		"20", "0", "32", "32",
		"0", "0.0",
		"default", "hit_light", "", "0.1",
		"false", "0", "0",
		"false", "8", "false",
		"0", "0", "0",
		"false", "false", "false", "false",
		"45", "1", "0",
		"true", "false", "0", "0",
		"5A", "1.0"
	]
	file.store_line(example.join(CSV_DELIMITER))
	
	# Example row for 236S (special)
	var example2 = [
		"236S", "12", "6", "20",
		"500", "150", "120", "8",
		"20", "12", "0",
		"10", "15", "true", "true", "false", "false",
		"2", "1", "25.0",
		"30", "-10", "48", "32",
		"0", "0.0",
		"fire", "hit_heavy", "fireball", "0.3",
		"true", "400", "3.0",
		"false", "0", "false",
		"0", "0", "0",
		"false", "false", "false", "false",
		"30", "1", "0",
		"true", "false", "1", "1",
		"236S", "1.0"
	]
	file.store_line(example2.join(CSV_DELIMITER))
	
	file.close()
	print("Created template CSV at: ", path)

func save_character_data(character_id: String, csv_path: String) -> bool:
	if not move_database.has(character_id):
		return false
	
	var file = FileAccess.open(csv_path, FileAccess.WRITE)
	if not file:
		return false
	
	file.store_line(REQUIRED_COLUMNS.join(CSV_DELIMITER))
	
	for move_name in move_database[character_id]:
		var move = move_database[character_id][move_name]
		var row = []
		
		for col in REQUIRED_COLUMNS:
			row.append(_get_move_property(move, col))
		
		file.store_line(row.join(CSV_DELIMITER))
	
	file.close()
	return true

func _get_move_property(move: MoveData, property: String) -> String:
	match property:
		"move_name": return ""
		"startup_frames": return str(move.startup_frames)
		"active_frames": return str(move.active_frames)
		"recovery_frames": return str(move.recovery_frames)
		"damage": return str(move.damage)
		"knockback_x": return str(move.knockback.x)
		"knockback_y": return str(move.knockback.y)
		"hitstop_frames": return str(move.hitstop_frames)
		"hitstun_frames": return str(move.hitstun_frames)
		"blockstun_frames": return str(move.blockstun_frames)
		"guard_type": return str(move.guard_type)
		"cancel_window_start": return str(move.cancel_window_start)
		"cancel_window_end": return str(move.cancel_window_end)
		"special_cancelable": return str(move.special_cancelable)
		"super_cancelable": return str(move.super_cancelable)
		"jump_cancelable": return str(move.jump_cancelable)
		"dash_cancelable": return str(move.dash_cancelable)
		"node_meter_gain_on_hit": return str(move.node_meter_gain_on_hit)
		"node_meter_gain_on_block": return str(move.node_meter_gain_on_block)
		"stun_meter_damage": return str(move.stun_meter_damage)
		"hitbox_offset_x": return str(move.hitbox_offset.x)
		"hitbox_offset_y": return str(move.hitbox_offset.y)
		"hitbox_size_x": return str(move.hitbox_size.x)
		"hitbox_size_y": return str(move.hitbox_size.y)
		"hitbox_shape": return str(move.hitbox_shape)
		"hitbox_angle": return str(move.hitbox_angle)
		"hit_spark_type": return move.hit_spark_type
		"hit_sound": return move.hit_sound
		"hit_effect": return move.hit_effect
		"screen_shake_trauma": return str(move.screen_shake_trauma)
		"is_projectile": return str(move.is_projectile)
		"projectile_speed": return str(move.projectile_speed)
		"projectile_lifetime": return str(move.projectile_lifetime)
		"is_throw": return str(move.is_throw)
		"throw_tech_window": return str(move.throw_tech_window)
		"is_command_grab": return str(move.is_command_grab)
		"armor_frames": return str(move.armor_frames)
		"invincible_frames": return str(move.invincible_frames)
		"airborne_frames": return str(move.airborne_frames)
		"ground_bounce": return str(move.ground_bounce)
		"wall_bounce": return str(move.wall_bounce)
		"wall_splat": return str(move.wall_splat)
		"hard_knockdown": return str(move.hard_knockdown)
		"launch_angle": return str(move.launch_angle)
		"hit_count": return str(move.hit_count)
		"multi_hit_gap": return str(move.multi_hit_gap)
		"requires_ground": return str(move.requires_ground)
		"requires_air": return str(move.requires_air)
		"requires_node_meter": return str(move.requires_node_meter)
		"consumes_node_meter": return str(move.consumes_node_meter)
		"animation_name": return move.animation_name
		"animation_speed": return str(move.animation_speed)
		_: return ""
