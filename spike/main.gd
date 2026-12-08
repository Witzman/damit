extends Node3D
## THROWAWAY (#49): is working on a dam from above fun, and fast enough?

const Sim := preload("res://spike/sim.gd")
const Scenery := preload("res://game/scenery.gd")
const Sounds := preload("res://game/sounds.gd")
const Notes := preload("res://game/notes.gd")
const Materials := preload("res://game/materials.gd")
## World position of cell 0,0.
const ORIGIN := Vector3(-2.35, 0.0, 2.95)
const STICKS := 26

var sim: Sim
var scenery: Scenery
var sounds: Sounds
var camera := Camera3D.new()
var yaw := 0.55
var pitch := 0.75
var distance := 5.2
var _seed := 1
var _dam := ArrayMesh.new()
var _water := ArrayMesh.new()
var _pond: MeshInstance3D
var _pool: MeshInstance3D
var _pool_look := ShaderMaterial.new()
var _cursor: MeshInstance3D
var _sticks: Array[MeshInstance3D] = []
var _adrift := {}
var _spray := CPUParticles3D.new()
var _mud := CPUParticles3D.new()
var _label := Label.new()
var _redraw := 0.0
var _cracked := -1


func _ready() -> void:
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.72, 0.58, 0.46)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.55, 0.55, 0.62)
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 40, 0)
	sun.light_color = Color(1.0, 0.8, 0.58)
	sun.shadow_enabled = true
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

	var mud := Materials.textured("mud", Color.WHITE, 1.4)
	mud.vertex_color_use_as_albedo = true
	mud.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add(_dam, mud)
	var water := ShaderMaterial.new()
	water.shader = preload("res://spike/water.gdshader")
	_add(_water, water)

	var plane := PlaneMesh.new()
	plane.size = Vector2(11.0, 16.0)
	var pond_look := ShaderMaterial.new()
	pond_look.shader = preload("res://game/water.gdshader")
	_pond = _add(plane, pond_look)
	var small := PlaneMesh.new()
	small.size = Vector2(4.8, 1.0)
	small.subdivide_width = 60
	small.subdivide_depth = 14
	_pool_look.shader = preload("res://spike/pool.gdshader")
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
	var layer := CanvasLayer.new()
	add_child(layer)
	_label.position = Vector2(30, 20)
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_constant_override("outline_size", 8)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(_label)
	var notes := Notes.new()
	notes.state = func() -> Dictionary: return {
		"spike": 49, "seed": _seed, "surface": sim.surface, "outflow": sim.outflow,
		"breaches": sim.breaches, "fps": Engine.get_frames_per_second()}
	add_child(notes)
	new_dam(_seed)


func new_dam(dam_seed: int) -> void:
	sim = Sim.new(dam_seed)
	_adrift.clear()
	var random := RandomNumberGenerator.new()
	random.seed = dam_seed
	for stick in _sticks:
		var cell := Vector2(random.randf_range(2, Sim.NX - 3), random.randf_range(7, 15))
		stick.set_meta("cell", cell)
		stick.rotation = Vector3(random.randf_range(-0.3, 0.3), random.randf_range(-1.0, 1.0), PI / 2 + random.randf_range(-0.4, 0.4))
	_draw_grid()


func _process(delta: float) -> void:
	_look()
	var aimed := _aimed()
	_cursor.visible = aimed.x >= 0.0
	_mud.emitting = false
	if aimed.x >= 0.0:
		var i := int(aimed.y) * Sim.NX + int(aimed.x)
		_cursor.position = _world(aimed, sim.ground[i] + 0.02)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			if sim.dig(aimed, 2.4, delta * 0.4) > 0.0:
				_mud.position = _cursor.position
				_mud.emitting = true
	sim.advance(delta)
	_redraw -= delta
	if _redraw <= 0.0:
		_redraw = 1.0 / 20.0
		_draw_grid()
	_move_sticks(delta)

	_pond.position = Vector3(0, sim.surface - 0.005, ORIGIN.z + Sim.NZ * Sim.CELL + 7.9)
	var strength := clampf(sim.outflow / 0.8, 0.0, 1.0)
	_pool.position = Vector3(0, 0.12 + 0.2 * strength, 2.45)
	_pool_look.set_shader_parameter("strength", strength)
	scenery.show_water(sim.surface)
	sounds.set_flow(strength)
	if sim.cracking >= 0:
		if _cracked < 0:
			sounds.play("jerk")
		_spray.position = _crest(sim.cracking)
		_spray.emitting = true
	else:
		_spray.emitting = false
		if _cracked >= 0:
			sounds.play("breakthrough")
	_cracked = sim.cracking
	_label.text = "FPS: %d\nWater: %d cm above normal\nFlow: %d l/s%s\n\nLeft mouse: dig    Right mouse: turn    Wheel: zoom    R: new dam" % [
		Engine.get_frames_per_second(), roundi((sim.surface - Sim.FLOOR) * 100.0), roundi(sim.outflow * 1000.0),
		"\nSomething is giving way..." if sim.cracking >= 0 else ""]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		yaw -= event.relative.x * 0.005
		pitch = clampf(pitch + event.relative.y * 0.004, 0.25, 1.45)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(2.0, distance * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(10.0, distance / 0.9)
	elif event.is_action_pressed("restart"):
		_seed += 1
		new_dam(_seed)


func _look() -> void:
	var target := Vector3(0, 0.7, 3.4)
	camera.position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
	camera.look_at(target)


## The cell under the mouse, or (-1, -1).
func _aimed() -> Vector2:
	var mouse := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mouse)
	var along := camera.project_ray_normal(mouse)
	for step in 400:
		var at := from + along * (step * 0.04)
		var x := int(floorf((at.x - ORIGIN.x) / Sim.CELL + 0.5))
		var z := int(floorf((at.z - ORIGIN.z) / Sim.CELL + 0.5))
		if x >= 0 and x < Sim.NX and z >= 0 and z < Sim.NZ and at.y <= sim.ground[z * Sim.NX + x]:
			return Vector2(x, z)
	return Vector2(-1, -1)


func _world(cell: Vector2, y: float) -> Vector3:
	return Vector3(ORIGIN.x + cell.x * Sim.CELL, y, ORIGIN.z + cell.y * Sim.CELL)


func _crest(x: int) -> Vector3:
	var best := 0
	for z in Sim.NZ:
		if sim.ground[z * Sim.NX + x] > sim.ground[best * Sim.NX + x]:
			best = z
	return _world(Vector2(x, best), sim.ground[best * Sim.NX + x])


func _draw_grid() -> void:
	# one ring of extra vertices drops to the creek bed: the sides of the dam
	var wide := Sim.NX + 2
	var long := Sim.NZ + 2
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var wet_points := PackedVector3Array()
	var wet_colours := PackedColorArray()
	var wet_dirs := PackedVector2Array()
	for row in long:
		for column in wide:
			var x := clampi(column - 1, 0, Sim.NX - 1)
			var z := clampi(row - 1, 0, Sim.NZ - 1)
			var i := z * Sim.NX + x
			var edge := column == 0 or column == wide - 1 or row == 0 or row == long - 1
			points.append(_world(Vector2(x, z), -0.8 if edge else sim.ground[i]))
			# loose mud is light and brown, packed mud dark and grey
			var loose := (sim.soft[i] - 0.4) / 1.4
			var colour := Color(0.36, 0.34, 0.33).lerp(Color(1.0, 0.72, 0.45), loose)
			colours.append(colour.darkened(0.45) if sim.depth[i] > 0.004 else colour)
			var deep := sim.depth[i]
			wet_points.append(_world(Vector2(x, z), sim.ground[i] + (deep if deep > 0.004 else -0.03)))
			wet_colours.append(Color(clampf(sim.flow[i] * 45.0, 0.0, 1.0), clampf(deep * 2.0, 0.0, 1.0), 0.0,
				1.0 if deep > 0.004 else 0.0))
			wet_dirs.append(sim.push[i].limit_length(1.0) if sim.push[i].length() > 0.001 else Vector2.ZERO)
	_surface(_dam, points, colours, PackedVector2Array(), wide, long)
	_surface(_water, wet_points, wet_colours, wet_dirs, wide, long)


func _surface(mesh: ArrayMesh, points: PackedVector3Array, colours: PackedColorArray,
		dirs: PackedVector2Array, wide: int, long: int) -> void:
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	for row in long:
		for column in wide:
			var i := row * wide + column
			var dx := points[i + (1 if column < wide - 1 else 0)] - points[i - (1 if column > 0 else 0)]
			var dz := points[i + (wide if row < long - 1 else 0)] - points[i - (wide if row > 0 else 0)]
			var normal := dz.cross(dx).normalized()
			normals.append(normal if normal != Vector3.ZERO else Vector3.UP)
			if row < long - 1 and column < wide - 1:
				index.append_array(PackedInt32Array([i, i + 1, i + wide, i + 1, i + wide + 1, i + wide]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	if not dirs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = dirs
	arrays[Mesh.ARRAY_INDEX] = index
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Sticks lie on the dam until the water takes them; then they ride it to the pipe.
func _move_sticks(delta: float) -> void:
	for n in _sticks.size():
		var stick := _sticks[n]
		var cell: Vector2 = stick.get_meta("cell")
		var x := clampi(roundi(cell.x), 0, Sim.NX - 1)
		var z := clampi(roundi(cell.y), 0, Sim.NZ - 1)
		var i := z * Sim.NX + x
		if _adrift.has(n):
			var age: float = _adrift[n] + delta
			_adrift[n] = age
			# circle in the pool, then gone down the pipe
			var turn := age * 3.0 + n
			var round := maxf(0.05, 0.7 - age * 0.09)
			stick.position = Vector3(cos(turn) * round, _pool.position.y, 2.4 + sin(turn) * round * 0.5)
			stick.rotation.y += delta * 2.0
			stick.visible = age < 7.5
		elif sim.flow[i] > 0.008 and sim.depth[i] > 0.03:
			cell += sim.push[i].normalized() * delta * 8.0 + Vector2(0, -delta * 2.0)
			stick.rotation.y += delta * (1.5 if n % 2 else -1.5)
			stick.set_meta("cell", cell)
			stick.position = _world(cell, sim.ground[i] + sim.depth[i])
			if cell.y < 0.5:
				_adrift[n] = 0.0
		else:
			stick.visible = true
			stick.position = _world(cell, sim.ground[i] + 0.03)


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
