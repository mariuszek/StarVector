extends Node

# Signals matching network packets
signal welcome_received(player_id: String, initial_state: Dictionary)
signal game_state_received(ships: Array, obstacles: Array, projectiles: Array, loot: Array)
signal chat_msg_received(msg_data: Dictionary)
signal player_joined_sector(ship: Dictionary)
signal player_left_sector(player_id: String)
signal connection_lost()

# Client-side configuration and state
var client_id: String = ""
var pilot_name: String = ""
var transponder_color: Color = Color.CYAN
var simulated_ping: int = 80
var connected: bool = false
var is_joined: bool = false

# Current view cache
var local_player_id: String = ""
var ships: Array = []
var obstacles: Array = []
var projectiles: Array = []
var loot_shards: Array = []
var chat_messages: Array = []
var camera_position: Vector2 = Vector2(1500, 1500)

func _ready():
	randomize()
	client_id = "client_" + str(randi() % 1000000)

func set_ping(ping: int):
	simulated_ping = max(0, ping)

func get_jittered_ping() -> int:
	return simulated_ping + (randi() % 11 - 5)

func connect_client() -> void:
	# Connect to the mock server instance
	connected = true
	MockServer.register_client(client_id, receive_packet_from_server)

func disconnect_client() -> void:
	if not connected:
		return
	connected = false
	is_joined = false
	MockServer.unregister_client(client_id)
	
	# Reset state
	local_player_id = ""
	ships.clear()
	obstacles.clear()
	projectiles.clear()
	loot_shards.clear()
	chat_messages.clear()

# Send message to the simulated server, delaying by (ping / 2) seconds
func send_packet(packet_type: String, payload: Dictionary) -> void:
	if not connected:
		return
	
	var latency_sec = (simulated_ping / 2.0) / 1000.0
	await get_tree().create_timer(latency_sec).timeout
	
	# Send to server if client didn't disconnect during latency delay
	if connected:
		MockServer.receive_packet_from_client(client_id, packet_type, payload)

# Public helpers for scenes to trigger packets
func join_game(name: String, color: Color) -> void:
	pilot_name = name
	transponder_color = color
	send_packet("C_JOIN", {"name": name, "color": color})

func move_ship(world_pos: Vector2) -> void:
	send_packet("C_MOVE_TO", {"x": world_pos.x, "y": world_pos.y})

func fire_laser() -> void:
	send_packet("C_FIRE", {})

func send_chat(text: String) -> void:
	if text.strip_edges().is_empty():
		return
	send_packet("C_CHAT_MSG", {"text": text})

# Server delivers packets here
func receive_packet_from_server(packet_type: String, payload: Dictionary) -> void:
	if not connected:
		return
	
	var latency_sec = (simulated_ping / 2.0) / 1000.0
	await get_tree().create_timer(latency_sec).timeout
	
	if not connected:
		return
		
	# Process packet types
	match packet_type:
		"S_WELCOME":
			local_player_id = payload.player_id
			ships = payload.initial_state.ships
			obstacles = payload.initial_state.obstacles
			loot_shards = payload.initial_state.loot
			is_joined = true
			welcome_received.emit(local_player_id, payload.initial_state)
			
		"S_GAME_STATE":
			ships = payload.ships
			obstacles = payload.obstacles
			projectiles = payload.projectiles
			loot_shards = payload.loot
			game_state_received.emit(ships, obstacles, projectiles, loot_shards)
			
		"S_CHAT_MSG":
			chat_messages.append(payload)
			if chat_messages.size() > 50:
				chat_messages.remove_at(0)
			chat_msg_received.emit(payload)
			
		"S_PLAYER_JOINED":
			player_joined_sector.emit(payload.ship)
			
		"S_PLAYER_LEFT":
			player_left_sector.emit(payload.player_id)
