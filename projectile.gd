extends Node2D

var entity_id: String = ""
var owner_id: String = ""
var color: Color = Color.CYAN
var velocity: Vector2 = Vector2.ZERO

var target_position: Vector2 = Vector2.ZERO

func init_entity(data: Dictionary):
	entity_id = data.id
	owner_id = data.owner_id
	color = data.color
	velocity = data.velocity
	position = data.position
	target_position = position

func sync_entity(data: Dictionary):
	target_position = data.position
	velocity = data.velocity

func _process(delta):
	# Extrapolate movement using velocity and correct towards server target
	position += velocity * delta
	position = position.lerp(target_position, 0.3)
	queue_redraw()

func _draw():
	# Draw short laser beam segment trailing behind velocity
	var dir = velocity.normalized()
	var trail_length = 22.0
	draw_line(Vector2.ZERO, -dir * trail_length, color, 3.5)
