extends CharacterBase
class_name TSC

## TSC (The Second Coming) - All-Rounder
## Unique Mechanic: Pencil Tool - Draw temporary platforms/walls

@export var pencil_tool: PencilTool = null
@export var max_pencil_energy: float = 100.0
var pencil_energy: float = 100.0

@onready var pencil_draw_area: Area2D = $PencilDrawArea

func _ready() -> void:
	super._ready()
	_setup_tsc_states()
	pencil_energy = max_pencil_energy

func _setup_tsc_states() -> void:
	# Override state callbacks for TSC-specific behavior
	state_machine.register_state("pencil_draw", Callable(self, "_enter_pencil_draw"), Callable(self, "_exit_pencil_draw"), Callable(self, "_update_pencil_draw"))
	state_machine.register_state("pencil_erase", Callable(self, "_enter_pencil_erase"), Callable(self, "_exit_pencil_erase"), Callable(self, "_update_pencil_erase"))

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_update_pencil_energy(delta)
	_process_pencil_tool(delta)

func _update_pencil_energy(delta: float) -> void:
	# Regenerate pencil energy
	if pencil_energy < max_pencil_energy:
		pencil_energy = min(max_pencil_energy, pencil_energy + delta * 10.0)

func _process_pencil_tool(delta: float) -> void:
	if pencil_tool and pencil_tool.active:
		pencil_tool.update(delta)
		pencil_energy -= delta * 5.0
		if pencil_energy <= 0:
			pencil_tool.deactivate()

func _check_move_inputs() -> void:
	super._check_move_inputs()
	
	# Pencil tool input
	if input_manager.is_action_just_pressed("special", player_index) and pencil_energy > 20:
		if input_manager.get_vector_2d(player_index).x != 0:
			_try_start_move("236S")  # Pencil draw platform
		else:
			_try_start_move("214S")  # Pencil erase

func _enter_pencil_draw() -> void:
	if pencil_tool:
		pencil_tool.activate_draw_mode()

func _exit_pencil_draw() -> void:
	if pencil_tool:
		pencil_tool.deactivate()

func _update_pencil_draw(delta: float) -> void:
	pass

func _enter_pencil_erase() -> void:
	if pencil_tool:
		pencil_tool.activate_erase_mode()

func _exit_pencil_erase() -> void:
	if pencil_tool:
		pencil_tool.deactivate()

func _update_pencil_erase(delta: float) -> void:
	pass

## Override move starting for pencil-specific moves

func _start_move(move_data: MoveData) -> void:
	# Handle pencil-specific move logic
	if move_data.animation_name == "236S":
		# Pencil draw platform
		_spawn_pencil_platform()
	elif move_data.animation_name == "214S":
		# Pencil erase projectile
		_spawn_pencil_erase()
	
	super._start_move(move_data)

func _spawn_pencil_platform() -> void:
	# Create a temporary platform at pencil position
	var platform = PencilPlatform.new()
	platform.position = global_position + Vector2(50 * (1 if facing_right else -1), 0)
	platform.lifetime = 5.0
	get_parent().add_child(platform)

func _spawn_pencil_erase() -> void:
	# Create erase projectile
	var projectile = PencilEraseProjectile.new()
	projectile.position = global_position
	projectile.direction = Vector2(1 if facing_right else -1, 0)
	projectile.speed = 400
	projectile.damage = 100
	get_parent().add_child(projectile)

## Pencil Tool Class (internal)

class PencilTool:
	var active: bool = false
	var mode: String = ""  # "draw" or "erase"
	var drawn_objects: Array[Node] = []
	
	func activate_draw_mode() -> void:
		active = true
		mode = "draw"
	
	func activate_erase_mode() -> void:
		active = true
		mode = "erase"
	
	func deactivate() -> void:
		active = false
		mode = ""
	
	func update(delta: float) -> void:
		if mode == "draw":
			# Could draw continuous line
			pass
		elif mode == "erase":
			# Erase projectiles in area
			pass

## Pencil Platform Class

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

## Pencil Erase Projectile Class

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
		collision_mask = 2 | 3 | 4  # Hurtbox, Hitbox, Projectile
		
		area_entered.connect(_on_area_entered)
	
	func _physics_process(delta: float) -> void:
		position += direction * speed * delta
		lifetime -= delta
		if lifetime <= 0:
			queue_free()
	
	func _on_area_entered(area: Area2D) -> void:
		var target = area.get_parent()
		if target is CharacterBase:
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
		elif target is PencilPlatform:
			target.queue_free()
			queue_free()
		elif target is PencilEraseProjectile:
			target.queue_free()
			queue_free()
