extends Node3D

const Player := preload("res://game/player.gd")
const Scenery := preload("res://game/scenery.gd")

var player: Player


func _ready() -> void:
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.66, 0.77, 0.86)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.6, 0.65, 0.72)
	environment.environment.fog_enabled = true
	environment.environment.fog_light_color = Color(0.66, 0.77, 0.86)
	environment.environment.fog_density = 0.012
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	add_child(Scenery.new())
	player = Player.new()
	player.position = Player.START
	add_child(player)
