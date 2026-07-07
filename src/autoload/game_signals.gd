## game_signals.gd
## Global signal bus (Autoload singleton).
## Use this instead of direct node references to keep systems decoupled.
## Register new signals here as the game grows.
extends Node

## Emitted when the player left-clicks a world position.
signal target_selected(world_position: Vector2)

## Emitted when the player ship arrives at its target.
signal ship_arrived()

## Emitted when the player fires a weapon.
## origin: world position of the muzzle, direction: normalized fire vector, speed: px/s.
signal shoot_requested(origin: Vector2, direction: Vector2, speed: float)

## Emitted when the game state changes (for future menus/pause).
signal game_state_changed(new_state: String)
