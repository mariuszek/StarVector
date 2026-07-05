extends Node2D

var entity_id: String = ""
var color: Color = Color.CYAN
var radius: float = 40.0
var points: PackedVector2Array = PackedVector2Array()

var target_position: Vector2 = Vector2.ZERO
var target_rotation: float = 0.0

func init_entity(data: Dictionary):
	entity_id = data.id
	color = data.color
	radius = data.radius
	
	# Convert raw coordinate points from server to Vector2 array
	var raw_points = data.points
	var new_points = []
	for p in raw_points:
		new_points.append(Vector2(p.x, p.y))
	# Duplicate the first point at the end to close the polyline
	if new_points.size() > 0:
		new_points.append(new_points[0])
	points = PackedVector2Array(new_points)
	
	position = data.position
	rotation = data.rotation
	target_position = position
	target_rotation = rotation
	sync_entity(data)

func sync_entity(data: Dictionary):
	target_position = data.position
	target_rotation = data.rotation

func _process(delta):
	position = position.lerp(target_position, 0.25)
	rotation = lerp_angle(rotation, target_rotation, 0.25)
	queue_redraw()

func _draw():
	if points.size() > 1:
		# Draw the asteroid outline
		draw_polyline(points, color, 2.0)
		
		# Draw inner vector crater detail
		draw_arc(Vector2.ZERO, radius * 0.4, 0.0, PI * 2.0, 12, Color(color.r, color.g, color.b, 0.4), 1.0)
