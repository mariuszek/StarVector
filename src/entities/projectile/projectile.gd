## projectile.gd
## A fast-moving neon laser bolt fired by the player (or future enemies).
## Drawn procedurally: a glowing elongated line in local space.
## Auto-destroys after `lifetime` seconds.
class_name Projectile
extends Node2D

## How long the bolt lives before self-destructing (seconds).
@export var lifetime: float = 2.2

## Color of the bolt core.
@export var color_core: Color = Color(1.0, 0.9, 0.2, 1.0)   # Hot yellow

## Color of the outer glow trail.
@export var color_glow: Color = Color(1.0, 0.5, 0.0, 0.6)   # Orange

## Movement speed in pixels/second (set by WeaponComponent via spawn).
var speed: float = 900.0

## Movement direction (normalized world-space vector, set on spawn).
var direction: Vector2 = Vector2.UP

var _age: float = 0.0

# Bolt geometry in local space (nose toward -Y before rotation)
const BOLT_HALF_LEN: float = 14.0
const BOLT_HALF_W: float   = 2.0


func _ready() -> void:
	# Rotate visual to match direction
	rotation = direction.angle() + PI / 2.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return

	global_position += direction * speed * delta
	queue_redraw()


func _draw() -> void:
	# Fade out near end of lifetime
	var alpha: float = clamp(1.0 - (_age / lifetime) * 1.5, 0.0, 1.0)

	var core: Color = Color(color_core.r, color_core.g, color_core.b, alpha)
	var glow: Color = Color(color_glow.r, color_glow.g, color_glow.b, alpha * 0.5)

	# Outer glow (wide, semi-transparent)
	draw_line(Vector2(0, -BOLT_HALF_LEN - 4), Vector2(0, BOLT_HALF_LEN + 4),
			glow, BOLT_HALF_W * 3.5, true)

	# Core (narrow, bright)
	draw_line(Vector2(0, -BOLT_HALF_LEN), Vector2(0, BOLT_HALF_LEN),
			core, BOLT_HALF_W, true)

	# Tip bright cap
	draw_circle(Vector2(0, -BOLT_HALF_LEN), BOLT_HALF_W * 0.8, core)
