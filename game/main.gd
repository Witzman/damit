extends Node3D

const Player := preload("res://game/player.gd")
const Scenery := preload("res://game/scenery.gd")
const DamView := preload("res://game/dam_view.gd")
const Generator := preload("res://logic/dam_generator.gd")
const WaterModel := preload("res://logic/water_model.gd")
const WaterView := preload("res://game/water_view.gd")
const Hud := preload("res://game/hud.gd")
const Profile := preload("res://logic/profile.gd")

var player: Player
var dam_view: DamView
var water: WaterModel
var water_view: WaterView
var hud: Hud
var profile: Profile
var _seed := 0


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
	water_view = WaterView.new()
	add_child(water_view)
	hud = Hud.new()
	add_child(hud)
	profile = Profile.new()
	player.invert_y = profile.get_setting("invert_mouse_y", false)
	hud.invert.set_pressed_no_signal(player.invert_y)
	hud.invert.toggled.connect(_on_invert_toggled)
	new_round(randi())


func new_round(dam_seed: int) -> void:
	_seed = dam_seed
	if dam_view != null:
		dam_view.cancel_pull()
		remove_child(dam_view)
		dam_view.queue_free()
	dam_view = DamView.new()
	dam_view.player = player
	add_child(dam_view)
	dam_view.build(Generator.generate(dam_seed))
	dam_view.piece_removed.connect(_on_piece_removed)
	water = WaterModel.new()
	advance_round(0.0)


func advance_round(delta: float) -> void:
	water.advance(delta)
	water_view.show_water(water, dam_view.model.opening())
	hud.points.text = "Water points: %d" % water.points()
	hud.finished.visible = water.level <= 0.0


func _on_invert_toggled(on: bool) -> void:
	player.invert_y = on
	profile.set_setting("invert_mouse_y", on)


func _on_piece_removed(_id: int) -> void:
	var model := dam_view.model
	water.set_dam(model.opening(), model.breakthrough())
	if model.breakthrough():
		dam_view.flush()


func _process(delta: float) -> void:
	advance_round(delta)
	hud.settings.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	hud.hint.text = dam_view.hint(dam_view.aimed) if dam_view.nodes.has(dam_view.aimed) else ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		new_round(_seed + 1)
