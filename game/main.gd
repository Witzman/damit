extends Node3D

const Player := preload("res://game/player.gd")
const Scenery := preload("res://game/scenery.gd")
const DamView := preload("res://game/dam_view.gd")
const Generator := preload("res://logic/dam_generator.gd")
const WaterModel := preload("res://logic/water_model.gd")
const WaterView := preload("res://game/water_view.gd")
const Effects := preload("res://game/effects.gd")
const Hud := preload("res://game/hud.gd")
const Profile := preload("res://logic/profile.gd")
const Notes := preload("res://game/notes.gd")
const Sounds := preload("res://game/sounds.gd")

var player: Player
var dam_view: DamView
var water: WaterModel
var water_view: WaterView
var effects: Effects
var scenery: Scenery
var hud: Hud
var profile: Profile
var notes: Notes
var sounds: Sounds
var _seed := 0
var _pull_strength := 1.0


func _ready() -> void:
	# a late summer evening: low warm sun, hazy golden air
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.2, 0.34, 0.6)
	sky.sky_horizon_color = Color(0.86, 0.62, 0.42)
	sky.ground_horizon_color = Color(0.4, 0.33, 0.24)
	sky.ground_bottom_color = Color(0.2, 0.17, 0.12)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_SKY
	environment.environment.sky = Sky.new()
	environment.environment.sky.sky_material = sky
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.52, 0.52, 0.62)
	environment.environment.ambient_light_energy = 0.75
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment.tonemap_exposure = 0.9
	environment.environment.fog_enabled = true
	environment.environment.fog_light_color = Color(0.6, 0.47, 0.36)
	environment.environment.fog_density = 0.008
	environment.environment.fog_sky_affect = 0.2
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36, 48, 0)
	sun.light_color = Color(1.0, 0.76, 0.5)
	sun.light_energy = 1.15
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 22.0
	add_child(sun)
	scenery = Scenery.new()
	add_child(scenery)
	player = Player.new()
	player.position = Player.START
	add_child(player)
	water_view = WaterView.new()
	add_child(water_view)
	effects = Effects.new()
	add_child(effects)
	sounds = Sounds.new()
	add_child(sounds)
	hud = Hud.new()
	add_child(hud)
	Profile.take_over(Profile.old_path, Profile.default_path)
	profile = Profile.new()
	_bind_switch(hud.invert, "invert_mouse_y", false,
		func(on: bool) -> void: player.invert_y = on)
	_bind_slider(hud.sensitivity, "mouse_sensitivity",
		func(value: float) -> void: player.sensitivity = value)
	_bind_slider(hud.pull_strength, "pull_strength", _set_pull_strength)
	_bind_switch(hud.fullscreen, "fullscreen", false, _set_fullscreen)
	_bind_switch(hud.show_fps, "show_fps", true,
		func(on: bool) -> void: hud.fps.visible = on)
	_bind_switch(hud.shadows, "shadows", true,
		func(on: bool) -> void: sun.shadow_enabled = on)
	_bind_slider(hud.volume, "volume", _set_volume)
	notes = Notes.new()
	notes.state = _note_state
	add_child(notes)
	new_round(randi())


func new_round(dam_seed: int) -> void:
	_seed = dam_seed
	if dam_view != null:
		dam_view.cancel_pull()
		remove_child(dam_view)
		dam_view.queue_free()
	dam_view = DamView.new()
	dam_view.player = player
	dam_view.pull_scale = _pull_strength
	add_child(dam_view)
	dam_view.build(Generator.generate(dam_seed))
	dam_view.stirred.connect(_on_stirred)
	effects.clear()
	water_view.calm()
	dam_view.piece_removed.connect(_on_piece_removed)
	dam_view.piece_grabbed.connect(func(_id: int) -> void: sounds.play("grab"))
	dam_view.piece_jerked.connect(func(_id: int) -> void: sounds.play("jerk"))
	water = WaterModel.new()
	advance_round(0.0)


func advance_round(delta: float) -> void:
	var model := dam_view.model
	water.advance(delta, model.crests())
	model.wash(water.flows, delta * water.tuning.time_scale)
	dam_view.drift_away(model.drift(water.flows))
	dam_view.surface = water.surface
	water_view.show_water(water)
	effects.current(water_view.flow.position, water_view.strength)
	scenery.show_water(water_view.surface_height())
	sounds.set_flow(water_view.strength)
	hud.points.text = "Water points: %d" % water.points()
	if water.done() and not hud.finished.visible:
		sounds.play("breakthrough")
	hud.finished.visible = water.done()


func _note_state() -> Dictionary:
	dam_view.cancel_pull()
	var p := player.position
	return {
		"seed": _seed,
		"removed": dam_view.model.pieces.keys().filter(
			func(id: int) -> bool: return dam_view.model.state(id, water.surface) == &"gone"),
		"water_level": water.level,
		"position": [p.x, p.y, p.z],
		"look": [player.rotation.y, player.camera.rotation.x],
		"fps": Engine.get_frames_per_second(),
	}


## Every setting: load it from the profile, apply it, save it when changed.
func _bind_switch(button: CheckButton, name: String, fallback: bool, apply: Callable) -> void:
	var on: bool = profile.get_setting(name, fallback)
	button.set_pressed_no_signal(on)
	apply.call(on)
	button.toggled.connect(func(value: bool) -> void:
		apply.call(value)
		profile.set_setting(name, value))


func _bind_slider(slider: HSlider, name: String, apply: Callable) -> void:
	var value: float = clampf(profile.get_setting(name, 1.0), slider.min_value, slider.max_value)
	slider.set_value_no_signal(value)
	apply.call(value)
	slider.value_changed.connect(func(changed: float) -> void:
		apply.call(changed)
		profile.set_setting(name, changed))


func _set_pull_strength(value: float) -> void:
	_pull_strength = value
	if dam_view != null:
		dam_view.pull_scale = value


func _set_volume(value: float) -> void:
	AudioServer.set_bus_mute(0, value <= 0.0)
	AudioServer.set_bus_volume_linear(0, value)


func _set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func _on_stirred(at: Vector3, strength: float) -> void:
	effects.stir(at, water.surface, strength)
	water_view.ripple(at)


func _on_piece_removed(id: int) -> void:
	sounds.play(dam_view.model.pieces[id].kind)


func _process(delta: float) -> void:
	advance_round(delta)
	hud.fps.text = "FPS: %d" % Engine.get_frames_per_second()
	hud.settings.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	hud.hint.text = dam_view.hint(dam_view.aimed) if dam_view.nodes.has(dam_view.aimed) else ""
	hud.hint.visible = hud.hint.text != ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		new_round(_seed + 1)
