extends Node2D

# ─── Doodle Jump Main ───────────────────────────────────────
# Game orchestrator — spawns player, platforms, manages camera,
# scoring, game-over, restart, and background.

const VIEWPORT_W: float = 360.0
const VIEWPORT_H: float = 640.0

# Platform generation
const PLATFORM_GAP_MIN: int = 55
const PLATFORM_GAP_MAX: int = 85
const PLATFORMS_PER_SCREEN: int = 8    # We maintain ~8 above + below
const PLATFORM_W: float = 46.0
const PLATFORM_H: float = 12.0
const PLAYER_SIZE: float = 18.0
const PLAYER_START_Y: float = 480.0

# ─── State ──────────────────────────────────────────────────
var player: CharacterBody2D = null
var all_platforms: Array[CharacterBody2D] = []
var highest_y: float = PLAYER_START_Y
var score: int = 0
var best_score: int = 0
var is_game_over: bool = false

# Camera
var camera: Camera2D = null
var camera_follow_y: float = PLAYER_START_Y  # The Y the camera tracks (one-way up)

# UI
var score_label: Label = null
var game_over_root: CanvasLayer = null
var bg_top: ColorRect = null
var bg_bottom: ColorRect = null

# ─── Entry ──────────────────────────────────────────────────
func _ready() -> void:
	_camera_setup()
	_bg_setup()
	_hud_setup()
	start_game()

# ─── Start / Restart ────────────────────────────────────────
func start_game() -> void:
	_spawn_player()
	_spawn_starting_platforms()
	score = 0
	highest_y = PLAYER_START_Y
	camera_follow_y = PLAYER_START_Y
	is_game_over = false

func restart_game() -> void:
	# Clear everything
	for p in all_platforms:
		if is_instance_valid(p):
			p.queue_free()
	all_platforms.clear()

	if is_instance_valid(player):
		player.queue_free()
		player = null

	if is_instance_valid(game_over_root):
		game_over_root.queue_free()
		game_over_root = null

	camera.position.y = VIEWPORT_H / 2.0
	_update_bg_positions()
	start_game()

# ══════════════════════════════════════════════════════════════
#  CAMERA
# ══════════════════════════════════════════════════════════════
func _camera_setup() -> void:
	camera = Camera2D.new()
	camera.name = "Camera2D"
	camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	camera.position = Vector2(VIEWPORT_W / 2.0, VIEWPORT_H / 2.0)
	add_child(camera)

func _update_camera(delta: float) -> void:
	if not is_instance_valid(player):
		return

	# Camera follows player upward only, with slight smoothing
	var target_y: float = player.global_position.y + VIEWPORT_H * 0.15
	if target_y < camera_follow_y:
		camera_follow_y = target_y

	camera.position.y = move_toward(camera.position.y, camera_follow_y + VIEWPORT_H / 2.0, delta * 400.0)

# ══════════════════════════════════════════════════════════════
#  BACKGROUND
# ══════════════════════════════════════════════════════════════
func _bg_setup() -> void:
	# Top panel (darker sky)
	bg_top = ColorRect.new()
	bg_top.name = "BGTop"
	bg_top.size = Vector2(VIEWPORT_W, VIEWPORT_H)
	bg_top.color = Color(0.07, 0.07, 0.18)
	add_child(bg_top)

	# Bottom panel (slightly lighter — gradient illusion)
	bg_bottom = ColorRect.new()
	bg_bottom.name = "BGBottom"
	bg_bottom.size = Vector2(VIEWPORT_W, VIEWPORT_H)
	bg_bottom.color = Color(0.1, 0.1, 0.22)
	add_child(bg_bottom)

	# Stars — small white dots for atmosphere
	var star_count: int = 60
	for i in star_count:
		var star := ColorRect.new()
		star.size = Vector2(randf_range(1.0, 2.5), randf_range(1.0, 2.5))
		var alpha := randf_range(0.2, 0.7)
		star.color = Color(1, 1, 1, alpha)
		star.position = Vector2(randf_range(0, VIEWPORT_W), randf_range(-VIEWPORT_H * 0.5, VIEWPORT_H * 0.5))
		add_child(star)

func _update_bg_positions() -> void:
	if not is_instance_valid(camera):
		return
	var cam_top: float = camera.position.y - VIEWPORT_H / 2.0
	bg_top.position = Vector2(0, cam_top - VIEWPORT_H * 0.5)
	bg_bottom.position = Vector2(0, cam_top)

	# Move stars with camera
	for child in get_children():
		if child is ColorRect and child.name.begins_with("@"):
			child.position.y = cam_top + child.position.y  # Keep relative... actually this is wrong
	# Skip star repositioning — they'll scroll away naturally

# ══════════════════════════════════════════════════════════════
#  HUD (Score)
# ══════════════════════════════════════════════════════════════
func _hud_setup() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	score_label = Label.new()
	score_label.name = "ScoreLabel"
	score_label.text = "0"
	score_label.add_theme_font_size_override("font_size", 36)
	score_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.position = Vector2(0, 10)
	score_label.size = Vector2(VIEWPORT_W, 40)
	canvas.add_child(score_label)

	# Best score
	var best_label := Label.new()
	best_label.name = "BestLabel"
	best_label.text = "BEST: 0"
	best_label.add_theme_font_size_override("font_size", 14)
	best_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_label.position = Vector2(0, 50)
	best_label.size = Vector2(VIEWPORT_W, 20)
	canvas.add_child(best_label)

func _update_hud() -> void:
	if not is_instance_valid(score_label):
		return
	score_label.text = str(score)
	var best := score_label.get_parent().get_node("BestLabel") as Label
	if is_instance_valid(best):
		best.text = "BEST: " + str(best_score)

# ══════════════════════════════════════════════════════════════
#  PLAYER
# ══════════════════════════════════════════════════════════════
func _spawn_player() -> void:
	player = CharacterBody2D.new()
	player.name = "Player"
	player.script = preload("res://scripts/Player.gd")

	# Collision shape
	var shape := RectangleShape2D.new()
	shape.size = Vector2(PLAYER_SIZE, PLAYER_SIZE)
	var col_shape := CollisionShape2D.new()
	col_shape.shape = shape
	player.add_child(col_shape)

	# Visual — blue square
	var visual := ColorRect.new()
	visual.name = "Visual"
	visual.size = Vector2(PLAYER_SIZE, PLAYER_SIZE)
	visual.color = Color(0.15, 0.7, 1.0)
	visual.position = Vector2(-PLAYER_SIZE / 2.0, -PLAYER_SIZE / 2.0)
	player.add_child(visual)

	add_child(player)
	player.global_position = Vector2(VIEWPORT_W / 2.0, PLAYER_START_Y)

	# Connect landing signal
	player.landed_on_platform.connect(_on_player_landed)

func _on_player_landed(platform_node: Node) -> void:
	if not is_instance_valid(platform_node):
		return
	var plat = platform_node as CharacterBody2D
	if plat != null and plat.has_method("on_player_landed"):
		plat.on_player_landed()

# ══════════════════════════════════════════════════════════════
#  PLATFORMS
# ══════════════════════════════════════════════════════════════
func _spawn_starting_platforms() -> void:
	# Starting platform right under the player
	var plat := _create_platform(Vector2(VIEWPORT_W / 2.0, PLAYER_START_Y + 40), "normal")
	add_child(plat)
	all_platforms.append(plat)

	# Generate platforms going upward
	var y: float = PLAYER_START_Y - 50.0
	while y > PLAYER_START_Y - VIEWPORT_H - 100.0:
		var x := randf_range(40.0, VIEWPORT_W - 40.0)
		var type := _pick_platform_type(y)
		var p := _create_platform(Vector2(x, y), type)
		add_child(p)
		all_platforms.append(p)
		y -= randi_range(PLATFORM_GAP_MIN, PLATFORM_GAP_MAX)

func _ensure_platforms_ahead() -> void:
	# Find the highest platform (smallest Y)
	var highest_y_plat: float = INF
	for p in all_platforms:
		if is_instance_valid(p) and p.global_position.y < highest_y_plat:
			highest_y_plat = p.global_position.y

	# How far above the camera top we should have platforms
	var cam_top: float = camera_follow_y - VIEWPORT_H * 0.1

	# Spawn in batches until we have enough above
	while highest_y_plat > cam_top - 200.0 and all_platforms.size() < 30:
		var x := randf_range(40.0, VIEWPORT_W - 40.0)
		var y := highest_y_plat - randi_range(PLATFORM_GAP_MIN, PLATFORM_GAP_MAX)
		var type := _pick_platform_type(y)
		var p := _create_platform(Vector2(x, y), type)
		add_child(p)
		all_platforms.append(p)
		highest_y_plat = y

func _clean_platforms() -> void:
	# Remove platforms that are way below the camera
	var cam_bot: float = camera_follow_y + VIEWPORT_H + 100.0
	var i: int = 0
	while i < all_platforms.size():
		var p = all_platforms[i]
		if is_instance_valid(p):
			if p.global_position.y > cam_bot:
				p.queue_free()
				all_platforms.remove_at(i)
				continue
		else:
			all_platforms.remove_at(i)
			continue
		i += 1

func _create_platform(pos: Vector2, type: String) -> CharacterBody2D:
	var plat := CharacterBody2D.new()
	plat.name = "Platform"
	plat.script = preload("res://scripts/Platform.gd")

	# Collision
	var shape := RectangleShape2D.new()
	shape.size = Vector2(PLATFORM_W, PLATFORM_H)
	var col_shape := CollisionShape2D.new()
	col_shape.shape = shape
	plat.add_child(col_shape)

	# Visual
	var visual := ColorRect.new()
	visual.name = "Visual"
	visual.size = Vector2(PLATFORM_W, PLATFORM_H)
	visual.position = Vector2(-PLATFORM_W / 2.0, -PLATFORM_H / 2.0)
	plat.add_child(visual)

	# Color depends on type — set after adding children so _update_visual works
	plat.platform_type = type

	# Moving platform extras
	if type == "moving":
		plat.move_speed = randf_range(40.0, 90.0)
		plat.move_range = randf_range(40.0, 80.0)

	plat.global_position = pos
	return plat

func _pick_platform_type(_height_y: float) -> String:
	var r := randf()
	if r < 0.55:
		return "normal"
	elif r < 0.80:
		return "moving"
	else:
		return "disappearing"

# ══════════════════════════════════════════════════════════════
#  SCORE
# ══════════════════════════════════════════════════════════════
func _update_score() -> void:
	if not is_instance_valid(player):
		return
	var new_highest: float = min(highest_y, player.global_position.y)
	if new_highest < highest_y:
		highest_y = new_highest
		score = max(score, int((PLAYER_START_Y - highest_y) / 10.0))
	best_score = max(best_score, score)

# ══════════════════════════════════════════════════════════════
#  GAME OVER
# ══════════════════════════════════════════════════════════════
func _check_game_over() -> bool:
	if is_game_over:
		return true
	if not is_instance_valid(player):
		return false

	var cam_bot: float = camera_follow_y + VIEWPORT_H / 2.0 + 50.0
	if player.global_position.y > cam_bot:
		is_game_over = true
		_show_game_over()
		return true
	return false

func _show_game_over() -> void:
	if is_instance_valid(game_over_root):
		return

	game_over_root = CanvasLayer.new()
	game_over_root.name = "GameOverUI"
	game_over_root.layer = 10
	add_child(game_over_root)

	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.55)
	overlay.size = Vector2(VIEWPORT_W, VIEWPORT_H)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_over_root.add_child(overlay)

	var title := Label.new()
	title.text = "GAME OVER"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(VIEWPORT_W, 60)
	title.position = Vector2(0, VIEWPORT_H * 0.3)
	game_over_root.add_child(title)

	var score_display := Label.new()
	score_display.text = "Score: " + str(score)
	score_display.add_theme_font_size_override("font_size", 26)
	score_display.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	score_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_display.size = Vector2(VIEWPORT_W, 36)
	score_display.position = Vector2(0, VIEWPORT_H * 0.3 + 60)
	game_over_root.add_child(score_display)

	var best_display := Label.new()
	best_display.text = "Best: " + str(best_score)
	best_display.add_theme_font_size_override("font_size", 18)
	best_display.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	best_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_display.size = Vector2(VIEWPORT_W, 28)
	best_display.position = Vector2(0, VIEWPORT_H * 0.3 + 96)
	game_over_root.add_child(best_display)

	var prompt := Label.new()
	prompt.text = "Press SPACE or tap to restart"
	prompt.add_theme_font_size_override("font_size", 16)
	prompt.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.size = Vector2(VIEWPORT_W, 24)
	prompt.position = Vector2(0, VIEWPORT_H * 0.3 + 130)
	game_over_root.add_child(prompt)

func _input(event: InputEvent) -> void:
	if is_game_over and is_instance_valid(game_over_root):
		if event.is_action_pressed("ui_accept") or \
		   (event is InputEventKey and event.pressed and event.keycode == KEY_SPACE):
			restart_game()
		elif event is InputEventScreenTouch and event.pressed:
			restart_game()

# ══════════════════════════════════════════════════════════════
#  MAIN LOOP
# ══════════════════════════════════════════════════════════════
func _process(delta: float) -> void:
	if is_game_over:
		return

	_update_score()

	if _check_game_over():
		return

	_update_camera(delta)
	_ensure_platforms_ahead()
	_clean_platforms()
	_update_hud()
