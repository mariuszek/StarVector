## infinite_grid.gd
## Draws a scrolling neon grid in screen-space anchored to the camera position.
## The grid tiles infinitely as the camera moves — no world-space bounds.
class_name InfiniteGrid
extends Node2D

## Spacing between grid lines in world units.
@export var cell_size: float = 80.0

## Primary grid line color.
@export var color_major: Color = Color(0.3, 0.1, 0.6, 0.35)

## Secondary (subdivision) grid line color.
@export var color_minor: Color = Color(0.2, 0.06, 0.4, 0.18)

## Draw a subdivided minor grid every N major lines.
@export var minor_subdivisions: int = 4

## Reference to the Camera2D to read its offset.
var _camera: Camera2D = null


func _ready() -> void:
	# Will be assigned by the level after scene is ready.
	pass


func set_camera(cam: Camera2D) -> void:
	_camera = cam


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _camera == null:
		return

	var viewport_size: Vector2 = get_viewport_rect().size
	var cam_offset: Vector2    = _camera.get_screen_center_position()
	var half_vp: Vector2       = viewport_size * 0.5

	# World-space visible rect
	var world_left:   float = cam_offset.x - half_vp.x - cell_size
	var world_right:  float = cam_offset.x + half_vp.x + cell_size
	var world_top:    float = cam_offset.y - half_vp.y - cell_size
	var world_bottom: float = cam_offset.y + half_vp.y + cell_size

	var minor_size: float = cell_size / minor_subdivisions

	# Draw minor vertical lines
	var x: float = floor(world_left / minor_size) * minor_size
	while x <= world_right:
		var is_major: bool = is_zero_approx(fmod(x, cell_size))
		var col: Color = color_major if is_major else color_minor
		var w: float   = 1.2 if is_major else 0.7
		draw_line(Vector2(x, world_top), Vector2(x, world_bottom), col, w)
		x += minor_size

	# Draw minor horizontal lines
	var y: float = floor(world_top / minor_size) * minor_size
	while y <= world_bottom:
		var is_major: bool = is_zero_approx(fmod(y, cell_size))
		var col: Color = color_major if is_major else color_minor
		var w: float   = 1.2 if is_major else 0.7
		draw_line(Vector2(world_left, y), Vector2(world_right, y), col, w)
		y += minor_size
