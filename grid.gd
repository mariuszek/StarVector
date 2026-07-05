extends Node2D

const GRID_SPACING = 250.0
const WIDTH = 3000.0
const HEIGHT = 3000.0

var dash_offset: float = 0.0

func _process(delta):
	dash_offset -= 40.0 * delta
	queue_redraw()

func _draw():
	# 1. Draw Space Grid
	var grid_color = Color(0.07, 0.07, 0.16)
	
	# Vertical grid lines
	for x in range(0, int(WIDTH) + 1, int(GRID_SPACING)):
		draw_line(Vector2(x, 0), Vector2(x, HEIGHT), grid_color, 1.0)
		
	# Horizontal grid lines
	for y in range(0, int(HEIGHT) + 1, int(GRID_SPACING)):
		draw_line(Vector2(0, y), Vector2(WIDTH, y), grid_color, 1.0)
		
	# 2. Draw Boundaries Walls
	var wall_color = Color(1.0, 0.0, 0.24) # neon red/magenta
	draw_rect(Rect2(0, 0, WIDTH, HEIGHT), wall_color, false, 3.0)
	
	# Corner crosshairs (length 60)
	var size = 60.0
	# Top Left
	draw_line(Vector2(0, size), Vector2(0, 0), wall_color, 3.0)
	draw_line(Vector2(0, 0), Vector2(size, 0), wall_color, 3.0)
	# Top Right
	draw_line(Vector2(WIDTH, size), Vector2(WIDTH, 0), wall_color, 3.0)
	draw_line(Vector2(WIDTH, 0), Vector2(WIDTH - size, 0), wall_color, 3.0)
	# Bottom Left
	draw_line(Vector2(0, HEIGHT - size), Vector2(0, HEIGHT), wall_color, 3.0)
	draw_line(Vector2(0, HEIGHT), Vector2(size, HEIGHT), wall_color, 3.0)
	# Bottom Right
	draw_line(Vector2(WIDTH, HEIGHT - size), Vector2(WIDTH, HEIGHT), wall_color, 3.0)
	draw_line(Vector2(WIDTH, HEIGHT), Vector2(WIDTH - size, HEIGHT), wall_color, 3.0)
	
	# 3. Draw Local Player Navigation Waypoint
	var local_ship = get_local_ship_data()
	if local_ship != null and local_ship.get("target_position") != null:
		var from = local_ship.position
		var to = local_ship.target_position
		var color = local_ship.color
		
		# Draw dashed line path
		draw_dashed_line(from, to, Color(color.r, color.g, color.b, 0.5), 1.5, 8.0)
		
		# Target point indicators
		draw_arc(to, 6.0, 0.0, PI * 2.0, 16, Color(color.r, color.g, color.b, 0.8), 1.5)
		draw_circle(to, 1.5, color)

func get_local_ship_data() -> Dictionary:
	for ship in Global.ships:
		if ship.id == Global.local_player_id:
			return ship
	return {}
