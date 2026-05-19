extends CharacterBody2D

# ─── Physics ────────────────────────────────────────────────
var gravity: float = 980.0
var jump_velocity: float = -420.0
var move_speed: float = 320.0

# Horizontal friction applied when no key is held
var friction: float = 8.0

# The Y threshold where the player last bounced — used by Main.gd for scoring
var last_bounce_y: float = 0.0

# ─── Signals ────────────────────────────────────────────────
signal landed_on_platform(platform_node)  # emitted when we land on top of a platform

# ─── Built-in ──────────────────────────────────────────────
func _ready():
	last_bounce_y = global_position.y

func _physics_process(delta: float) -> void:
	# 1. Gravity
	velocity.y += gravity * delta

	# 2. Horizontal input
	if Input.is_action_pressed("move_left"):
		velocity.x = -move_speed
	elif Input.is_action_pressed("move_right"):
		velocity.x = move_speed
	else:
		# Friction — smooth stop
		velocity.x = move_toward(velocity.x, 0.0, move_speed * friction * delta)

	# 3. Move and detect collisions
	var was_on_floor = is_on_floor()
	move_and_slide()

	# 4. Landing detection — check every collision this frame
	if not was_on_floor and is_on_floor():
		_on_landed()

	# 5. Screen wrap (horizontal)
	var vp: Vector2 = get_viewport_rect().size
	if global_position.x < -10.0:
		global_position.x = vp.x + 10.0
	elif global_position.x > vp.x + 10.0:
		global_position.x = -10.0

# ─── Landing ────────────────────────────────────────────────
func _on_landed() -> void:
	velocity.y = jump_velocity
	last_bounce_y = global_position.y

	# Find which platform we landed on (so the platform script can react)
	for i in get_slide_collision_count():
		var col: KinematicCollision2D = get_slide_collision(i)
		if col.get_normal().y < 0.0 and col.get_collider() != null:
			landed_on_platform.emit(col.get_collider())
			break
