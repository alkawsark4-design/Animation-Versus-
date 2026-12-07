extends Resource
class_name CharacterData

@export var character_id: String = ""
@export var display_name: String = ""
@export var archetype: String = ""  # rushdown, zoner, grappler, all-rounder, aerial, hybrid

## Base Stats
@export var max_health: int = 10000
@export var walk_speed: float = 200.0
@export var run_speed: float = 350.0
@export var backdash_speed: float = 400.0
@export var backdash_duration: float = 0.2
@export var backdash_invincibility: float = 0.08
@export var air_dash_count: int = 1
@export var air_dash_speed: float = 500.0
@export var air_dash_duration: float = 0.15
@export var double_jump: bool = true
@export var jump_height: float = 280.0
@export var jump_duration: float = 0.4
@export var gravity_scale: float = 1.0
@export var fast_fall_multiplier: float = 2.0
@export var wall_jump: bool = true
@export var wall_cling: bool = false

## Meter
@export var max_node_meter: int = 4
@export var node_meter_gain_rate: float = 1.0

## Character-Specific
@export var unique_mechanic: String = ""  # pencil, spirit, laptop, rod, potion, wings
@export var unique_resource: String = ""  # spirit_meter, laptop_gui, rod_physics, alchemy, flight_fuel
@export var unique_resource_max: float = 100.0

## Visual
@export var sprite_path: String = ""
@export var portrait_path: String = ""
@export var palette_count: int = 8
@export var hitbox_color: Color = Color.RED
@export var hurtbox_color: Color = Color.GREEN

## Move List (references to move names in frame data)
@export var normals: Array[String] = [
	"5A", "5B", "5C", "5U", "5D", "5F", "5Bk",
	"2A", "2B", "2C", "2U", "2D", "2F", "2Bk",
	"jA", "jB", "jC", "jU", "jD", "jF", "jBk"
]
@export var specials: Array[String] = [
	"236S", "236U", "236D", "236F", "236B",
	"214S", "214U", "214D", "214F", "214B",
	"623S", "623U", "623D", "623F", "623B",
	"421S", "421U", "421D", "421F", "421B",
	"22S", "22U", "22D", "22F", "22B"
]
@export var throws: Array[String] = ["throw_f", "throw_b", "air_throw_f", "air_throw_b"]
@export var node_moves: Array[String] = ["node_throw", "node_crush", "node_jump", "node_special"]

func get_move_names() -> Array[String]:
	var all_moves = []
	all_moves.append_array(normals)
	all_moves.append_array(specials)
	all_moves.append_array(throws)
	all_moves.append_array(node_moves)
	return all_moves

func validate_move_data(loader: FrameDataLoader) -> Array[String]:
	var missing = []
	for move_name in get_move_names():
		if not loader.get_move(character_id, move_name):
			missing.append(move_name)
	return missing
