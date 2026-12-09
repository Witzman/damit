extends Node3D
## The scene: the dam seen from above, the water, the shovel. Left mouse digs, right
## mouse turns the view, the wheel zooms.

const Scenery := preload("res://game/scenery.gd")
const GridView := preload("res://game/grid_view.gd")
const DamGrid := preload("res://logic/dam_grid.gd")
const Hud := preload("res://game/hud.gd")
const Profile := preload("res://logic/profile.gd")
const Notes := preload("res://game/notes.gd")
const Sounds := preload("res://game/sounds.gd")
const Materials := preload("res://game/materials.gd")
const STICKS := 26
const PITCH_LIMITS := Vector2(0.25, 1.45)
const DISTANCE_LIMITS := Vector2(2.0, 10.0)

var grid: DamGrid
var grid_view: GridView
var scenery: Scenery
var hud: Hud
var profile: Profile
var notes: Notes
var sounds: Sounds
var camera := Camera3D.new()
var yaw := 0.55
var pitch := 0.75
var distance := 5.2
var _seed := 0
var _pond: MeshInstance3D
var _pool: MeshInstance3D
var _pool_look := ShaderMaterial.new()
var _cursor: MeshInstance3D
var _sticks: Array[MeshInstance3D] = []
var _adrift := {}
var _spray := CPUParticles3D.new()
var _mud := CPUParticles3D.new()
var _cracked := -1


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
	sounds = Sounds.new()
	add_child(sounds)

	# stone shoulders, so the water has to go through the dam
	var stone := Materials.shared("gravel", Color(0.5, 0.47, 0.42), 0.9)
	for x: float in [-2.9, 2.9]:
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 2.5, 2.1)
		_add(box, stone).position = Vector3(x, 0.38, 3.9)
	grid_view = GridView.new()
	add_child(grid_view)

	var plane := PlaneMesh.new()
	plane.size = Vector2(11.0, 16.0)
	var pond_look := ShaderMaterial.new()
	pond_look.shader = preload("res://game/water.gdshader")
	_pond = _add(plane, pond_look)
	var small := PlaneMesh.new()
	small.size = Vector2(4.8, 1.0)
	small.subdivide_width = 60
	small.subdivide_depth = 14
	_pool_look.shader = preload("res://game/whirl.gdshader")
	_pool = _add(small, _pool_look)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.2
	ring.outer_radius = 0.23
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.85, 0.3)
	glow.no_depth_test = true
	_cursor = _add(ring, glow)

	var wood := Materials.textured("ground", Color(0.75, 0.55, 0.38), 3.0)
	for i in STICKS:
		var stick := CylinderMesh.new()
		stick.top_radius = 0.022
		stick.bottom_radius = 0.032
		stick.height = 0.5
		stick.radial_segments = 6
		_sticks.append(_add(stick, wood))
	_particles(_spray, Color(0.95, 0.92, 0.85), 0.025, 60)
	_particles(_mud, Color(0.28, 0.2, 0.12), 0.04, 40)

	add_child(camera)
	camera.fov = 55.0
	camera.make_current()
	hud = Hud.new()
	add_child(hud)
	Profile.take_over(Profile.old_path, Profile.default_path)
	profile = Profile.new()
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
	grid = DamGrid.new(dam_seed)
	grid_view.show_grid(grid)
	_adrift.clear()
	_cracked = -1
	var random := RandomNumberGenerator.new()
	random.seed = dam_seed
	for stick in _sticks:
		var cell := Vector2(random.randf_range(2, DamGrid.NX - 3), random.randf_range(7, 15))
		stick.set_meta("cell", cell)
		stick.rotation = Vector3(random.randf_range(-0.3, 0.3), random.randf_range(-1.0, 1.0), PI / 2 + random.randf_range(-0.4, 0.4))
	_look()
	advance_round(0.0)


## One step of the game; delta is real seconds.
func advance_round(delta: float) -> void:
	grid.advance(delta)
	grid_view.update(delta)
	_move_sticks(delta)
	_pond.position = Vector3(0, grid.surface - 0.005, GridView.ORIGIN.z + DamGrid.NZ * DamGrid.CELL + 7.9)
	var strength := clampf(grid.outflow / 0.8, 0.0, 1.0)
	_pool.position = Vector3(0, 0.12 + 0.2 * strength, 2.45)
	_pool_look.set_shader_parameter("strength", strength)
	scenery.show_water(grid.surface)
	sounds.set_flow(strength)
	if grid.cracking >= 0:
		if _cracked < 0:
			sounds.play("jerk")
		_spray.position = grid_view.crest(grid.cracking)
		_spray.emitting = true
	else:
		_spray.emitting = false
		if _cracked >= 0:
			sounds.play("breakthrough")
	_cracked = grid.cracking
	if grid.done() and not hud.finished.visible:
		sounds.play("breakthrough")
	hud.finished.visible = grid.done()
	hud.points.text = "Water points: %d" % grid.points()
	hud.status.text = "Something is giving way..." if grid.cracking >= 0 else ""
	hud.status.visible = hud.status.text != ""


## The shovel: digs where the mouse points. Returns the mud taken, in metres.
func dig(cell: Vector2, delta: float) -> float:
	var taken := grid.dig(cell, DamGrid.tuning.dig_radius, delta * DamGrid.tuning.dig_speed)
	if taken > 0.0:
		_mud.position = grid_view.world(cell, grid.ground[int(cell.y) * DamGrid.NX + int(cell.x)])
		_mud.emitting = true
	return taken


func orbit(by: Vector2) -> void:
	yaw -= by.x * 0.005
	pitch = clampf(pitch + by.y * 0.004, PITCH_LIMITS.x, PITCH_LIMITS.y)
	_look()


func zoom(factor: float) -> void:
	distance = clampf(distance * factor, DISTANCE_LIMITS.x, DISTANCE_LIMITS.y)
	_look()


func aimed() -> Vector2:
	return grid_view.cell_at(camera, get_viewport().get_mouse_position())


func _process(delta: float) -> void:
	_mud.emitting = false
	var cell := aimed() if not hud.settings.visible else Vector2(-1, -1)
	_cursor.visible = cell.x >= 0.0
	if cell.x >= 0.0:
		_cursor.position = grid_view.world(cell, grid.ground[int(cell.y) * DamGrid.NX + int(cell.x)] + 0.02)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			dig(cell, delta)
	# a hitch must not make the dam catch up for seconds
	advance_round(minf(delta, 0.25))
	hud.fps.text = "FPS: %d" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		orbit(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(1.0 / 0.9)
	elif event.is_action_pressed("restart"):
		new_round(_seed + 1)
	elif event.is_action_pressed("ui_cancel"):
		hud.settings.visible = not hud.settings.visible


func _look() -> void:
	var target := Vector3(0, 0.7, 3.4)
	camera.position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	camera.look_at(target)


func _note_state() -> Dictionary:
	return {
		"seed": _seed,
		"water_level": grid.level,
		"surface": grid.surface,
		"outflow": grid.outflow,
		"breaches": grid.breaches,
		"view": [yaw, pitch, distance],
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


func _set_volume(value: float) -> void:
	AudioServer.set_bus_mute(0, value <= 0.0)
	AudioServer.set_bus_volume_linear(0, value)


func _set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


## Sticks lie on the dam until the water takes them; then they ride it to the pipe.
func _move_sticks(delta: float) -> void:
	for n in _sticks.size():
		var stick := _sticks[n]
		var cell: Vector2 = stick.get_meta("cell")
		var x := clampi(roundi(cell.x), 0, DamGrid.NX - 1)
		var z := clampi(roundi(cell.y), 0, DamGrid.NZ - 1)
		var i := z * DamGrid.NX + x
		if _adrift.has(n):
			var age: float = _adrift[n] + delta
			_adrift[n] = age
			# circle in the pool, then gone down the pipe
			var turn := age * 3.0 + n
			var round := maxf(0.05, 0.7 - age * 0.09)
			stick.position = Vector3(cos(turn) * round, _pool.position.y, 2.4 + sin(turn) * round * 0.5)
			stick.rotation.y += delta * 2.0
			stick.visible = age < 7.5
		elif grid.flow[i] > 0.008 and grid.depth[i] > 0.03:
			cell += grid.push[i].normalized() * delta * 8.0 + Vector2(0, -delta * 2.0)
			stick.rotation.y += delta * (1.5 if n % 2 else -1.5)
			stick.set_meta("cell", cell)
			stick.position = grid_view.world(cell, grid.ground[i] + grid.depth[i])
			if cell.y < 0.5:
				_adrift[n] = 0.0
		else:
			stick.visible = true
			stick.position = grid_view.world(cell, grid.ground[i] + 0.03)


func _particles(node: CPUParticles3D, colour: Color, size: float, amount: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 5
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	mesh.material = material
	node.mesh = mesh
	node.amount = amount
	node.lifetime = 0.7
	node.emitting = false
	node.direction = Vector3.UP
	node.spread = 60.0
	node.initial_velocity_min = 0.4
	node.initial_velocity_max = 1.3
	add_child(node)


func _add(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	return instance
