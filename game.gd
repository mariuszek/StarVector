extends Control

@onready var camera = $SubViewportContainer/SubViewport/Camera2D
@onready var entities_container = $SubViewportContainer/SubViewport/Entities
@onready var starfield_bg = $SubViewportContainer/SubViewport/Starfield
@onready var grid_bg = $SubViewportContainer/SubViewport/Grid

# UI elements
@onready var ping_label = $HUD/NetworkStats/VBox/PingRow/Value
@onready var ships_label = $HUD/NetworkStats/VBox/ShipsRow/Value
@onready var obs_label = $HUD/NetworkStats/VBox/ObsRow/Value

@onready var speed_label = $HUD/Telemetry/VBox/SpeedRow/ValueContainer/Val
@onready var coords_label = $HUD/Telemetry/VBox/CoordsRow/ValueContainer/Val
@onready var shield_bar = $HUD/Telemetry/VBox/ShieldBarContainer/ProgressBar
@onready var shield_pct = $HUD/Telemetry/VBox/ShieldBarContainer/Header/Percent
@onready var energy_bar = $HUD/Telemetry/VBox/EnergyBarContainer/ProgressBar
@onready var energy_pct = $HUD/Telemetry/VBox/EnergyBarContainer/Header/Percent

@onready var warning_banner = $HUD/WarningBanner
@onready var chat_log = $HUD/CommsBox/VBox/MessageList
@onready var chat_input = $HUD/CommsBox/VBox/HBox/LineEdit

# Node script cache
var player_ship_script = preload("res://player_ship.gd")
var bot_ship_script = preload("res://bot_ship.gd")
var obstacle_script = preload("res://obstacle.gd")
var projectile_script = preload("res://projectile.gd")
var loot_script = preload("res://loot.gd")
var particle_script = preload("res://particle.gd")

# Maps entity ID string to their Node2D representation: { id: Node2D }
var entity_nodes: Dictionary = {}
var particles: Array = []
var click_markers: Array = []

var is_chat_focused: bool = false
var last_shield: float = 100.0

func _ready():
	Global.game_state_received.connect(_on_game_state_received)
	Global.chat_msg_received.connect(_on_chat_msg_received)
	
	# Initial UI state
	warning_banner.visible = false
	chat_log.text = "[color=#8c8da0]SECURE COMMUNICATIONS CONNECTED...[/color]\n"
	
	# Focus camera in center initially
	camera.position = Vector2(1500, 1500)

func _input(event):
	if event is InputEventKey:
		if event.pressed:
			if event.keycode == KEY_SPACE and not is_chat_focused:
				Global.fire_laser()
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_ENTER:
				if is_chat_focused:
					_on_chat_submitted(chat_input.text)
				else:
					chat_input.grab_focus()
				get_viewport().set_input_as_handled()
				
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			# Only click to move if not clicking UI panels
			if not is_mouse_over_ui() and not is_chat_focused:
				var screen_pos = event.position
				var viewport_center = get_viewport_rect().size / 2.0
				var world_pos = screen_pos - viewport_center + camera.position
				Global.move_ship(world_pos)
				create_click_marker(world_pos)

func is_mouse_over_ui() -> bool:
	# Check if mouse is hovering over active HUD panels
	var mouse_pos = get_local_mouse_position()
	var panels = [$HUD/ControlsManual, $HUD/NetworkStats, $HUD/Telemetry, $HUD/CommsBox]
	for panel in panels:
		if panel.visible and panel.get_global_rect().has_point(mouse_pos):
			return true
	return false

# --- GAME TICK (Lerping and Visual Effects) ---

func _process(delta):
	# A. Smooth Camera Lerping tracking player
	var local_ship = get_local_ship()
	if local_ship != null:
		camera.position = camera.position.lerp(local_ship.position, 0.08)
		
		# Update vessel telemetry UI
		speed_label.text = str(round(local_ship.speed)) + " km/s"
		coords_label.text = "X: " + str(round(local_ship.position.x)) + " | Y: " + str(round(local_ship.position.y))
		
		var s_pct = (local_ship.shield / local_ship.max_shield) * 100.0
		var e_pct = (local_ship.energy / local_ship.max_energy) * 100.0
		
		shield_bar.value = s_pct
		shield_pct.text = str(round(s_pct)) + "%"
		energy_bar.value = e_pct
		energy_pct.text = str(round(e_pct)) + "%"
		
		# Low shield warning banner
		if local_ship.shield < 30.0:
			warning_banner.visible = (Time.get_ticks_msec() / 500) % 2 == 0
		else:
			warning_banner.visible = false
			
		# Shield hit flash sparks triggers
		if local_ship.shield < last_shield:
			create_explosion(local_ship.position, local_ship.color, 12)
		last_shield = local_ship.shield
	
	# B. Update background grids parallax
	starfield_bg.update_parallax(camera.position)
	grid_bg.queue_redraw()
	
	# C. Spawn bot engine trails
	for node in entity_nodes.values():
		if node.has_method("is_thrusting") and node.is_thrusting():
			spawn_exhaust_trail(node)

# --- CLIENT STATE SYNC ---

func _on_game_state_received(ships: Array, obstacles: Array, projectiles: Array, loot_shards: Array):
	# Keep track of active entity keys to remove missing ones
	var active_keys = {}
	
	# 1. Update/Create Ships
	for ship in ships:
		var key = "ship_" + ship.id
		active_keys[key] = true
		
		var node = entity_nodes.get(key)
		if node == null:
			node = Node2D.new()
			if ship.id == Global.local_player_id:
				node.set_script(player_ship_script)
			else:
				node.set_script(bot_ship_script)
			node.init_entity(ship)
			entities_container.add_child(node)
			entity_nodes[key] = node
		else:
			node.sync_entity(ship)

	# 2. Update/Create Obstacles
	for obs in obstacles:
		var key = "obs_" + obs.id
		active_keys[key] = true
		
		var node = entity_nodes.get(key)
		if node == null:
			node = Node2D.new()
			node.set_script(obstacle_script)
			node.init_entity(obs)
			entities_container.add_child(node)
			entity_nodes[key] = node
		else:
			node.sync_entity(obs)

	# 3. Update/Create Projectiles
	for proj in projectiles:
		var key = "proj_" + proj.id
		active_keys[key] = true
		
		var node = entity_nodes.get(key)
		if node == null:
			node = Node2D.new()
			node.set_script(projectile_script)
			node.init_entity(proj)
			entities_container.add_child(node)
			entity_nodes[key] = node
		else:
			node.sync_entity(proj)

	# 4. Update/Create Loot
	for loot in loot_shards:
		var key = "loot_" + loot.id
		active_keys[key] = true
		
		var node = entity_nodes.get(key)
		if node == null:
			node = Node2D.new()
			node.set_script(loot_script)
			node.init_entity(loot)
			entities_container.add_child(node)
			entity_nodes[key] = node
		else:
			node.sync_entity(loot)

	# 5. Clean up nodes that no longer exist on server
	var remove_keys = []
	for key in entity_nodes.keys():
		if not active_keys.has(key):
			remove_keys.append(key)
			
	for key in remove_keys:
		var node = entity_nodes[key]
		if is_instance_valid(node):
			# Trigger destruction explosion
			create_explosion(node.position, node.color, 25 if key.begins_with("ship") else 8)
			node.queue_free()
		entity_nodes.erase(key)

	# Update counts UI
	ping_label.text = str(Global.get_jittered_ping()) + " ms"
	ships_label.text = str(ships.size())
	obs_label.text = str(obstacles.size())

func get_local_ship() -> Node2D:
	return entity_nodes.get("ship_" + Global.local_player_id)

# --- CHAT & COMMS PANEL CODE ---

func _on_chat_msg_received(msg_data: Dictionary):
	var sender = msg_data.sender
	var color = msg_data.sender_color
	var text = msg_data.text
	var time = msg_data.timestamp
	
	var hex_color = color.to_html(false)
	var formatted = "[color=#8c8da0][" + time + "][/color] [color=#" + hex_color + "][b]" + sender + ":[/b][/color] " + text + "\n"
	chat_log.text += formatted
	
	# Scroll to bottom
	await get_tree().process_frame
	chat_log.scroll_to_line(chat_log.get_line_count() - 1)

func _on_chat_input_focus_entered():
	is_chat_focused = true

func _on_chat_input_focus_exited():
	is_chat_focused = false

func _on_chat_submitted(text: String):
	var clean_text = text.strip_edges()
	if not clean_text.is_empty():
		Global.send_chat(clean_text)
	chat_input.text = ""
	chat_input.release_focus()

func _on_send_button_pressed():
	_on_submitted_wrapper()

func _on_submitted_wrapper():
	_on_chat_submitted(chat_input.text)

# --- VISUAL EFFECTS GENERATION (Sparks and Exhaust) ---

func create_click_marker(world_pos: Vector2):
	var local_ship = get_local_ship()
	var color = local_ship.color if local_ship != null else Color.CYAN
	
	var node = Node2D.new()
	node.position = world_pos
	node.set_meta("radius", 20.0)
	node.set_meta("alpha", 1.0)
	node.set_meta("color", color)
	
	node.set_script(preload("res://click_marker.gd"))
	entities_container.add_child(node)

func create_explosion(pos: Vector2, color: Color, count: int = 20):
	for i in range(count):
		var angle = randf() * PI * 2.0
		var speed = 50.0 + randf() * 250.0
		var vel = Vector2.from_angle(angle) * speed
		
		var p = Node2D.new()
		p.set_script(particle_script)
		p.position = pos
		p.init_particle(vel, color, 1.5 + randf() * 3.5, 1.0 + randf() * 1.5, 0.8 + randf() * 0.4)
		entities_container.add_child(p)

func spawn_exhaust_trail(ship_node: Node2D):
	# Emit thruster exhaust at rear of the ship
	var heading_angle = ship_node.rotation
	var rear_offset = Vector2.from_angle(heading_angle + PI) * 18.0
	var engine_pos = ship_node.position + rear_offset
	
	var count = 1 if randf() < 0.5 else 2
	for i in range(count):
		var exhaust_angle = heading_angle + PI + (randf() - 0.5) * 0.5
		var exhaust_speed = 80.0 + randf() * 100.0
		var vel = Vector2.from_angle(exhaust_angle) * exhaust_speed + ship_node.velocity * 0.4
		
		var p = Node2D.new()
		p.set_script(particle_script)
		p.position = engine_pos
		p.init_particle(vel, ship_node.color, 2.0 + randf() * 3.0, 2.0 + randf() * 2.0, 0.5)
		entities_container.add_child(p)
