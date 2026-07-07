## starfield.gd
## A procedurally drawn starfield that parallax-scrolls with the camera.
## Stars are randomly distributed and wrap around the visible area.
class_name Starfield
extends Node2D

## Number of stars to render.
@export var star_count: int = 180

## Parallax factor: 0 = stationary, 1 = moves with world. Keep it low for depth.
@export var parallax_factor: float = 0.15

## Maximum star radius in pixels.
@export var max_star_size: float = 2.2

## Seed for reproducible star placement.
@export var rng_seed: int = 42

# Internal star data: position (0..1 normalized), brightness, size
var _stars: Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _camera: Camera2D = null


func _ready() -> void:
	_rng.seed = rng_seed
	_generate_stars()


func _generate_stars() -> void:
	_stars.clear()
	for i in range(star_count):
		_stars.append({
			"pos": Vector2(_rng.randf(), _rng.randf()),
			"brightness": _rng.randf_range(0.4, 1.0),
			"size": _rng.randf_range(0.5, max_star_size),
			"hue": _rng.randf_range(0.55, 0.68),  # Blue-ish hues
		})


func set_camera(cam: Camera2D) -> void:
	_camera = cam


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _camera == null:
		return

	var vp_size: Vector2 = get_viewport_rect().size
	var cam_pos: Vector2 = _camera.get_screen_center_position() * parallax_factor

	for star in _stars:
		# Map normalized position to screen, offset by parallax camera scroll
		var scroll: Vector2 = Vector2(fmod(cam_pos.x, vp_size.x), fmod(cam_pos.y, vp_size.y))
		var raw: Vector2 = star["pos"] * vp_size - scroll
		# Wrap within screen
		var sx: float = fmod(raw.x + vp_size.x * 2.0, vp_size.x)
		var sy: float = fmod(raw.y + vp_size.y * 2.0, vp_size.y)
		var screen_pos: Vector2 = _camera.get_screen_center_position() \
			+ Vector2(sx, sy) - vp_size * 0.5

		var b: float = star["brightness"]
		var col: Color = Color.from_hsv(star["hue"], 0.3, b, b * 0.9)
		draw_circle(screen_pos, star["size"], col)
