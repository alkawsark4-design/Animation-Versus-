extends CharacterBody2D
class_name CharacterBase

## Configuration
@export var character_data: CharacterData
@export var player_index: int = 0
@export var facing_right: bool = true

## Components
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var hurtbox: Area2D = $Hurtbox
@onready var hitbox_container: Node2D = $HitboxContainer
@onready var sprite: AnimatedSprite2D = $Sprite
@onready var state_machine: StateMachine = $StateMachine

## State
var current_move: MoveData = null
var move_frame: int = 0
var move_timer: float = 0.0
var move_cancelable: bool = false
var hitboxes_active: Array[Area2D] = []
var hit_targets: Array[Node] = []  # Track what we've hit this move
var block_targets: Array[Node] = []

## Physics
var velocity_buffer: Vector2 = Vector2.ZERO
var knockback_velocity: Vector2 = Vector2.ZERO
var hit_stop_timer: float = 0.0
var hit_stop_duration: float = 0.0
var is_in_hit_stop: bool = false

## Meter
var node_meter: int = 0
var max_node_meter: int = 4
var node_cracked: Array[bool] = [false, false, false, false]
var stun_meter: float = 0.0
var max_stun_meter: float = 10000.0
var is_stunned: bool = false
var stun_timer: float = 0.0

## Health
var health: int = 10000
var max_health: int = 10000
var in_danger: bool = false

## Movement
var air_dashes_used: int = 0
var has_double_jumped: bool = false
var wall_jump_cooldown: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var dash_buffer_timer: float = 0.0

## Input
var input_manager: InputManager
var input_buffer: InputBuffer

## References
@onready var signal_bus: SignalBus = SignalBus
@onready var game_manager: GameManager = GameManager
@onready var frame_loader: FrameDataLoader = FrameDataLoader

## Signals
signal move_started(move_name: String)
signal move_ended(move_name: String)
signal hit_connected(target: Node, hit_data: Dictionary)
signal hit_blocked(target: Node, hit_data: Dictionary)
signal health_changed(current: int, max_health: int)
signal meter_changed(current: int, max: int)
signal danger_state_entered()
signal danger_state_exited()
signal stunned()
signal unstunned()
signal died()

func _ready() -> void:
	initialize()
	_setup_signals()
	_load_frame_data()

func initialize() -> void:
	input_manager = InputManager
	input_buffer = InputBuffer.new()
	input_buffer.buffer_window = 8  # frames
	
	max_health = character_data.max_health
	health = max_health
	max_node_meter = character_data.max_node_meter
	node_meter = 0
	
	# Setup collision layers
	collision_layer = 2  # Player layer
	collision_mask = 1 | 4 | 6  # World, Projectile, Hazard
	
	hurtbox.collision_layer = 2
	hurtbox.collision_mask = 3  # Hitbox layer
	
	hitbox_container.collision_layer = 3
	hitbox_container.collision_mask = 2  # Hurtbox layer

func _setup_signals() -> void:
	hurtbox.area_entered.connect(_on_hurtbox_entered)
	signal_bus.character_hit.connect(_on_signal_hit)
	signal_bus.character_blocked.connect(_on_signal_blocked)
	signal_bus.game_paused.connect(_on_game_paused)
	signal_bus.game_resumed.connect(_on_game_resumed)

func _load_frame_data() -> void:
	var csv_path = "res://data/frame_data/%s.csv" % character_data.character_id
	if not frame_loader.load_character_data(character_data.character_id, csv_path):
		push_error("Failed to load frame data for ", character_data.character_id)

func _physics_process(delta: float) -> void:
	if is_in_hit_stop:
		_process_hit_stop(delta)
		return
	
	_update_timers(delta)
	_process_movement(delta)
	_process_move(delta)
	_process_knockback(delta)
	move_and_slide()
	_process_state()

func _process_hit_stop(delta: float) -> void:
	hit_stop_timer -= delta
	if hit_stop_timer <= 0:
		is_in_hit_stop = false
		hit_stop_timer = 0
		Engine.time_scale = 1.0

func _update_timers(delta: float) -> void:
	# Coyote time
	if is_on_floor():
		coyote_timer = 0.1  # 6 frames
	else:
		coyote_timer = max(0.0, coyote_timer - delta)
	
	# Jump buffer
	jump_buffer_timer = max(0.0, jump_buffer_timer - delta)
	
	# Dash buffer
	dash_buffer_timer = max(0.0, dash_buffer_timer - delta)
	
	# Wall jump cooldown
	wall_jump_cooldown = max(0.0, wall_jump_cooldown - delta)
	
	# Stun timer
	if is_stunned:
		stun_timer -= delta
		if stun_timer <= 0:
			is_stunned = false
			stun_timer = 0.0
			emit_signal("unstunned")
			signal_bus.character_unstunned.emit(self)

func _process_movement(delta: float) -> void:
	if is_stunned:
		velocity.x = move_toward(velocity.x, 0, 500 * delta)
		return
	
	var input_vec = input_manager.get_vector_2d(player_index)
	var move_speed = character_data.walk_speed
	
	# Run
	if input_manager.is_action_pressed("dash", player_index) and is_on_floor():
		move_speed = character_data.run_speed
	
	# Ground movement
	if is_on_floor():
		air_dashes_used = 0
		has_double_jumped = false
		
		if input_vec.x != 0:
			facing_right = input_vec.x > 0
			velocity.x = move_toward(velocity.x, input_vec.x * move_speed, 2000 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0, 3000 * delta)
	
	# Air movement
	else:
		if input_vec.x != 0:
			facing_right = input_vec.x > 0
			var air_accel = 800.0
			velocity.x = move_toward(velocity.x, input_vec.x * character_data.run_speed, air_accel * delta)
	
	# Jump
	if input_manager.is_action_just_pressed("jump", player_index) or input_buffer.has_buffered_input("jump", player_index):
		jump_buffer_timer = 0.133  # 8 frames
		input_buffer.consume_buffered_input("jump", player_index)
	
	if jump_buffer_timer > 0 and (is_on_floor() or coyote_timer > 0):
		_do_jump()
		jump_buffer_timer = 0
	
	# Double jump
	if input_manager.is_action_just_pressed("jump", player_index) and not is_on_floor():
		if character_data.double_jump and not has_double_jumped:
			_do_double_jump()
	
	# Air dash
	if input_manager.is_action_just_pressed("dash", player_index) and not is_on_floor():
		if air_dashes_used < character_data.air_dash_count:
			_do_air_dash(input_vec)
	
	# Fast fall
	if input_vec.y > 0 and velocity.y > 0:
		velocity.y *= character_data.fast_fall_multiplier
	
	# Wall jump
	if is_on_wall() and not is_on_floor() and wall_jump_cooldown <= 0:
		if input_manager.is_action_just_pressed("jump", player_index):
			_do_wall_jump()
	
	# Apply gravity
	if not is_on_floor():
		velocity.y += get_gravity().y * character_data.gravity_scale * delta

func _do_jump() -> void:
	velocity.y = -_calculate_jump_velocity()
	has_double_jumped = false
	coyote_timer = 0
	_play_animation("jump_start")

func _do_double_jump() -> void:
	velocity.y = -_calculate_jump_velocity() * 0.9
	has_double_jumped = true
	_play_animation("double_jump")

func _do_air_dash(input_vec: Vector2) -> void:
	var dash_dir = input_vec.normalized()
	if dash_dir == Vector2.ZERO:
		dash_dir = Vector2(1 if facing_right else -1, 0)
	
	velocity = dash_dir * character_data.air_dash_speed
	air_dashes_used += 1
	_play_animation("air_dash")

func _do_wall_jump() -> void:
	var wall_normal = get_wall_normal()
	velocity = wall_normal * _calculate_jump_velocity() * 1.2
	velocity.x *= -1  # Push away from wall
	facing_right = velocity.x > 0
	wall_jump_cooldown = 0.2
	_play_animation("wall_jump")

func _calculate_jump_velocity() -> float:
	# Using jump_height and gravity to calculate initial velocity
	# v = sqrt(2 * g * h)
	var g = get_gravity().y * character_data.gravity_scale
	return sqrt(2.0 * g * character_data.jump_height)

func _process_move(delta: float) -> void:
	if current_move == null:
		_check_move_inputs()
		return
	
	move_timer += delta
	move_frame = int(move_timer * 60)  # Assuming 60fps
	
	# Check hitbox activation
	_update_hitboxes()
	
	# Check cancel window
	move_cancelable = current_move.can_cancel_on_frame(move_frame)
	
	# Check move end
	if move_frame >= current_move.get_total_frames():
		_end_move()

func _check_move_inputs() -> void:
	if is_stunned:
		return
	
	# Check attack inputs in priority order
	var attack_actions = [
		("attack_light", "5A"),
		("attack_medium", "5B"),
		("attack_heavy", "5C"),
		("special", "236S"),
	]
	
	for action, move_name in attack_actions:
		if input_manager.is_action_just_pressed(action, player_index) or input_buffer.has_buffered_input(action, player_index):
			if _try_start_move(move_name):
				input_buffer.consume_buffered_input(action, player_index)
				break
	
	# Check throws
	if input_manager.is_action_just_pressed("grab", player_index):
		_try_start_move("throw_f")
	
	# Check node moves
	if input_manager.is_action_just_pressed("node_guard", player_index):
		_try_node_guard()
	elif input_manager.is_action_just_pressed("node_throw", player_index):
		_try_start_move("node_throw")
	elif input_manager.is_action_just_pressed("node_crush", player_index):
		_try_start_move("node_crush")
	elif input_manager.is_action_just_pressed("node_jump", player_index):
		_try_start_move("node_jump")
	elif input_manager.is_action_just_pressed("node_special", player_index):
		_try_start_move("node_special")

func _try_start_move(move_name: String) -> bool:
	var move_data = frame_loader.get_move(character_data.character_id, move_name)
	if not move_data:
		push_warning("Move not found: ", move_name)
		return false
	
	# Check requirements
	if move_data.requires_ground and not is_on_floor():
		return false
	if move_data.requires_air and is_on_floor():
		return false
	if move_data.requires_node_meter > 0 and node_meter < move_data.requires_node_meter:
		return false
	
	# Spend meter
	if move_data.consumes_node_meter > 0:
		if not game_manager.spend_node_meter(player_index, move_data.consumes_node_meter):
			return false
	
	_start_move(move_data)
	return true

func _start_move(move_data: MoveData) -> void:
	current_move = move_data
	move_frame = 0
	move_timer = 0.0
	move_cancelable = false
	hit_targets.clear()
	block_targets.clear()
	
	# Spawn hitboxes for active frames
	_spawn_hitboxes()
	
	# Play animation
	if move_data.animation_name != "":
		animation_player.play(move_data.animation_name)
		animation_player.playback_speed = move_data.animation_speed
	
	emit_signal("move_started", move_data.animation_name)
	signal_bus.debug_log.emit("Player %d started move: %s" % [player_index, move_data.animation_name])

func _spawn_hitboxes() -> void:
	if current_move.hit_count <= 0:
		return
	
	for i in range(current_move.hit_count):
		var hitbox = Area2D.new()
		var collision_shape = CollisionShape2D.new()
		
		if current_move.hitbox_shape == 0:
			var rect = RectangleShape2D.new()
			rect.size = current_move.hitbox_size
			collision_shape.shape = rect
		else:
			var circle = CircleShape2D.new()
			circle.radius = current_move.hitbox_size.x * 0.5
			collision_shape.shape = circle
		
		hitbox.add_child(collision_shape)
		hitbox.position = current_move.hitbox_offset
		hitbox.rotation = deg_to_rad(current_move.hitbox_angle)
		hitbox.collision_layer = 3
		hitbox.collision_mask = 2
		hitbox.set_collision_layer_value(3, true)
		hitbox.set_collision_mask_value(2, true)
		
		hitbox.area_entered.connect(_on_hitbox_entered.bind(i))
		
		hitbox_container.add_child(hitbox)
		hitboxes_active.append(hitbox)

func _update_hitboxes() -> void:
	# Update hitbox activation based on frame
	var active_hit = current_move.is_active_on_frame(move_frame)
	
	for i, hitbox in enumerate(hitboxes_active):
		hitbox.monitoring = (i + 1 == active_hit)
		hitbox.monitorable = (i + 1 == active_hit)

func _end_move() -> void:
	var move_name = current_move.animation_name
	current_move = null
	move_frame = 0
	move_timer = 0.0
	move_cancelable = false
	
	# Clean up hitboxes
	for hitbox in hitboxes_active:
		hitbox.queue_free()
	hitboxes_active.clear()
	
	emit_signal("move_ended", move_name)
	
	# Return to idle state
	_play_animation("idle")

func _process_knockback(delta: float) -> void:
	if knockback_velocity != Vector2.ZERO:
		velocity += knockback_velocity
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 2000 * delta)

func _process_state() -> void:
	# Update state machine based on current situation
	var state = "idle"
	
	if is_stunned:
		state = "stunned"
	elif health <= 0:
		state = "dead"
	elif not is_on_floor():
		if velocity.y < -50:
			state = "jump_rising"
		elif velocity.y > 50:
			state = "jump_falling"
		else:
			state = "jump_peak"
	elif velocity.x != 0:
		if input_manager.is_action_pressed("dash", player_index):
			state = "run"
		else:
			state = "walk"
	else:
		state = "idle"
	
	if current_move != null:
		state = "attack"
	
	if state_machine.current_state != state:
		state_machine.transition_to(state)

func _play_animation(anim_name: String) -> void:
	if animation_player.has_animation(anim_name):
		animation_player.play(anim_name)

func apply_hit(attacker: Node, hit_data: Dictionary) -> void:
	if health <= 0:
		return
	
	var damage = hit_data.get("damage", 0)
	var knockback = hit_data.get("knockback", Vector2.ZERO)
	var hitstop = hit_data.get("hitstop_frames", 4)
	var hitstun = hit_data.get("hitstun_frames", 12)
	var is_counter = hit_data.get("is_counter", false)
	var guard_type = hit_data.get("guard_type", 0)
	
	# Check block
	var blocking = _check_block(guard_type)
	if blocking:
		_on_blocked(attacker, hit_data)
		return
	
	# Apply damage
	health = max(0, health - damage)
	emit_signal("health_changed", health, max_health)
	signal_bus.ui_update_health.emit(player_index, health, max_health)
	
	# Apply hitstop
	_apply_hit_stop(hitstop)
	
	# Apply knockback
	var kb_dir = knockback.normalized()
	if kb_dir == Vector2.ZERO:
		kb_dir = Vector2(1 if attacker.global_position.x < global_position.x else -1, -0.5).normalized()
	knockback_velocity = kb_dir * knockback.length()
	
	# Apply hitstun
	state_machine.transition_to("hitstun")
	
	# Stun meter
	stun_meter = min(max_stun_meter, stun_meter + hit_data.get("stun_damage", damage * 0.5))
	signal_bus.stun_meter_changed.emit(player_index, stun_meter, max_stun_meter)
	
	# Check danger state
	if not in_danger and health <= max_health * 0.33:
		_enter_danger()
	
	# Check KO
	if health <= 0:
		_die()
	
	# Hit effects
	signal_bus.ui_show_hit_spark.emit(global_position, -kb_dir, hit_data.get("shake", 0.1))
	signal_bus.ui_show_damage_number.emit(global_position, damage, is_counter)
	signal_bus.play_sound.emit(hit_data.get("sound", "hit_light"), global_position)
	
	emit_signal("hit_connected", attacker, hit_data)
	signal_bus.character_hit.emit(attacker, self, hit_data)

func _check_block(guard_type: int) -> bool:
	# Check if holding back (4/1) or node guard
	var input_vec = input_manager.get_vector_2d_raw(player_index)
	var holding_back = (facing_right and input_vec.x < -0.5) or (not facing_right and input_vec.x > 0.5)
	
	if holding_back and is_on_floor():
		# Normal block - check guard type
		if guard_type == 0:  # Mid
			return true
		elif guard_type == 1 and input_vec.y < -0.5:  # High
			return true
		elif guard_type == 2 and input_vec.y > 0.5:  # Low
			return true
		# Overhead (3) and unblockable (4) not blocked by normal block
		return false
	
	# Node guard (omnidirectional)
	if input_manager.is_action_pressed("node_guard", player_index):
		var available = game_manager.get_available_nodes(player_index)
		if available > 0:
			game_manager.crack_node(player_index, 0)  # Crack first available node
			return true
	
	return false

func _on_blocked(attacker: Node, hit_data: Dictionary) -> void:
	var hitstop = hit_data.get("hitstop_frames", 4)
	var blockstun = hit_data.get("blockstun_frames", 8)
	
	_apply_hit_stop(hitstop)
	state_machine.transition_to("blockstun")
	
	# Pushback
	var kb_dir = Vector2(1 if attacker.global_position.x < global_position.x else -1, 0)
	knockback_velocity = kb_dir * 100
	
	# Meter gain
	game_manager.add_node_meter(player_index, hit_data.get("damage", 0) / 20)
	
	# Effects
	signal_bus.ui_show_hit_spark.emit(global_position, -kb_dir, 0.05)
	signal_bus.play_sound.emit("block", global_position)
	
	emit_signal("hit_blocked", attacker, hit_data)
	signal_bus.character_blocked.emit(attacker, self, hit_data)

func _apply_hit_stop(frames: int) -> void:
	hit_stop_duration = frames / 60.0
	hit_stop_timer = hit_stop_duration
	is_in_hit_stop = true
	Engine.time_scale = 0.0

func _try_node_guard() -> void:
	var available = game_manager.get_available_nodes(player_index)
	if available > 0:
		game_manager.crack_node(player_index, 0)
		# Node guard activates - handled in _check_block
		_play_animation("node_guard")

func _enter_danger() -> void:
	in_danger = true
	emit_signal("danger_state_entered")
	signal_bus.character_entered_danger.emit(self)

func _exit_danger() -> void:
	in_danger = false
	emit_signal("danger_state_exited")
	signal_bus.character_exited_danger.emit(self)

func _die() -> void:
	state_machine.transition_to("dead")
	emit_signal("died")
	signal_bus.character_died.emit(self, null)

func add_node_meter(amount: int) -> void:
	node_meter = min(max_node_meter, node_meter + amount)
	emit_signal("meter_changed", node_meter, max_node_meter)
	signal_bus.node_meter_changed.emit(player_index, node_meter, max_node_meter)

func _on_hurtbox_entered(area: Area2D) -> void:
	# Hurtbox entered by hitbox - handled by hitbox's area_entered
	pass

func _on_hitbox_entered(hit_index: int, area: Area2D) -> void:
	var target = area.get_parent()
	if target == self or target in hit_targets or target in block_targets:
		return
	
	var hit_data = {
		"damage": current_move.damage,
		"knockback": current_move.knockback,
		"hitstop_frames": current_move.hitstop_frames,
		"hitstun_frames": current_move.hitstun_frames,
		"blockstun_frames": current_move.blockstun_frames,
		"guard_type": current_move.guard_type,
		"stun_damage": current_move.stun_meter_damage,
		"is_counter": false,  # Would need frame-perfect check
		"shake": current_move.screen_shake_trauma,
		"sound": current_move.hit_sound
	}
	
	target.apply_hit(self, hit_data)
	hit_targets.append(target)
	
	# Multi-hit: don't hit same target again this move unless multi-hit
	if current_move.hit_count == 1:
		hitboxes_active[hit_index].monitoring = false

func _on_signal_hit(attacker: Node, defender: Node, hit_data: Dictionary) -> void:
	if defender == self:
		# We got hit - handled in apply_hit
		pass

func _on_signal_blocked(attacker: Node, defender: Node, hit_data: Dictionary) -> void:
	if defender == self:
		# We blocked - handled in _on_blocked
		pass

func _on_game_paused() -> void:
	set_process(false)
	set_physics_process(false)

func _on_game_resumed() -> void:
	set_process(true)
	set_physics_process(true)

## Input Buffer Integration

func buffer_input(action: String) -> void:
	input_buffer.buffer_input(action, player_index)

func consume_buffered_input(action: String) -> bool:
	return input_buffer.consume_buffered_input(action, player_index)

func has_buffered_input(action: String) -> bool:
	return input_buffer.has_buffered_input(action, player_index)
