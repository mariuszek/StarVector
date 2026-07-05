extends Control

@onready var pilot_id_input = $PanelContainer/MarginContainer/VBoxContainer/PilotIDGroup/PilotIDInput
@onready var launch_button = $PanelContainer/MarginContainer/VBoxContainer/LaunchButton

@onready var eu_server_btn = $PanelContainer/MarginContainer/VBoxContainer/ServerGroup/EUServer
@onready var us_server_btn = $PanelContainer/MarginContainer/VBoxContainer/ServerGroup/USServer
@onready var ap_server_btn = $PanelContainer/MarginContainer/VBoxContainer/ServerGroup/APServer

# Colors list
const COLOR_CYAN = Color(0.0, 0.94, 1.0)
const COLOR_MAGENTA = Color(1.0, 0.0, 0.47)
const COLOR_GREEN = Color(0.22, 1.0, 0.08)
const COLOR_GOLD = Color(1.0, 0.66, 0.0)
const COLOR_PURPLE = Color(0.61, 0.0, 1.0)

var selected_color: Color = COLOR_CYAN
var selected_ping: int = 35

func _ready():
	# Generate a random pilot name
	var random_suffix = randi() % 900 + 100
	pilot_id_input.text = "PILOT_VX-" + str(random_suffix)
	
	# Color buttons setup
	setup_color_buttons()
	
	# Select default server
	select_server(35, eu_server_btn)

func setup_color_buttons():
	var colors_container = $PanelContainer/MarginContainer/VBoxContainer/ColorGroup/ColorsRow
	
	# Reference existing buttons
	var btn_cyan = colors_container.get_node("BtnCyan")
	var btn_magenta = colors_container.get_node("BtnMagenta")
	var btn_green = colors_container.get_node("BtnGreen")
	var btn_gold = colors_container.get_node("BtnGold")
	var btn_purple = colors_container.get_node("BtnPurple")
	
	btn_cyan.pressed.connect(func(): select_color(COLOR_CYAN, btn_cyan))
	btn_magenta.pressed.connect(func(): select_color(COLOR_MAGENTA, btn_magenta))
	btn_green.pressed.connect(func(): select_color(COLOR_GREEN, btn_green))
	btn_gold.pressed.connect(func(): select_color(COLOR_GOLD, btn_gold))
	btn_purple.pressed.connect(func(): select_color(COLOR_PURPLE, btn_purple))
	
	# Highlight initial color button
	select_color(COLOR_CYAN, btn_cyan)

func select_color(color: Color, btn: Button):
	selected_color = color
	
	# Reset theme styles/borders of other color buttons
	var colors_container = $PanelContainer/MarginContainer/VBoxContainer/ColorGroup/ColorsRow
	for child in colors_container.get_children():
		if child is Button:
			child.flat = true
			child.add_theme_color_override("icon_normal_color", Color(1, 1, 1, 0.4))
			child.remove_theme_stylebox_override("normal")
			
	# Highlight selected
	var style = StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.15)
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = color
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	
	btn.add_theme_stylebox_override("normal", style)

func select_server(ping: int, btn: Button):
	selected_ping = ping
	
	# Reset other server buttons style overrides
	eu_server_btn.remove_theme_stylebox_override("normal")
	us_server_btn.remove_theme_stylebox_override("normal")
	ap_server_btn.remove_theme_stylebox_override("normal")
	
	# Set highlighted style
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0.94, 1.0, 0.08)
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = COLOR_CYAN
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	
	btn.add_theme_stylebox_override("normal", style)

func _on_eu_server_pressed():
	select_server(35, eu_server_btn)

func _on_us_server_pressed():
	select_server(85, us_server_btn)

func _on_ap_server_pressed():
	select_server(215, ap_server_btn)

func _on_launch_button_pressed():
	var name_text = pilot_id_input.text.strip_edges().to_upper()
	if name_text.is_empty():
		name_text = "PILOT_UNNAMED"
	
	# Save config
	Global.set_ping(selected_ping)
	Global.connect_client()
	Global.join_game(name_text, selected_color)
	
	# Go to Game scene
	get_tree().change_scene_to_file("res://game.tscn")
