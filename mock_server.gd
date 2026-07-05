extends Node

# Server settings
const ARENA_WIDTH = 3000.0
const ARENA_HEIGHT = 3000.0
const SHIP_RADIUS = 22.0
const LOOT_COLLECT_RADIUS = 30.0

# Shop prices
const SHOP_PRICES = {
	"hyperdrive": 300,
	"stealth": 200,
	"dual": 500,
	"burst": 400,
	"fortress": 450,
	"cellular": 350
}

# Registered client callback callables: { client_id: Callable }
var clients: Dictionary = {}

# Entities
var ships: Array = []
var obstacles: Array = []
var projectiles: Array = []
var loot_shards: Array = []
var chat_messages: Array = []

var bot_names = ["X-404_DRONE", "HYPERION_SEEKER", "VOID_STALKER", "COSMIC_PHANTOM", "GALAXY_RANGER", "ASTEROID_HAWK", "NEBULOUS_PULSE", "STAR_CRUISER", "ECLIPSE_RAIDER"]
var neon_colors = [Color.html("#ff0077"), Color.html("#39ff14"), Color.html("#ffaa00"), Color.html("#9d00ff"), Color.html("#00f0ff")]

# Tick state (30 FPS broadcast, physics updates in delta)
var tick_accumulator: float = 0.0
const BROADCAST_TICK_RATE = 0.033 # ~30fps

func _ready():
	randomize()
	reset_server()

func reset_server():
	ships.clear()
	projectiles.clear()
	loot_shards.clear()
	chat_messages.clear()
	generate_obstacles()
	spawn_initial_loot()

# --- SERVER INBOUND / OUTBOUND NETWORKING ---

func register_client(client_id: String, client_callback: Callable):
	clients[client_id] = client_callback

func unregister_client(client_id: String):
	clients.erase(client_id)
	
	# Find and remove client ship
	var found_idx = -1
	for i in range(ships.size()):
		if ships[i].id == client_id:
			found_idx = i
			break
	if found_idx != -1:
		var name = ships[found_idx].name
		ships.remove_at(found_idx)
		add_chat_message("SYSTEM", Color.html("#ff0077"), name + " warped out of sector.")

func send_packet_to_client(client_id: String, packet_type: String, payload: Dictionary):
	if clients.has(client_id):
		clients[client_id].call(packet_type, payload)

func broadcast(packet_type: String, payload: Dictionary):
	for client_id in clients.keys():
		send_packet_to_client(client_id, packet_type, payload)

# Handle client inputs with latency
func receive_packet_from_client(client_id: String, packet_type: String, payload: Dictionary):
	match packet_type:
		"C_JOIN":
			var name = payload.get("name", "PILOT_UNNAMED")
			var color = payload.get("color", Color.CYAN)
			
			# Check if ship already exists
			var ship = get_ship_by_id(client_id)
			if ship == null:
				ship = create_ship_struct(client_id, name, color, "player")
				ships.append(ship)
			else:
				ship.name = name
				ship.color = color
			
			# Send welcome payload
			var welcome_payload = {
				"player_id": client_id,
				"initial_state": {
					"ships": clone_ships_state(),
					"obstacles": obstacles,
					"loot": loot_shards
				}
			}
			send_packet_to_client(client_id, "S_WELCOME", welcome_payload)
			
			# Notify others
			broadcast("S_PLAYER_JOINED", {"ship": ship})
			add_chat_message("SYSTEM", Color.html("#ffaa00"), name + " entered the sector.")
			
		"C_MOVE_TO":
			var ship = get_ship_by_id(client_id)
			if ship != null:
				ship.target_position = Vector2(payload.get("x", 1500.0), payload.get("y", 1500.0))
				ship.last_active = Time.get_ticks_msec()
				
		"C_FIRE":
			var ship = get_ship_by_id(client_id)
			if ship != null:
				fire_laser(ship)
				
		"C_CHAT_MSG":
			var ship = get_ship_by_id(client_id)
			if ship != null:
				add_chat_message(ship.name, ship.color, payload.get("text", ""))

# --- ENTITY FACTORIES ---

func create_ship_struct(id: String, name: String, color: Color, type: String) -> Dictionary:
	var max_speed = 300.0 if type == "player" else (180.0 + randf() * 100.0)
	var accel = 150.0 if type == "player" else 130.0
	
	return {
		"id": id,
		"name": name,
		"position": Vector2(randf() * (ARENA_WIDTH - 400.0) + 200.0, randf() * (ARENA_HEIGHT - 400.0) + 200.0),
		"velocity": Vector2.ZERO,
		"heading": randf() * PI * 2.0,
		"target_heading": 0.0,
		"target_position": null,
		"speed": 0.0,
		"max_speed": max_speed,
		"acceleration": accel,
		"color": color,
		"shield": 100.0,
		"max_shield": 100.0,
		"energy": 100.0,
		"max_energy": 100.0,
		"is_thrusting": false,
		"type": type,
		"ping": randi() % 20 + 10,
		"last_active": Time.get_ticks_msec(),
		"credits": 100 if type == "player" else 0,
		"equipment": {
			"engine": "standard",
			"weapon": "blaster",
			"shield": "standard"
		},
		"owned_equipment": ["engine_standard", "weapon_blaster", "shield_standard"]
	}

func generate_obstacles():
	obstacles.clear()
	for i in range(25):
		var radius = 30.0 + randf() * 60.0
		var points_count = 6 + randi() % 5
		var points = []
		for p in range(points_count):
			var angle = (float(p) / points_count) * PI * 2.0
			var offset_radius = radius * (0.85 + randf() * 0.3)
			points.append(Vector2(cos(angle) * offset_radius, sin(angle) * offset_radius))
		
		obstacles.append({
			"id": "obs_" + str(randi() % 100000),
			"position": Vector2(randf() * (ARENA_WIDTH - 200.0) + 100.0, randf() * (ARENA_HEIGHT - 200.0) + 100.0),
			"velocity": Vector2((randf() - 0.5) * 20.0, (randf() - 0.5) * 20.0),
			"radius": radius,
			"points": points,
			"color": neon_colors[randi() % neon_colors.size()],
			"rotation": randf() * PI * 2.0,
			"rotation_speed": (randf() - 0.5) * 0.01
		})

func spawn_initial_loot():
	loot_shards.clear()
	for i in range(25):
		spawn_loot_shard()

func spawn_loot_shard(pos = null, value = 15):
	var spawn_pos = pos
	if spawn_pos == null:
		spawn_pos = Vector2(randf() * (ARENA_WIDTH - 200.0) + 100.0, randf() * (ARENA_HEIGHT - 200.0) + 100.0)
	
	loot_shards.append({
		"id": "loot_" + str(randi() % 100000),
		"position": spawn_pos,
		"value": value,
		"color": Color.html("#ffd700"), # neon gold
		"rotation": randf() * PI * 2.0,
		"rotation_speed": (randf() - 0.5) * 0.05
	})

# --- SIMULATION LOOPS ---

func _physics_process(delta):
	# 1. Update entities physics (movement & collision updates)
	update_physics_simulation(delta)
	
	# 2. Maintain bot presence
	maintain_bots()
	
	# 3. Broadcast state to clients at 30 FPS
	tick_accumulator += delta
	if tick_accumulator >= BROADCAST_TICK_RATE:
		tick_accumulator = 0.0
		var state_payload = {
			"ships": clone_ships_state(),
			"obstacles": obstacles,
			"projectiles": projectiles,
			"loot": loot_shards
		}
		broadcast("S_GAME_STATE", state_payload)

func update_physics_simulation(dt: float):
	# A. Update drifting obstacles
	for obs in obstacles:
		obs.position += obs.velocity * dt
		obs.rotation += obs.rotation_speed
		# Wrap bounds
		if obs.position.x < 0: obs.position.x += ARENA_WIDTH
		if obs.position.x > ARENA_WIDTH: obs.position.x -= ARENA_WIDTH
		if obs.position.y < 0: obs.position.y += ARENA_HEIGHT
		if obs.position.y > ARENA_HEIGHT: obs.position.y -= ARENA_HEIGHT

	# B. Update Projectiles movements & collisions
	var remaining_projectiles = []
	for proj in projectiles:
		proj.position += proj.velocity * dt
		proj.life -= dt
		
		var destroyed = false
		if proj.life <= 0:
			destroyed = true
			
		# Check collisions with obstacles
		if not destroyed:
			for obs in obstacles:
				if proj.position.distance_to(obs.position) < obs.radius:
					destroyed = true
					break
					
		# Check collisions with ships (excluding self)
		if not destroyed:
			for ship in ships:
				if ship.id != proj.owner_id:
					if proj.position.distance_to(ship.position) < SHIP_RADIUS:
						var damage = 15.0
						if proj.color == Color.html("#ff00ff"): damage = 12.0 # dual
						elif proj.color == Color.html("#ffd700"): damage = 8.0 # burst
						
						ship.shield = max(0.0, ship.shield - damage)
						
						# push ship back slightly
						var push_dir = proj.velocity.normalized()
						ship.velocity += push_dir * 50.0
						
						if ship.shield <= 0.0:
							handle_ship_destruction(ship, proj.owner_id)
						
						destroyed = true
						break
		
		if not destroyed:
			remaining_projectiles.append(proj)
	projectiles = remaining_projectiles

	# C. Update Ship Movements & Physics
	for ship in ships:
		var max_shield = get_ship_max_shield(ship)
		ship.max_shield = max_shield
		
		var shield_regen = get_ship_shield_regen(ship)
		var energy_regen = get_ship_energy_regen(ship)
		var max_speed = get_ship_max_speed(ship)
		ship.max_speed = max_speed
		var acceleration = get_ship_acceleration(ship)
		ship.acceleration = acceleration
		var damping = get_ship_damping(ship)
		
		# Regenerate attributes
		ship.energy = min(ship.max_energy, ship.energy + energy_regen * dt)
		ship.shield = min(ship.max_shield, ship.shield + shield_regen * dt)
		
		# Steering logic
		if ship.target_position != null:
			var to_target = ship.target_position - ship.position
			var dist = to_target.length()
			
			if dist < 5.0:
				ship.target_position = null
				ship.is_thrusting = false
				ship.velocity *= 0.9 # brake hard
			else:
				ship.target_heading = to_target.angle()
				
				# Turn smoothly
				var diff = wrapf(ship.target_heading - ship.heading, -PI, PI)
				var turn_speed = 5.0
				ship.heading += sign(diff) * min(abs(diff), turn_speed * dt)
				ship.heading = wrapf(ship.heading, -PI, PI)
				
				# Thrust if facing target within ~45 deg
				if abs(diff) < 0.8:
					ship.is_thrusting = true
					var force = Vector2.from_angle(ship.heading) * ship.acceleration * dt
					ship.velocity += force
				else:
					ship.is_thrusting = false
					
				# Arrival deceleration
				const SLOWDOWN_RADIUS = 150.0
				if dist < SLOWDOWN_RADIUS:
					var speed_coeff = dist / SLOWDOWN_RADIUS
					var target_speed = ship.max_speed * speed_coeff
					var current_speed = ship.velocity.length()
					if current_speed > target_speed:
						ship.velocity *= 0.9
		else:
			ship.is_thrusting = false
			
		# Physics integration (apply damping and integrate velocity)
		ship.velocity *= pow(damping, dt * 60.0)
		ship.velocity = ship.velocity.limit_length(ship.max_speed)
		ship.position += ship.velocity * dt
		ship.speed = ship.velocity.length()
		
		# Boundaries constraints
		if ship.position.x < 20.0:
			ship.position.x = 20.0
			ship.velocity.x *= -0.5
		elif ship.position.x > ARENA_WIDTH - 20.0:
			ship.position.x = ARENA_WIDTH - 20.0
			ship.velocity.x *= -0.5
			
		if ship.position.y < 20.0:
			ship.position.y = 20.0
			ship.velocity.y *= -0.5
		elif ship.position.y > ARENA_HEIGHT - 20.0:
			ship.position.y = ARENA_HEIGHT - 20.0
			ship.velocity.y *= -0.5
			
		# Bounce off obstacles
		for obs in obstacles:
			var d = ship.position.distance_to(obs.position)
			var min_dist = obs.radius + 20.0
			if d < min_dist:
				# Bounce logic
				var bounce_dir = (ship.position - obs.position).normalized()
				ship.position = obs.position + bounce_dir * min_dist
				
				var dot = ship.velocity.dot(bounce_dir)
				if dot < 0.0:
					ship.velocity -= bounce_dir * 2.0 * dot
					
				var impact_speed = ship.velocity.length()
				if impact_speed > 50.0:
					ship.shield = max(0.0, ship.shield - int(impact_speed / 10.0))
					if ship.shield <= 0.0:
						handle_ship_destruction(ship, "obstacle")

	# D. Loot collection collisions
	var remaining_loot = []
	for shard in loot_shards:
		shard.rotation += shard.rotation_speed
		
		var collected = false
		for ship in ships:
			if ship.type == "player":
				if ship.position.distance_to(shard.position) < LOOT_COLLECT_RADIUS:
					ship.credits += shard.value
					collected = true
					break
		
		if not collected:
			remaining_loot.append(shard)
	loot_shards = remaining_loot
	
	# Loot respawner
	if loot_shards.size() < 15 and randf() < 0.05:
		spawn_loot_shard()

	# E. Update AI behaviors
	update_bots_behavior(dt)

func update_bots_behavior(dt: float):
	for ship in ships:
		if ship.type != "bot":
			continue
			
		# Pick target position
		if ship.target_position == null or randf() < 0.015:
			ship.target_position = Vector2(randf() * (ARENA_WIDTH - 400.0) + 200.0, randf() * (ARENA_HEIGHT - 400.0) + 200.0)
			
		# Attack logic
		if randf() < 0.008 and ship.energy >= 40.0:
			var nearest_ship = null
			var min_dist = 400.0
			
			for other in ships:
				if other.id != ship.id:
					var dist = ship.position.distance_to(other.position)
					if dist < min_dist:
						min_dist = dist
						nearest_ship = other
						
			if nearest_ship != null:
				ship.heading = (nearest_ship.position - ship.position).angle()
				ship.energy -= 15.0
				var fire_dir = Vector2.from_angle(ship.heading)
				projectiles.append({
					"id": "proj_" + str(randi() % 1000000),
					"owner_id": ship.id,
					"position": ship.position + fire_dir * 25.0,
					"velocity": fire_dir * 550.0,
					"color": ship.color,
					"life": 2.0
				})

# --- CLIENT ACTIONS CORE ---

func fire_laser(ship: Dictionary):
	var weapon = ship.equipment.get("weapon", "blaster")
	var engine = ship.equipment.get("engine", "standard")
	
	var energy_cost = 15.0
	if weapon == "dual": energy_cost = 25.0
	elif weapon == "burst": energy_cost = 22.0
	
	if engine == "stealth":
		energy_cost = round(energy_cost * 0.8)
		
	if ship.energy >= energy_cost:
		ship.energy -= energy_cost
		ship.last_active = Time.get_ticks_msec()
		
		var bullet_speed = 600.0
		var fire_dir = Vector2.from_angle(ship.heading)
		
		if weapon == "dual":
			var perp_dir = Vector2(-fire_dir.y, fire_dir.x)
			var offset = 12.0
			var left_start = ship.position + fire_dir * 18.0 - perp_dir * offset
			var right_start = ship.position + fire_dir * 18.0 + perp_dir * offset
			
			projectiles.append({
				"id": "proj_" + str(randi() % 1000000),
				"owner_id": ship.id,
				"position": left_start,
				"velocity": ship.velocity + fire_dir * bullet_speed,
				"color": Color.html("#ff00ff"), # magenta
				"life": 2.0
			})
			projectiles.append({
				"id": "proj_" + str(randi() % 1000000),
				"owner_id": ship.id,
				"position": right_start,
				"velocity": ship.velocity + fire_dir * bullet_speed,
				"color": Color.html("#ff00ff"),
				"life": 2.0
			})
		elif weapon == "burst":
			var spread_angles = [-15.0 * PI / 180.0, 0.0, 15.0 * PI / 180.0]
			var start_pos = ship.position + fire_dir * 25.0
			for spread in spread_angles:
				var angle = ship.heading + spread
				var dir = Vector2.from_angle(angle)
				projectiles.append({
					"id": "proj_" + str(randi() % 1000000),
					"owner_id": ship.id,
					"position": start_pos,
					"velocity": ship.velocity + dir * (bullet_speed * 0.9),
					"color": Color.html("#ffd700"), # gold
					"life": 1.5
				})
		else: # standard blaster
			projectiles.append({
				"id": "proj_" + str(randi() % 1000000),
				"owner_id": ship.id,
				"position": ship.position + fire_dir * 25.0,
				"velocity": ship.velocity + fire_dir * bullet_speed,
				"color": Color.html("#00f0ff"), # cyan
				"life": 2.0
			})

func buy_equipment(client_id: String, item_id: String, category: String):
	var ship = get_ship_by_id(client_id)
	if ship == null: return
	
	var price = SHOP_PRICES.get(item_id, 9999)
	var item_key = category + "_" + item_id
	
	if ship.credits >= price and not ship.owned_equipment.has(item_key):
		ship.credits -= price
		ship.owned_equipment.append(item_key)
		ship.equipment[category] = item_id
		
		add_chat_message("SYSTEM", Color.html("#39ff14"), ship.name + " purchased and equipped " + item_id.to_upper() + ".")
		if category == "shield":
			ship.shield = get_ship_max_shield(ship)

func equip_item(client_id: String, item_id: String, category: String):
	var ship = get_ship_by_id(client_id)
	if ship == null: return
	
	var item_key = category + "_" + item_id
	if ship.owned_equipment.has(item_key):
		ship.equipment[category] = item_id
		add_chat_message("SYSTEM", Color.html("#00f0ff"), ship.name + " equipped " + item_id.to_upper() + ".")
		if category == "shield":
			ship.shield = get_ship_max_shield(ship)

# --- BOT SPAWN & MAINTENANCE ---

func spawn_initial_bots():
	for i in range(4):
		spawn_bot()

func spawn_bot():
	var id = "bot_" + str(randi() % 1000000)
	var name = bot_names[randi() % bot_names.size()]
	var color = neon_colors[randi() % neon_colors.size()]
	ships.append(create_ship_struct(id, name, color, "bot"))

func maintain_bots():
	var bot_count = 0
	for s in ships:
		if s.type == "bot":
			bot_count += 1
			
	if bot_count < 5:
		spawn_bot()

# --- SERVER PHYSICS ATTRIBUTES HELPERS ---

func get_ship_max_speed(ship: Dictionary) -> float:
	if ship.type == "bot": return ship.max_speed
	var engine = ship.equipment.get("engine", "standard")
	if engine == "hyperdrive": return 450.0
	if engine == "stealth": return 250.0
	return 300.0

func get_ship_acceleration(ship: Dictionary) -> float:
	if ship.type == "bot": return ship.acceleration
	var engine = ship.equipment.get("engine", "standard")
	if engine == "hyperdrive": return 225.0
	if engine == "stealth": return 110.0
	return 150.0

func get_ship_max_shield(ship: Dictionary) -> float:
	if ship.type == "bot": return 100.0
	var shield = ship.equipment.get("shield", "standard")
	if shield == "fortress": return 180.0
	if shield == "cellular": return 70.0
	return 100.0

func get_ship_shield_regen(ship: Dictionary) -> float:
	if ship.type == "bot": return 5.0
	var shield = ship.equipment.get("shield", "standard")
	if shield == "fortress": return 2.5
	if shield == "cellular": return 12.5
	return 5.0

func get_ship_energy_regen(ship: Dictionary) -> float:
	if ship.type == "bot": return 15.0
	var engine = ship.equipment.get("engine", "standard")
	if engine == "hyperdrive": return 12.0
	if engine == "stealth": return 20.0
	return 15.0

func get_ship_damping(ship: Dictionary) -> float:
	if ship.type == "bot": return 0.98
	var shield = ship.equipment.get("shield", "standard")
	if shield == "fortress": return 0.99
	return 0.98

func handle_ship_destruction(destroyed_ship: Dictionary, killer_id: String):
	var killer = get_ship_by_id(killer_id)
	if killer != null and killer.type == "player":
		killer.credits += 150
		add_chat_message("SYSTEM", Color.html("#ffaa00"), killer.name + " destroyed " + destroyed_ship.name + " (+150 Credits)")
	else:
		add_chat_message("SYSTEM", Color.html("#ff0055"), destroyed_ship.name + " was destroyed.")
		
	# Spawn credit shards
	var shards_count = randi() % 3 + 2
	for i in range(shards_count):
		var offset = Vector2((randf() - 0.5) * 50.0, (randf() - 0.5) * 50.0)
		spawn_loot_shard(destroyed_ship.position + offset, 25)
		
	if destroyed_ship.type == "bot":
		# Delete bot
		ships.erase(destroyed_ship)
	else:
		# Respawn player
		destroyed_ship.position = Vector2(ARENA_WIDTH / 2.0, ARENA_HEIGHT / 2.0)
		destroyed_ship.velocity = Vector2.ZERO
		destroyed_ship.target_position = null
		destroyed_ship.shield = get_ship_max_shield(destroyed_ship)
		destroyed_ship.energy = destroyed_ship.max_energy

# --- CHAT & LOGS SYSTEM ---

func add_chat_message(sender: String, color: Color, text: String):
	if text.strip_edges().is_empty():
		return
		
	var time_str = Time.get_time_string_from_system()
	var msg = {
		"id": "chat_" + str(randi() % 100000),
		"sender": sender,
		"sender_color": color,
		"text": text,
		"timestamp": time_str
	}
	chat_messages.append(msg)
	if chat_messages.size() > 50:
		chat_messages.remove_at(0)
		
	broadcast("S_CHAT_MSG", msg)

# --- ENGINE HELPERS ---

func get_ship_by_id(id: String):
	for s in ships:
		if s.id == id:
			return s
	return null

func clone_ships_state() -> Array:
	var cloned = []
	for s in ships:
		cloned.append(s.duplicate(true))
	return cloned
