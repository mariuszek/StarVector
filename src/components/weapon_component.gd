## weapon_component.gd
## Manages fire rate, cooldown, and emits shoot_requested via the signal bus.
## Attach as a child of any entity that can shoot.
## To extend: add burst fire, spread, overheating, ammo, etc.
class_name WeaponComponent
extends Node

## Shots fired per second.
@export var fire_rate: float = 6.0

## Speed of each projectile in pixels/second.
@export var projectile_speed: float = 900.0

## Offset from the owner's origin where the projectile spawns (local space).
## Positive Y is down in Godot, ship nose is at -Y.
@export var muzzle_offset: Vector2 = Vector2(0.0, -32.0)

## Whether the weapon is currently allowed to fire (e.g., false while reloading).
var can_fire: bool = true

var _cooldown: float = 0.0


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
		if _cooldown < 0.0:
			_cooldown = 0.0


## Attempt to fire in a given world-space direction.
## Returns true if a shot was fired this call.
func try_fire(owner_node: Node2D, direction: Vector2) -> bool:
	if not can_fire or _cooldown > 0.0:
		return false
	if direction.is_zero_approx():
		return false

	_cooldown = 1.0 / fire_rate

	# Compute muzzle world position by rotating the local offset by the owner's rotation
	var muzzle_world: Vector2 = owner_node.global_position \
		+ muzzle_offset.rotated(owner_node.rotation)

	GameSignals.shoot_requested.emit(muzzle_world, direction.normalized(), projectile_speed)
	return true
