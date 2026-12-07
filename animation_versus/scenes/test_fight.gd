extends Node2D

@onready var player1: CharacterBase = $Player1
@onready var player2: CharacterBase = $Player2
@onready var camera: Camera2D = $Camera2D

@onready var signal_bus: SignalBus = SignalBus
@onready var game_manager: GameManager = GameManager
@onready var frame_loader: FrameDataLoader = FrameDataLoader

var debug_draw_hitboxes: bool = true

func _ready() -> void:
	_setup_game()
	_setup_debug()

func _setup_game() -> void:
	# Initialize game manager
	game_manager.initialize_game()
	game_manager.start_match("test_stage", ["tsc", "tsc"], 2)
	
	# Set player indices
	player1.player_index = 0
	player2.player_index = 1
	
	# Connect signals
	signal_bus.character_hit.connect(_on_character_hit)
	signal_bus.character_blocked.connect(_on_character_blocked)
	signal_bus.character_died.connect(_on_character_died)
	signal_bus.ui_update_health.connect(_on_ui_update_health)
	signal_bus.ui_show_hit_spark.connect(_on_ui_show_hit_spark)
	signal_bus.ui_screen_shake.connect(_on_ui_screen_shake)
	signal_bus.ui_hit_stop.connect(_on_ui_hit_stop)

func _setup_debug() -> void:
	Input.map_action("debug_toggle_hitboxes", KEY_F1)
	Input.map_action("debug_reset_round", KEY_F2)
	Input.map_action("debug_spawn_projectile", KEY_F3)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("debug_toggle_hitboxes"):
		debug_draw_hitboxes = not debug_draw_hitboxes
	
	if Input.is_action_just_pressed("debug_reset_round"):
		_reset_round()
	
	if Input.is_action_just_pressed("debug_spawn_projectile"):
		_spawn_test_projectile()
	
	# Camera follow both players
	_update_camera()

func _update_camera() -> void:
	var p1_pos = player1.global_position
	var p2_pos = player2.global_position
	
	# Center camera between players
	var center = (p1_pos + p2_pos) * 0.5
	camera.global_position = center.lerp(camera.global_position, 0.1)
	
	# Zoom based on distance
	var distance = p1_pos.distance_to(p2_pos)
	var target_zoom = clamp(1.5 - distance / 800.0, 0.5, 1.5)
	camera.zoom = camera.zoom.lerp(Vector2(target_zoom, target_zoom), 0.1)

func _reset_round() -> void:
	player1.global_position = Vector2(300, 500)
	player2.global_position = Vector2(980, 500)
	player1.velocity = Vector2.ZERO
	player2.velocity = Vector2.ZERO
	player1.health = player1.max_health
	player2.health = player2.max_health
	player1.node_meter = 0
	player2.node_meter = 0
	player1.pencil_energy = player1.max_pencil_energy
	player2.pencil_energy = player2.max_pencil_energy
	
	game_manager.initialize_game()
	game_manager.start_match("test_stage", ["tsc", "tsc"], 2)

func _spawn_test_projectile() -> void:
	var projectile = PencilEraseProjectile.new()
	projectile.position = player1.global_position + Vector2(50, 0)
	projectile.direction = Vector2.RIGHT
	projectile.speed = 400
	projectile.damage = 100
	add_child(projectile)

func _on_character_hit(attacker: Node, defender: Node, hit_data: Dictionary) -> void:
	print("HIT: ", attacker.name, " -> ", defender.name, " Damage: ", hit_data.get("damage", 0))

func _on_character_blocked(attacker: Node, defender: Node, hit_data: Dictionary) -> void:
	print("BLOCKED: ", attacker.name, " -> ", defender.name)

func _on_character_died(character: Node, killer: Node) -> void:
	print("KO: ", character.name, " killed by ", killer.name if killer else "unknown")
	await get_tree().create_timer(2.0).timeout
	_reset_round()

func _on_ui_update_health(player_index: int, current: int, max_health: int) -> void:
	# Would update UI health bars
	pass

func _on_ui_show_hit_spark(position: Vector2, direction: Vector2, intensity: float) -> void:
	# Spawn hit spark particle
	var spark = HitSpark.new()
	spark.position = position
	spark.direction = direction
	spark.intensity = intensity
	add_child(spark)

func _on_ui_screen_shake(trauma: float) -> void:
	# Apply screen shake to camera
	camera.shake_trauma = trauma

func _on_ui_hit_stop(duration: float) -> void:
	# Handled by Engine.time_scale in character
	pass

## Debug Drawing

func _draw() -> void:
	if not debug_draw_hitboxes:
		return
	
	# Draw hurtboxes
	_draw_hurtbox(player1, Color.GREEN)
	_draw_hurtbox(player2, Color.BLUE)
	
	# Draw active hitboxes
	_draw_active_hitboxes(player1, Color.RED)
	_draw_active_hitboxes(player2, Color.ORANGE)
	
	# Draw collision shapes
	_draw_collision_shape(player1, Color.WHITE)
	_draw_collision_shape(player2, Color.WHITE)

func _draw_hurtbox(character: CharacterBase, color: Color) -> void:
	if character.hurtbox and character.hurtbox.monitoring:
		var shape = character.hurtbox.get_node_or_null("HurtboxShape")
		if shape and shape.shape:
			var global_pos = character.hurtbox.global_position
			var shape_rect = Rect2(-shape.shape.size * 0.5, shape.shape.size)
			draw_rect(shape_rect, color, false, 2)

func _draw_active_hitboxes(character: CharacterBase, color: Color) -> void:
	for hitbox in character.hitboxes_active:
		if hitbox.monitoring:
			var shape = hitbox.get_child(0)
			if shape and shape.shape:
				var global_pos = hitbox.global_position
				var shape_rect = Rect2(-shape.shape.size * 0.5, shape.shape.size)
				draw_rect(shape_rect, color, false, 2)

func _draw_collision_shape(character: CharacterBase, color: Color) -> void:
	var shape = character.get_node_or_null("CollisionShape2D")
	if shape and shape.shape:
		var shape_rect = Rect2(-shape.shape.size * 0.5, shape.shape.size)
		draw_rect(shape_rect, color, false, 1)

## Test Projectile Classes (inline for testing)

class HitSpark extends Node2D:
	var direction: Vector2 = Vector2.RIGHT
	var intensity: float = 1.0
	var timer: float = 0.0
	var max_time: float = 0.2
	
	func _process(delta: float) -> void:
		timer += delta
		if timer >= max_time:
			queue_free()
	
	func _draw() -> void:
		var progress = timer / max_time
		var alpha = 1.0 - progress
		var size = lerp(20.0, 5.0, progress) * intensity
		
		draw_line(Vector2.ZERO, direction * size, Color(1, 1, 0, alpha), 3)
		draw_line(Vector2.ZERO, direction.rotated(PI/4) * size * 0.5, Color(1, 0.5, 0, alpha), 2)
		draw_line(Vector2.ZERO, direction.rotated(-PI/4) * size * 0.5, Color(1, 0.5, 0, alpha), 2)

class PencilEraseProjectile extends Area2D:
	@export var speed: float = 400.0
	@export var damage: int = 100
	var direction: Vector2 = Vector2.RIGHT
	var lifetime: float = 3.0
	
	func _ready() -> void:
		var collision = CollisionShape2D.new()
		var rect = RectangleShape2D.new()
		rect.size = Vector2(32, 16)
		collision.shape = rect
		add_child(collision)
		
		collision_layer = 4
		collision_mask = 2 | 3
		
		area_entered.connect(_on_area_entered)
	
	func _physics_process(delta: float) -> void:
		position += direction * speed * delta
		lifetime -= delta
		if lifetime <= 0:
			queue_free()
	
	func _on_area_entered(area: Area2D) -> void:
		var target = area.get_parent()
		if target is CharacterBase and target != get_parent():
			var hit_data = {
				"damage": damage,
				"knockback": Vector2(100, 50),
				"hitstop_frames": 4,
				"hitstun_frames": 12,
				"blockstun_frames": 8,
				"guard_type": 0,
				"stun_damage": 10.0,
				"sound": "hit_light"
			}
			target.apply_hit(self, hit_data)
			queue_free()

class PencilPlatform extends StaticBody2D:
	@export var lifetime: float = 5.0
	var timer: float = 0.0
	
	func _ready() -> void:
		var collision = CollisionShape2D.new()
		var rect = RectangleShape2D.new()
		rect.size = Vector2(100, 16)
		collision.shape = rect
		add_child(collision)
		
		collision_layer = 1
		collision_mask = 0
	
	func _physics_process(delta: float) -> void:
		timer += delta
		if timer >= lifetime:
			queue_free()
