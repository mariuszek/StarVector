## player.gd
## The player-controlled spaceship.
## - Left-click  : move to position (Arrive steering)
## - Right-click : fire toward cursor
## - Space       : fire toward current facing direction
class_name Player
extends CharacterBody2D

# ── Colors ──────────────────────────────────────────────────────────────────
const COLOR_HULL: Color    = Color(0.0, 0.93, 1.0, 1.0)   # Cyan hull
const COLOR_WING: Color    = Color(0.48, 0.18, 1.0, 1.0)  # Purple wings
const COLOR_ENGINE: Color  = Color(0.0, 0.7, 1.0, 1.0)    # Engine ring
const COLOR_COCKPIT: Color = Color(1.0, 1.0, 1.0, 0.85)   # White cockpit

# Muzzle flash state
const COLOR_FLASH: Color   = Color(1.0, 0.95, 0.4, 1.0)   # Yellow flash
var _muzzle_flash_timer: float = 0.0
const MUZZLE_FLASH_DURATION: float = 0.07

# ── Ship geometry (local space, nose points up = -Y) ────────────────────────
const NOSE: Vector2    = Vector2(0, -28)
const TAIL_L: Vector2  = Vector2(-18, 22)
const TAIL_R: Vector2  = Vector2(18, 22)
const TAIL_C: Vector2  = Vector2(0, 14)
const WING_L1: Vector2 = Vector2(-6, -4)
const WING_L2: Vector2 = Vector2(-22, 12)
const WING_R1: Vector2 = Vector2(6, -4)
const WING_R2: Vector2 = Vector2(22, 12)

const WIDTH_HULL: float   = 2.0
const WIDTH_WING: float   = 1.5
const WIDTH_ENGINE: float = 1.5

# ── Rotation ─────────────────────────────────────────────────────────────────
@export var rotation_speed: float = 3.5

# ── Node references (untyped to avoid cross-file class_name issues in headless) ──
var _vel_node = null
var _steer_node = null
var _weapon_node = null

@onready var exhaust_particles: CPUParticles2D = $ExhaustParticles

var _is_moving: bool = false


func _ready() -> void:
	_vel_node    = $VelocityComponent
	_steer_node  = $SteeringComponent
	_weapon_node = $WeaponComponent
	GameSignals.target_selected.connect(_on_target_selected)


func _unhandled_input(event: InputEvent) -> void:
	# Right-click: fire toward cursor in world space
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_RIGHT \
			and event.pressed:
		_fire_toward(get_global_mouse_position())
		get_viewport().set_input_as_handled()

	# Space: fire forward (along ship's current facing)
	if event is InputEventKey \
			and event.keycode == KEY_SPACE \
			and event.pressed \
			and not event.echo:
		var forward: Vector2 = Vector2(0, -1).rotated(rotation)
		_fire_toward(global_position + forward * 100.0)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var vc = _vel_node
	var sc = _steer_node

	if sc == null or vc == null:
		return

	# Update steering
	sc.process_arrive(global_position, delta)

	# Smooth rotation toward movement direction
	var vel: Vector2 = vc.get_velocity()
	if vel.length_squared() > 100.0:
		var desired_angle: float = vel.angle() + PI / 2.0
		rotation = lerp_angle(rotation, desired_angle, rotation_speed * delta)

	# Check arrival
	if sc.has_arrived and _is_moving:
		_is_moving = false
		exhaust_particles.emitting = false
		GameSignals.ship_arrived.emit()

	# Move
	velocity = vc.get_velocity()
	move_and_slide()
	vc.velocity = velocity

	# Drive exhaust particles by speed
	var speed_ratio: float = velocity.length() / vc.max_speed
	exhaust_particles.amount_ratio = clamp(speed_ratio, 0.05, 1.0)

	# Tick muzzle flash
	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer -= delta

	queue_redraw()


func _draw() -> void:
	var show_flash: bool = _muzzle_flash_timer > 0.0

	# ── Hull outline ──────────────────────────────────────────────────────────
	var hull_color: Color = COLOR_FLASH if show_flash else COLOR_HULL
	var hull_pts: PackedVector2Array = PackedVector2Array([NOSE, TAIL_L, TAIL_C, TAIL_R, NOSE])
	draw_polyline(hull_pts, hull_color, WIDTH_HULL, true)

	# ── Wing strakes ─────────────────────────────────────────────────────────
	draw_line(WING_L1, WING_L2, COLOR_WING, WIDTH_WING, true)
	draw_line(WING_R1, WING_R2, COLOR_WING, WIDTH_WING, true)

	# ── Engine arc ────────────────────────────────────────────────────────────
	draw_arc(Vector2(0, 16), 7.0, -PI * 0.9, PI * 0.9 + PI, 20, COLOR_ENGINE, WIDTH_ENGINE, true)

	# ── Cockpit ───────────────────────────────────────────────────────────────
	draw_arc(Vector2(0, -10), 5.0, 0.0, TAU, 16, COLOR_COCKPIT, 1.2, true)

	# ── Muzzle flash ─────────────────────────────────────────────────────────
	if show_flash:
		var flash_alpha: float = _muzzle_flash_timer / MUZZLE_FLASH_DURATION
		var flash_col: Color = Color(COLOR_FLASH.r, COLOR_FLASH.g, COLOR_FLASH.b, flash_alpha)
		draw_circle(Vector2(0, -30), 5.0 * flash_alpha, flash_col)


# ── Helpers ────────────────────────────────────────────────────────────────────

func _fire_toward(world_target: Vector2) -> void:
	if _weapon_node == null:
		return
	var direction: Vector2 = (world_target - global_position).normalized()
	var fired: bool = _weapon_node.try_fire(self, direction)
	if fired:
		_muzzle_flash_timer = MUZZLE_FLASH_DURATION


func _on_target_selected(world_pos: Vector2) -> void:
	if _steer_node != null:
		_steer_node.set_target(world_pos)
	_is_moving = true
	exhaust_particles.emitting = true
