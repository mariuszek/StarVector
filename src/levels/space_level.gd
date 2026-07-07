## space_level.gd
## The main game level. Handles:
##  - Receiving mouse clicks and converting them to world coordinates.
##  - Spawning/removing the TargetIndicator.
##  - Spawning Projectiles when shoot_requested is emitted.
##  - Wiring the Camera2D to background systems.
##  - Smooth camera follow of the player with look-ahead.
extends Node2D

const TargetIndicatorScene: PackedScene = preload("res://src/entities/target_indicator/target_indicator.tscn")
const ProjectileScene: PackedScene      = preload("res://src/entities/projectile/projectile.tscn")

## How smoothly the camera follows the player (lower = snappier).
@export var camera_smoothing: float = 5.0

## A subtle camera look-ahead in the direction of movement.
@export var look_ahead_distance: float = 60.0

@onready var camera: Camera2D        = $Camera2D
@onready var player: CharacterBody2D = $Player
@onready var starfield: Node2D       = $Starfield
@onready var grid: Node2D            = $InfiniteGrid
@onready var indicators: Node2D      = $Indicators
@onready var projectiles: Node2D     = $Projectiles

var _active_indicator: Node2D = null


func _ready() -> void:
	# Wire background systems to the camera
	if starfield.has_method("set_camera"):
		starfield.call("set_camera", camera)
	if grid.has_method("set_camera"):
		grid.call("set_camera", camera)

	GameSignals.target_selected.connect(_on_target_selected)
	GameSignals.shoot_requested.connect(_on_shoot_requested)


func _unhandled_input(event: InputEvent) -> void:
	# Left-click: emit move target in world coords
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.pressed:
		var world_pos: Vector2 = get_global_mouse_position()
		GameSignals.target_selected.emit(world_pos)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	var look_offset: Vector2 = Vector2.ZERO
	var vc: Node = player.get_node_or_null("VelocityComponent")
	if vc != null:
		var vel = vc.get("velocity")
		if vel is Vector2 and vel.length() > 10.0:
			look_offset = vel.normalized() * look_ahead_distance

	var target_cam_pos: Vector2 = player.global_position + look_offset
	camera.global_position = camera.global_position.lerp(target_cam_pos, camera_smoothing * delta)


func _on_target_selected(world_pos: Vector2) -> void:
	# Remove existing indicator
	if _active_indicator != null and is_instance_valid(_active_indicator):
		_active_indicator.queue_free()

	# Spawn new indicator
	var ind: Node2D = TargetIndicatorScene.instantiate()
	indicators.add_child(ind)
	ind.global_position = world_pos
	_active_indicator = ind


func _on_shoot_requested(origin: Vector2, direction: Vector2, speed: float) -> void:
	var bolt: Node2D = ProjectileScene.instantiate()
	projectiles.add_child(bolt)
	bolt.global_position = origin
	# Set properties via duck typing (class_name not resolvable cross-file at runtime in headless, fine at runtime)
	bolt.set("direction", direction)
	bolt.set("speed", speed)
	# Re-trigger _ready logic for rotation after direction is set
	bolt.rotation = direction.angle() + PI / 2.0
