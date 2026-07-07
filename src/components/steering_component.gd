## steering_component.gd
## Calculates steering behaviors to produce a desired velocity.
## Extend this class to add new behaviors (flee, wander, formation, etc.).
class_name SteeringComponent
extends Node

## The radius at which the entity begins slowing down towards a target.
@export var slowing_radius: float = 120.0

## The minimum distance at which the entity is considered "arrived".
@export var arrival_tolerance: float = 8.0

## Whether the entity has arrived at its target this frame.
var has_arrived: bool = false

## Current navigation target in world space. Set to null when no target exists.
var target_position = null  # Vector2 or null

# Lazy-resolved reference to the sibling VelocityComponent.
var _velocity_component = null


func _ready() -> void:
	_velocity_component = get_parent().get_node("VelocityComponent")


## Computes and applies the "Arrive" steering force for this frame.
## @param owner_position - The current world position of the owning entity.
## @param delta          - Physics delta time.
func process_arrive(owner_position: Vector2, delta: float) -> void:
	var vc = _velocity_component
	if vc == null:
		return

	if target_position == null:
		vc.apply_damping(delta)
		has_arrived = false
		return

	var to_target: Vector2 = target_position - owner_position
	var distance: float = to_target.length()

	if distance <= arrival_tolerance:
		vc.apply_damping(delta)
		has_arrived = true
		return

	has_arrived = false

	# Calculate desired speed: full speed outside slowing radius, ramps down inside.
	var desired_speed: float = vc.max_speed
	if distance < slowing_radius:
		desired_speed = vc.max_speed * (distance / slowing_radius)

	var desired_velocity: Vector2 = to_target.normalized() * desired_speed
	vc.steer(desired_velocity, delta)


## Sets a new navigation target.
func set_target(pos: Vector2) -> void:
	target_position = pos
	has_arrived = false


## Clears the current navigation target.
func clear_target() -> void:
	target_position = null
	has_arrived = false
