extends Node2D

var radius: float = 20.0
var alpha: float = 1.0
var color: Color = Color.CYAN

func _ready():
	radius = get_meta("radius", 20.0)
	alpha = get_meta("alpha", 1.0)
	color = get_meta("color", Color.CYAN)

func _process(delta):
	radius -= 30.0 * delta
	alpha -= 1.8 * delta
	
	if alpha <= 0.0 or radius <= 2.0:
		queue_free()
	else:
		queue_redraw()

func _draw():
	var draw_color = Color(color.r, color.g, color.b, alpha)
	
	# Draw circle outline
	draw_arc(Vector2.ZERO, radius, 0.0, PI * 2.0, 32, draw_color, 2.0)
	
	# Draw inward tick lines
	var tick_len = 6.0
	# Left tick
	draw_line(Vector2(-radius, 0.0), Vector2(-radius + tick_len, 0.0), draw_color, 2.0)
	# Right tick
	draw_line(Vector2(radius, 0.0), Vector2(radius - tick_len, 0.0), draw_color, 2.0)
	# Top tick
	draw_line(Vector2(0.0, -radius), Vector2(0.0, -radius + tick_len), draw_color, 2.0)
	# Bottom tick
	draw_line(Vector2(0.0, radius), Vector2(0.0, radius - tick_len), draw_color, 2.0)
