extends Node
class_name GameManager

## Game States
enum GameState {
	MAIN_MENU,
	CHARACTER_SELECT,
	STAGE_SELECT,
	LOADING,
	IN_GAME,
	PAUSED,
	ROUND_END,
	MATCH_END,
	REPLAY
}

## Match Settings
@export var max_players: int = 4
@export var round_time_seconds: int = 99
@export var rounds_to_win: int = 3
@export var default_health: int = 10000
@export var max_node_meter: int = 4
@export var danger_threshold: float = 0.33

var current_state: GameState = GameState.MAIN_MENU
var current_round: int = 0
var round_wins: Array[int] = []
var player_characters: Array[String] = []
var player_count: int = 2
var current_stage: String = ""
var current_area_index: int = 0
var round_timer: float = 0.0
var is_timer_active: bool = false

## Player Data
var player_health: Array[int] = []
var player_node_meter: Array[int] = []
var player_node_cracked: Array[Array[bool]] = []
var player_stun_meter: Array[float] = []
var player_in_danger: Array[bool] = []
var player_stunned: Array[bool] = []
var player_stun_timer: Array[float] = []

## References
@onready var signal_bus: SignalBus = SignalBus

func _ready() -> void:
	initialize_game()
	signal_bus.game_started.connect(_on_game_started)
	signal_bus.game_paused.connect(_on_game_paused)
	signal_bus.game_resumed.connect(_on_game_resumed)
	signal_bus.character_hit.connect(_on_character_hit)
	signal_bus.character_blocked.connect(_on_character_blocked)
	signal_bus.node_meter_changed.connect(_on_node_meter_changed)
	signal_bus.node_meter_cracked.connect(_on_node_meter_cracked)
	signal_bus.stun_meter_changed.connect(_on_stun_meter_changed)
	signal_bus.stage_transition_finished.connect(_on_stage_transition_finished)

func initialize_game() -> void:
	player_health.clear()
	player_node_meter.clear()
	player_node_cracked.clear()
	player_stun_meter.clear()
	player_in_danger.clear()
	player_stunned.clear()
	player_stun_timer.clear()
	round_wins.clear()
	
	for i in range(max_players):
		player_health.append(default_health)
		player_node_meter.append(0)
		player_node_cracked.append([false, false, false, false])
		player_stun_meter.append(0.0)
		player_in_danger.append(false)
		player_stunned.append(false)
		player_stun_timer.append(0.0)
		round_wins.append(0)
	
	current_round = 0
	round_timer = round_time_seconds
	is_timer_active = false

func start_match(stage: String, characters: Array[String], players: int = 2) -> void:
	current_stage = stage
	player_characters = characters
	player_count = players
	current_state = GameState.LOADING
	
	# Reset round data
	for i in range(max_players):
		player_health[i] = default_health
		player_node_meter[i] = 0
		for j in range(4):
			player_node_cracked[i][j] = false
		player_stun_meter[i] = 0.0
		player_in_danger[i] = false
		player_stunned[i] = false
		player_stun_timer[i] = 0.0
	
	current_area_index = 0
	round_timer = round_time_seconds
	is_timer_active = true
	current_state = GameState.IN_GAME
	signal_bus.game_started.emit()

func pause_game() -> void:
	if current_state == GameState.IN_GAME:
		current_state = GameState.PAUSED
		signal_bus.game_paused.emit()
		get_tree().paused = true

func resume_game() -> void:
	if current_state == GameState.PAUSED:
		current_state = GameState.IN_GAME
		signal_bus.game_resumed.emit()
		get_tree().paused = false

func end_round(winner_index: int) -> void:
	is_timer_active = false
	round_wins[winner_index] += 1
	current_state = GameState.ROUND_END
	
	if round_wins[winner_index] >= rounds_to_win:
		end_match(winner_index)
	else:
		# Start next round after delay
		await get_tree().create_timer(3.0).timeout
		start_next_round()

func start_next_round() -> void:
	current_round += 1
	for i in range(max_players):
		player_health[i] = default_health
		player_stun_meter[i] = 0.0
		player_in_danger[i] = false
		player_stunned[i] = false
		player_stun_timer[i] = 0.0
		# Node meter persists between rounds
	
	round_timer = round_time_seconds
	is_timer_active = true
	current_state = GameState.IN_GAME
	signal_bus.game_started.emit()

func end_match(winner_index: int) -> void:
	current_state = GameState.MATCH_END
	signal_bus.game_ended.emit(winner_index)

func apply_damage(defender_index: int, damage: int, is_counter: bool = false) -> void:
	if defender_index < 0 or defender_index >= max_players:
		return
	
	player_health[defender_index] = max(0, player_health[defender_index] - damage)
	signal_bus.ui_update_health.emit(defender_index, player_health[defender_index], default_health)
	
	# Build stun meter
	var stun_damage = damage * 0.5
	if is_counter:
		stun_damage *= 1.5
	player_stun_meter[defender_index] = min(10000.0, player_stun_meter[defender_index] + stun_damage)
	signal_bus.stun_meter_changed.emit(defender_index, player_stun_meter[defender_index], 10000.0)
	
	# Check danger state
	if not player_in_danger[defender_index] and player_health[defender_index] <= default_health * danger_threshold:
		enter_danger_state(defender_index)
	
	# Check KO
	if player_health[defender_index] <= 0:
		ko_player(defender_index)

func enter_danger_state(player_index: int) -> void:
	player_in_danger[player_index] = true
	signal_bus.character_entered_danger.emit(get_player_character(player_index))

func exit_danger_state(player_index: int) -> void:
	player_in_danger[player_index] = false
	signal_bus.character_exited_danger.emit(get_player_character(player_index))

func ko_player(player_index: int) -> void:
	# Find winner (simplified - in real game check all players)
	var winner = -1
	for i in range(player_count):
		if i != player_index and player_health[i] > 0:
			winner = i
			break
	
	if winner >= 0:
		end_round(winner)

func add_node_meter(player_index: int, amount: int) -> void:
	if player_index < 0 or player_index >= max_players:
		return
	
	var old_meter = player_node_meter[player_index]
	player_node_meter[player_index] = clamp(player_node_meter[player_index] + amount, 0, max_node_meter)
	signal_bus.node_meter_changed.emit(player_index, player_node_meter[player_index], max_node_meter)

func spend_node_meter(player_index: int, amount: int) -> bool:
	if player_index < 0 or player_index >= max_players:
		return false
	
	if player_node_meter[player_index] >= amount:
		player_node_meter[player_index] -= amount
		signal_bus.node_meter_changed.emit(player_index, player_node_meter[player_index], max_node_meter)
		return true
	return false

func crack_node(player_index: int, node_index: int) -> void:
	if player_index < 0 or player_index >= max_players:
		return
	if node_index < 0 or node_index >= 4:
		return
	
	if not player_node_cracked[player_index][node_index]:
		player_node_cracked[player_index][node_index] = true
		signal_bus.node_meter_cracked.emit(player_index, node_index)

func repair_node(player_index: int, node_index: int) -> void:
	if player_index < 0 or player_index >= max_players:
		return
	if node_index < 0 or node_index >= 4:
		return
	
	if player_node_cracked[player_index][node_index]:
		player_node_cracked[player_index][node_index] = false
		signal_bus.node_meter_repaired.emit(player_index, node_index)

func get_available_nodes(player_index: int) -> int:
	if player_index < 0 or player_index >= max_players:
		return 0
	
	var available = 0
	for i in range(4):
		if not player_node_cracked[player_index][i]:
			available += 1
	return min(available, player_node_meter[player_index])

func is_node_cracked(player_index: int, node_index: int) -> bool:
	if player_index < 0 or player_index >= max_players:
		return true
	if node_index < 0 or node_index >= 4:
		return true
	return player_node_cracked[player_index][node_index]

func apply_stun(player_index: int, duration: float) -> void:
	if player_index < 0 or player_index >= max_players:
		return
	
	player_stunned[player_index] = true
	player_stun_timer[player_index] = duration
	signal_bus.character_stunned.emit(get_player_character(player_index))

func _physics_process(delta: float) -> void:
	if current_state != GameState.IN_GAME or not is_timer_active:
		return
	
	round_timer -= delta
	if round_timer <= 0:
		round_timer = 0
		is_timer_active = false
		# Time over - determine winner by health
		var winner = _get_health_winner()
		end_round(winner)
	
	# Update stun timers
	for i in range(max_players):
		if player_stunned[i]:
			player_stun_timer[i] -= delta
			if player_stun_timer[i] <= 0:
				player_stunned[i] = false
				player_stun_timer[i] = 0.0
				signal_bus.character_unstunned.emit(get_player_character(i))
			
			# Stun meter decay
			player_stun_meter[i] = max(0.0, player_stun_meter[i] - delta * 500.0)
			signal_bus.stun_meter_changed.emit(i, player_stun_meter[i], 10000.0)

func _get_health_winner() -> int:
	var best_health = -1
	var winner = 0
	for i in range(player_count):
		if player_health[i] > best_health:
			best_health = player_health[i]
			winner = i
	return winner

func get_player_character(player_index: int) -> Node:
	# Placeholder - in real implementation, return the actual character node
	return null

func _on_game_started() -> void:
	pass

func _on_game_paused() -> void:
	pass

func _on_game_resumed() -> void:
	pass

func _on_character_hit(attacker: Node, defender: Node, hit_data: Dictionary) -> void:
	var defender_index = _get_player_index(defender)
	var attacker_index = _get_player_index(attacker)
	
	if defender_index >= 0:
		var damage = hit_data.get("damage", 0)
		var is_counter = hit_data.get("is_counter", false)
		apply_damage(defender_index, damage, is_counter)
		
		# Attacker gains meter
		if attacker_index >= 0:
			add_node_meter(attacker_index, damage / 10)
	
	# Defender gains meter from taking damage
	if defender_index >= 0:
		add_node_meter(defender_index, damage / 15)

func _on_character_blocked(attacker: Node, defender: Node, hit_data: Dictionary) -> void:
	var defender_index = _get_player_index(defender)
	if defender_index >= 0:
		var damage = hit_data.get("damage", 0)
		add_node_meter(defender_index, damage / 20)

func _on_node_meter_changed(player_index: int, nodes: int, max_nodes: int) -> void:
	pass

func _on_node_meter_cracked(player_index: int, node_index: int) -> void:
	pass

func _on_stun_meter_changed(player_index: int, value: float, max_value: float) -> void:
	if value >= max_value and not player_stunned[player_index]:
		apply_stun(player_index, 3.0) # 3 seconds stun

func _on_stage_transition_finished(area_index: int) -> void:
	current_area_index = area_index

func _get_player_index(character: Node) -> int:
	# Placeholder - in real implementation, map character to player index
	return -1
