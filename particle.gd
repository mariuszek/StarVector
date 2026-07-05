extends Node2D

var velocity: Vector2 = Vector2.ZERO
var color: Color = Color.WHITE
var size: float = 2.0
var decay: float = 1.5
var life: float = 1.0
var alpha: float = 1.0

func init_particle(vel: Vector2, col: Color, sz: float, dec: float, lf: float):
	velocity = vel
	color = col
	size = sz
	decay = dec
	life = lf
	alpha = 1.0

func _process(delta):
	position += velocity * delta
	alpha -= decay * delta
	life -= delta
	
	if alpha <= 0.0 or life <= 0.0:
		queue_free()
	else:
		queue_redraw()

func _draw():
	var draw_color = Color(color.r, color.g, color.b, alpha)
	draw_circle(Vector2.ZERO, size, draw_color)
