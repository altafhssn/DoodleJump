extends CharacterBody2D

# ─── Platform Types ──────────────────────────────────────────
# "normal"       — static green platform
# "moving"       — slides horizontally, blue
# "disappearing" — breaks when player lands on it, brown
var platform_type: String = "normal":
	set(value):
		platform_type = value
		_update_visual()

# ─── Moving-platform state ──────────────────────────────────
var move_speed: float = 60.0
var move_range: float = 60.0
var move_dir: float = 1.0
var _origin_x: float = 0.0

# ─── Disappearing-platform state ────────────────────────────
var is_breaking: bool = false
var break_timer: float = 0.3

# ─── Visual ──────────────────────────────────────────────
var _visual: ColorRect

# ─── Built-in ──────────────────────────────────────────────
func _ready() -> void:
	_origin_x = global_position.x
	_visual = $Visual
	_update_visual()

func _physics_process(delta: float) -> void:
	match platform_type:
		"moving":
			global_position.x += move_speed * move_dir * delta
			if abs(global_position.x - _origin_x) > move_range:
				move_dir *= -1
		"disappearing":
			if is_breaking:
				break_timer -= delta
				if _visual:
					_visual.modulate.a = clampf(break_timer / 0.3, 0.0, 1.0)
					if break_timer <= 0.0:
						queue_free()

# ─── Called by Main when player lands on this platform ──────
func on_player_landed() -> void:
	if platform_type == "disappearing" and not is_breaking:
		is_breaking = true
		_visual.color = Color(0.6, 0.4, 0.15)  # Darken before fade

# ─── Internal ────────────────────────────────────────────────
func _update_visual() -> void:
	if not is_inside_tree():
		return  # Can't access children until _ready
	
	match platform_type:
		"normal":
			_visual.color = Color(0.25, 0.75, 0.25)  # Green
		"moving":
			_visual.color = Color(0.2, 0.5, 0.9)     # Blue
		"disappearing":
			_visual.color = Color(0.7, 0.45, 0.2)    # Brown
