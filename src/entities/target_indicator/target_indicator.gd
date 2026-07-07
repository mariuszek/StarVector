## target_indicator.gd
## A neon crosshair/ring that spawns at the click location and fades out on arrival.
class_name TargetIndicator
extends Node2D

## How fast the indicator pulses (radians per second).
const PULSE_SPEED: float = 3.5
## Outer ring radius.
const RING_RADIUS: float = 18.0
## Crosshair arm length.
const CROSS_ARM: float = 10.0
## Neon green color for the indicator.
const COLOR_ACTIVE: Color = Color(0.0, 1.0, 0.5, 1.0)

var _time: float = 0.0
var _fade_alpha: float = 1.0
var _fading: bool = false


func _ready() -> void:
	# Connect to arrival signal to fade out automatically
	GameSignals.ship_arrived.connect(_on_ship_arrived)


func _process(delta: float) -> void:
	_time += delta

	if _fading:
		_fade_alpha = move_toward(_fade_alpha, 0.0, delta * 3.0)
		if _fade_alpha <= 0.0:
			queue_free()
			return

	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.6 + 0.4 * sin(_time * PULSE_SPEED)
	var alpha: float = _fade_alpha * pulse
	var color: Color = Color(COLOR_ACTIVE.r, COLOR_ACTIVE.g, COLOR_ACTIVE.b, alpha)
	var color_dim: Color = Color(COLOR_ACTIVE.r, COLOR_ACTIVE.g, COLOR_ACTIVE.b, alpha * 0.4)

	# Outer pulsing ring
	var ring_r: float = RING_RADIUS * (0.9 + 0.1 * pulse)
	draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 48, color, 1.5, true)

	# Rotating dashes on ring
	var dash_count: int = 4
	for i in range(dash_count):
		var angle: float = (TAU / dash_count * i) + _time * 1.2
		var inner: Vector2 = Vector2(cos(angle), sin(angle)) * (ring_r + 3.0)
		var outer: Vector2 = Vector2(cos(angle), sin(angle)) * (ring_r + 9.0)
		draw_line(inner, outer, color, 1.5, true)

	# Crosshair arms
	draw_line(Vector2(-CROSS_ARM, 0), Vector2(-4, 0), color_dim, 1.2, true)
	draw_line(Vector2(4, 0), Vector2(CROSS_ARM, 0), color_dim, 1.2, true)
	draw_line(Vector2(0, -CROSS_ARM), Vector2(0, -4), color_dim, 1.2, true)
	draw_line(Vector2(0, 4), Vector2(0, CROSS_ARM), color_dim, 1.2, true)

	# Center dot
	draw_circle(Vector2.ZERO, 2.0, color)


## Starts the fade-out sequence.
func start_fade() -> void:
	_fading = true


func _on_ship_arrived() -> void:
	start_fade()
