extends Node2D

var entity_id: String = ""
var pilot_name: String = ""
var color: Color = Color.MAGENTA
var velocity: Vector2 = Vector2.ZERO
var speed: float = 0.0

var shield: float = 100.0
var max_shield: float = 100.0
var energy: float = 100.0
var max_energy: float = 100.0

var thrusting: bool = false

var target_position: Vector2 = Vector2.ZERO
var target_rotation: float = 0.0

func init_entity(data: Dictionary):
	entity_id = data.id
	pilot_name = data.name
	color = data.color
	position = data.position
	rotation = data.heading
	target_position = position
	target_rotation = rotation
	sync_entity(data)

func sync_entity(data: Dictionary):
	target_position = data.position
	target_rotation = data.heading
	velocity = data.velocity
	speed = data.speed
	shield = data.shield
	max_shield = data.max_shield
	energy = data.energy
	max_energy = data.max_energy
	thrusting = data.is_thrusting

func is_thrusting() -> bool:
	return thrusting

func _process(delta):
	position = position.lerp(target_position, 0.25)
	rotation = lerp_angle(rotation, target_rotation, 0.25)
	queue_redraw()

func _draw():
	var size = 18.0
	
	# Draw vector ship body (triangle fighter style)
	var points = PackedVector2Array([
		Vector2(size * 1.5, 0.0),
		Vector2(-size, -size * 0.9),
		Vector2(-size * 0.4, -size * 0.35),
		Vector2(-size * 0.4, size * 0.35),
		Vector2(-size, size * 0.9),
		Vector2(size * 1.5, 0.0)
	])
	
	draw_polyline(points, color, 2.5)
	
	# Hull internal accent lines
	draw_line(Vector2(size * 0.5, 0.0), Vector2(-size * 0.3, -size * 0.4), color, 2.5)
	draw_line(Vector2(size * 0.5, 0.0), Vector2(-size * 0.3, size * 0.4), color, 2.5)
	
	# Engine fire visual
	if thrusting:
		var fire_length = 12.0 + randf() * 12.0
		var fire_points = PackedVector2Array([
			Vector2(-size * 0.4, -size * 0.2),
			Vector2(-size * 0.4 - fire_length, 0.0),
			Vector2(-size * 0.4, size * 0.2),
			Vector2(-size * 0.4, -size * 0.2)
		])
		draw_polyline(fire_points, Color(1.0, 0.66, 0.0), 2.0)
		
	# Draw Text Names & Health bars in non-rotated screen space
	draw_ui_overlay(size)

func draw_ui_overlay(size: float):
	draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)
	
	var font = ThemeDB.fallback_font
	
	# 1. Pilot Name text (greyed out slightly)
	draw_string(font, Vector2(-100, -28), pilot_name, HORIZONTAL_ALIGNMENT_CENTER, 200, 10, Color(0.8, 0.8, 0.85, 0.8))
	
	# 2. Status Bars
	var bar_w = 32.0
	var bar_h = 3.0
	var bar_y = 24.0
	
	# Background slots
	draw_rect(Rect2(-bar_w / 2, bar_y, bar_w, bar_h), Color(0.08, 0.08, 0.12, 0.6))
	draw_rect(Rect2(-bar_w / 2, bar_y + 5, bar_w, bar_h), Color(0.08, 0.08, 0.12, 0.6))
	
	# Shield fill
	var shield_pct = clamp(shield / max_shield, 0.0, 1.0)
	var shield_color = Color(0.22, 1.0, 0.08) if shield > 25.0 else Color(1.0, 0.0, 0.24)
	draw_rect(Rect2(-bar_w / 2, bar_y, bar_w * shield_pct, bar_h), shield_color)
	
	# Energy fill
	var energy_pct = clamp(energy / max_energy, 0.0, 1.0)
	var energy_color = Color(0.0, 0.94, 1.0)
	draw_rect(Rect2(-bar_w / 2, bar_y + 5, bar_w * energy_pct, bar_h), energy_color)
