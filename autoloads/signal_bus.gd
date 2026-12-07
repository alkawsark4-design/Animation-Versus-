extends Node
class_name SignalBus

## Core Game Signals
signal game_started()
signal game_paused()
signal game_resumed()
signal game_ended(winner_id: int)

## Character Signals
signal character_spawned(character: Node, player_index: int)
signal character_died(character: Node, killer: Node)
signal character_hit(attacker: Node, defender: Node, hit_data: Dictionary)
signal character_blocked(attacker: Node, defender: Node, hit_data: Dictionary)
signal character_knocked_down(character: Node)
signal character_got_up(character: Node)
signal character_entered_danger(character: Node)
signal character_exited_danger(character: Node)
signal character_stunned(character: Node)
signal character_unstunned(character: Node)

## Combat Signals
signal hit_connected(attacker: Node, defender: Node, hitbox: Node, hurtbox: Node, hit_data: Dictionary)
signal hit_blocked(attacker: Node, defender: Node, hitbox: Node, hurtbox: Node, hit_data: Dictionary)
signal hit_whiffed(attacker: Node, hitbox: Node, hit_data: Dictionary)
signal throw_tech(attacker: Node, defender: Node)
signal throw_connected(attacker: Node, defender: Node)
signal counter_hit(attacker: Node, defender: Node, hit_data: Dictionary)

## Meter Signals
signal node_meter_changed(player_index: int, nodes: int, max_nodes: int)
signal node_meter_cracked(player_index: int, node_index: int)
signal node_meter_repaired(player_index: int, node_index: int)
signal stun_meter_changed(player_index: int, value: float, max_value: float)

## Input Signals
signal input_buffered(action_name: String, player_index: int)
signal input_consumed(action_name: String, player_index: int)

## Stage Signals
signal stage_transition_started(from_area: int, to_area: int)
signal stage_transition_finished(area_index: int)
signal stage_hazard_triggered(hazard_name: String, affected_players: Array[int])

## UI Signals
signal ui_show_message(message: String, duration: float = 2.0)
signal ui_update_health(player_index: int, current: int, max_health: int)
signal ui_update_meter(player_index: int, current: int, max_meter: int)
signal ui_show_hit_spark(position: Vector2, direction: Vector2, intensity: float)
signal ui_show_damage_number(position: Vector2, amount: int, is_counter: bool = false)
signal ui_screen_shake(trauma: float)
signal ui_hit_stop(duration: float)

## Audio Signals
signal play_sound(sound_name: String, position: Vector2 = Vector2.ZERO, volume_db: float = 0.0, pitch: float = 1.0)
signal play_music(track_name: String, fade_time: float = 1.0)
signal stop_music(fade_time: float = 1.0)

## Debug Signals
signal debug_log(message: String)
signal debug_draw_hitbox(hitbox: Node, color: Color = Color.RED)
signal debug_draw_hurtbox(hurtbox: Node, color: Color = Color.GREEN)


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
