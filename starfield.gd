extends Node2D

var star_layers: Array = []
var cam_position: Vector2 = Vector2.ZERO

func _ready():
	var counts = [150, 100, 50]
	var sizes = [1.0, 1.5, 2.2]
	var colors = [
		Color(1, 1, 1),
		Color(0, 0.94, 1.0),
		Color(1, 0, 0.47),
		Color(1, 0.66, 0),
		Color(0.61, 0, 1)
	]
	
	# Generate 3 parallax layers of stars
	for layer in range(3):
		var stars = []
		var count = counts[layer]
		var size_base = sizes[layer]
		
		for i in range(count):
			stars.append({
				"pos": Vector2(randf() * 3000.0, randf() * 3000.0),
				"size": size_base * (0.8 + randf() * 0.4),
				"alpha": 0.3 + randf() * 0.7,
				"color": colors[randi() % colors.size()]
			})
		star_layers.append(stars)

func update_parallax(cam_pos: Vector2):
	cam_position = cam_pos
	queue_redraw()

func _draw():
	var view_size = get_viewport_rect().size
	var center_offset = view_size / 2.0
	var factors = [0.12, 0.3, 0.6]
	
	for layer in range(3):
		var factor = factors[layer]
		
		for star in star_layers[layer]:
			# Calculate position relative to camera including parallax factor
			var rel_pos = star.pos - cam_position * factor
			
			# Wrap coordinates within virtual map boundaries [-1500, 1500] around view center
			var wrapped_x = wrapf(rel_pos.x, -1500.0, 1500.0)
			var wrapped_y = wrapf(rel_pos.y, -1500.0, 1500.0)
			
			var draw_pos = Vector2(wrapped_x, wrapped_y) + center_offset
			
			var color = star.color
			color.a = star.alpha
			draw_circle(draw_pos, star.size, color)
