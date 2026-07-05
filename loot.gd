extends Node2D

var entity_id: String = ""
var color: Color = Color.html("#ffd700") # neon gold
var rotation_speed: float = 0.0

var target_position: Vector2 = Vector2.ZERO
var target_rotation: float = 0.0

func init_entity(data: Dictionary):
	entity_id = data.id
	color = data.color
	position = data.position
	rotation = data.rotation
	rotation_speed = data.rotation_speed
	target_position = position
	target_rotation = rotation
	sync_entity(data)

func sync_entity(data: Dictionary):
	target_position = data.position
	target_rotation = data.rotation
	rotation_speed = data.rotation_speed

func _process(delta):
	position = position.lerp(target_position, 0.25)
	rotation = lerp_angle(rotation, target_rotation, 0.25)
	queue_redraw()

func _draw():
	# Draw glowing neon diamond shard
	var points = PackedVector2Array([
		Vector2(0.0, -8.0),
		Vector2(5.0, 0.0),
		Vector2(0.0, 8.0),
		Vector2(-5.0, 0.0),
		Vector2(0.0, -8.0)
	])
	draw_polyline(points, color, 1.5)
