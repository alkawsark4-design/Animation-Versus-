extends Resource
class_name MoveData

## Frame Data
@export var startup_frames: int = 1
@export var active_frames: int = 1
@export var recovery_frames: int = 1
@export var total_frames: int = 3  # startup + active + recovery

## Hit Properties
@export var damage: int = 100
@export var knockback: Vector2 = Vector2(100, 100)
@export var hitstop_frames: int = 4
@export var hitstun_frames: int = 12
@export var blockstun_frames: int = 8
@export var guard_type: int = 0  # 0=mid, 1=high, 2=low, 3=overhead, 4=unblockable

## Cancel Windows
@export var cancel_window_start: int = 0  # Frame relative to startup
@export var cancel_window_end: int = 0    # Frame relative to startup
@export var special_cancelable: bool = true
@export var super_cancelable: bool = true
@export var jump_cancelable: bool = false
@export var dash_cancelable: bool = false

## Meter
@export var node_meter_gain_on_hit: int = 1
@export var node_meter_gain_on_block: int = 0
@export var stun_meter_damage: float = 50.0

## Hitbox
@export var hitbox_offset: Vector2 = Vector2(0, 0)
@export var hitbox_size: Vector2 = Vector2(32, 32)
@export var hitbox_shape: int = 0  # 0=rect, 1=circle
@export var hitbox_angle: float = 0.0

## Visual/Audio
@export var hit_spark_type: String = "default"
@export var hit_sound: String = "hit_light"
@export var hit_effect: String = ""
@export var screen_shake_trauma: float = 0.1

## Properties
@export var is_projectile: bool = false
@export var projectile_speed: float = 0.0
@export var projectile_lifetime: float = 0.0
@export var is_throw: bool = false
@export var throw_tech_window: int = 8
@export var is_command_grab: bool = false
@export var armor_frames: int = 0
@export var invincible_frames: int = 0
@export var airborne_frames: int = 0
@export var ground_bounce: bool = false
@export var wall_bounce: bool = false
@export var wall_splat: bool = false
@export var hard_knockdown: bool = false
@export var launch_angle: float = 45.0  # Degrees

## Multi-hit
@export var hit_count: int = 1
@export var multi_hit_gap: int = 0  # Frames between hits

## State Requirements
@export var requires_ground: bool = false
@export var requires_air: bool = false
@export var requires_node_meter: int = 0
@export var consumes_node_meter: int = 0

## Animation
@export var animation_name: String = ""
@export var animation_speed: float = 1.0
@export var animation_event_frames: Array[int] = []  # Frames to trigger events

func _validate_property(property: String) -> bool:
	if property == "guard_type":
		return true
	return true

func _get_property_list() -> Array[Dictionary]:
	return [
		{ "name": "guard_type", "type": TYPE_INT, "usage": PROPERTY_USAGE_DEFAULT, "hint": PROPERTY_HINT_ENUM, "hint_string": "Mid,High,Low,Overhead,Unblockable" }
	]

func get_total_frames() -> int:
	return startup_frames + active_frames + recovery_frames

func is_active_on_frame(frame: int) -> int:
	# Returns which hit of a multi-hit move is active on this frame (0 = not active)
	if frame < startup_frames:
		return 0
	
	var active_start = startup_frames
	for i in range(hit_count):
		var hit_end = active_start + active_frames
		if frame >= active_start and frame < hit_end:
			return i + 1
		active_start = hit_end + multi_hit_gap
	
	return 0

func can_cancel_on_frame(frame: int) -> bool:
	return frame >= cancel_window_start and frame <= cancel_window_end

func get_frame_data_string() -> String:
	return "Startup: %d, Active: %d, Recovery: %d, Damage: %d, Hitstop: %d, Hitstun: %d, Blockstun: %d" % [
		startup_frames, active_frames, recovery_frames, damage, hitstop_frames, hitstun_frames, blockstun_frames
	]
