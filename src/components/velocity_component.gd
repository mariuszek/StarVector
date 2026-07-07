## velocity_component.gd
## Reusable component that manages velocity, acceleration, and damping.
## Attach as a child of any CharacterBody2D or Node2D that needs physics movement.
## The parent must call apply_velocity() in its _physics_process().
class_name VelocityComponent
extends Node

## Maximum movement speed in pixels per second.
@export var max_speed: float = 400.0

## How quickly the entity accelerates toward its desired velocity (lower = smoother).
@export var acceleration: float = 600.0

## Damping factor applied each frame when no steering force is given (0=no damping, 1=instant stop).
@export var damping: float = 2.0

## The current velocity vector. Read/write by parent and steering systems.
var velocity: Vector2 = Vector2.ZERO


## Applies a steering force this frame, clamping to max_speed.
## @param force   - The desired velocity from a steering behavior.
## @param delta   - Physics delta time.
func steer(force: Vector2, delta: float) -> void:
	velocity = velocity.move_toward(force, acceleration * delta)
	velocity = velocity.limit_length(max_speed)


## Applies damping when the entity is at or near its destination.
## @param delta   - Physics delta time.
func apply_damping(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, damping * velocity.length() * delta + 1.0)


## Returns the velocity for use by the parent body's move_and_slide / position update.
func get_velocity() -> Vector2:
	return velocity


## Immediately zero out velocity (e.g., on spawn or teleport).
func reset() -> void:
	velocity = Vector2.ZERO
