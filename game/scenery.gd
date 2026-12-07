extends Node3D
## Static Muskoka-flavoured backdrop: land, road, culvert, rocks, plants.
## EMBANKMENT and LEDGE are what can hide things from the player.
## The road runs along X at z = 0; the culvert passes under it along Z.

const Models := preload("res://game/models.gd")
const Materials := preload("res://game/materials.gd")
const Shapes := preload("res://game/shapes.gd")
const Terrain := preload("res://game/terrain.gd")
const WaterView := preload("res://game/water_view.gd")
const ROAD_TOP := 1.0
## x and z of the depth stake.
const STAKE := Vector2(1.55, 2.55)

var land: ShaderMaterial
## Plant batches; none of them may grow where the pond stood.
var green: Array[MultiMeshInstance3D] = []
const EMBANKMENT := AABB(Vector3(-40, -0.95, -2.0), Vector3(80, 1.9, 4.0))
const LEDGE := AABB(Vector3(-2.5, -1.1, 3.9), Vector3(5.0, 1.7, 2.6))


func _ready() -> void:
	var gravel := Materials.shared("gravel", Color(0.46, 0.4, 0.34), 0.8)
	var steel := Materials.shared("steel", Color(0.72, 0.62, 0.52), 1.2)
	var dark := _material(Color(0.015, 0.012, 0.01))

	land = ShaderMaterial.new()
	land.shader = preload("res://game/terrain.gdshader")
	land.set_shader_parameter("soil", preload("res://assets/ambientcg/ground_color.jpg"))
	land.set_shader_parameter("gravel", preload("res://assets/ambientcg/gravel_color.jpg"))
	land.set_shader_parameter("grass", preload("res://assets/ambientcg/grass_color.jpg"))
	land.set_shader_parameter("mud", preload("res://assets/ambientcg/mud_color.jpg"))
	land.set_shader_parameter("old_shore", WaterView.FLOOD_Y)
	show_water(WaterView.FLOOD_Y)
	_mesh(Terrain.mesh(), Vector3.ZERO, land)
	# road embankment and surface
	# headwall around the pipe; the land covers the rest of the embankment
	_box(Vector3(10, EMBANKMENT.size.y, EMBANKMENT.size.z), EMBANKMENT.get_center(), gravel)
	_box(Vector3(80, 0.1, 3.4), Vector3(0, ROAD_TOP - 0.04, 0), Materials.shared("asphalt", Color(0.45, 0.43, 0.42), 0.5))
	var paint := _material(Color(0.85, 0.7, 0.2))
	for i in range(-12, 13):
		_box(Vector3(1.0, 0.02, 0.1), Vector3(i * 2.4, ROAD_TOP + 0.015, 0), paint)
	# culvert: a corrugated steel pipe sticking out on both sides of the road
	for side in [-1.0, 1.0]:
		for rib in 6:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.6
			ring.outer_radius = 0.7
			_mesh(ring, Vector3(0, 0.1, side * (2.0 + rib * 0.065)), steel).rotation.x = PI / 2
		var hole := CylinderMesh.new()
		hole.top_radius = 0.62
		hole.bottom_radius = 0.62
		hole.height = 0.06
		_mesh(hole, Vector3(0, 0.1, side * 2.02), dark).rotation.x = PI / 2

	# depth stake beside the inlet: 5 cm stripes make the falling water readable
	var red := _material(Color(0.75, 0.16, 0.1))
	var white := _material(Color(0.92, 0.92, 0.88))
	for i in 20:
		_box(Vector3(0.08, 0.05, 0.08), Vector3(STAKE.x, 0.525 + i * 0.05, STAKE.y), red if i % 2 == 0 else white)

	var random := RandomNumberGenerator.new()
	random.seed = 7
	var rocks: Array[Transform3D] = []
	# boulders piled against the headwall, so it has no straight edges
	for i in 90:
		var side := -1.0 if i % 2 == 0 else 1.0
		var end := -1.0 if i % 6 == 0 else 1.0
		var x := side * random.randf_range(1.75, 5.2)
		var y := random.randf_range(-0.6, lerpf(0.0, 0.8, smoothstep(1.7, 4.0, absf(x))))
		rocks.append(_spot(random, Vector3(x, y, end * random.randf_range(1.95, 2.3)), 0.35, 0.85))
	# and along its top edge
	for i in 50:
		var x := random.randf_range(1.7, 5.2) * (-1.0 if i % 2 == 0 else 1.0)
		rocks.append(_spot(random, Vector3(x, 0.86, random.randf_range(1.85, 2.0)), 0.15, 0.35))
	# along the shores and strewn over the banks
	for i in 260:
		var z := random.randf_range(2.6, 26.0) * (-1.0 if i % 3 == 0 else 1.0)
		var x := random.randf_range(2.9, 6.0) * (-1.0 if i % 2 == 0 else 1.0)
		rocks.append(_spot(random, Vector3(x, Terrain.height(x, z), z), 0.12, 0.75 if i % 9 else 1.5))
	var pebbles: Array[Transform3D] = []
	for i in 500:
		var x := random.randf_range(-2.6, 2.6)
		var z := random.randf_range(3.9, 6.4)
		pebbles.append(_spot(random, Vector3(x, Terrain.height(x, z), z), 0.03, 0.11))
	var stone := Materials.shared("gravel", Color(0.42, 0.4, 0.36), 0.7)
	_scatter(Shapes.rock(0), rocks.slice(0, 200), stone)
	_scatter(Shapes.rock(1), rocks.slice(200), Materials.shared("ground", Color(0.55, 0.5, 0.42), 0.7))
	_scatter(Shapes.rock(2), pebbles, stone)

	var trees := {}
	for i in 750:
		var x := random.randf_range(-38.0, 38.0)
		var z := random.randf_range(-38.0, 36.0)
		var y := Terrain.height(x, z)
		# not in the water, not on the road, not around the player
		if y < 0.4 or absf(z) < 4.0 or (absf(x) < 6.0 and absf(z) < 8.0) or _was_pond(y, z):
			continue
		trees.get_or_add(i % 3, []).append(_spot(random, Vector3(x, y - 0.05, z), 1.2, 3.6))
	for variant: int in trees:
		green.append(_scatter(Shapes.pine(variant), trees[variant], Materials.foliage()))

	var reeds: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var stumps: Array[Transform3D] = []
	var lilies: Array[Transform3D] = []
	for i in 1400:
		var z := random.randf_range(2.6, 26.0) * (-1.0 if i % 4 == 0 else 1.0)
		var x := random.randf_range(2.4, 11.0) * (-1.0 if i % 2 == 0 else 1.0)
		var y := Terrain.height(x, z)
		if y > 0.15 and not _was_pond(y - 0.02, z):
			reeds.append(_spot(random, Vector3(x, y - 0.02, z), 0.6, 1.9))
			if i % 29 == 0:
				bushes.append(_spot(random, Vector3(x, y, z), 1.0, 2.2))
		if y > 0.15 and i % 83 == 0:
				stumps.append(_spot(random, Vector3(x, y, z), 1.0, 1.8))
		if i % 45 == 0:
			# downstream only: upstream the water level moves
			lilies.append(_spot(random, Vector3(random.randf_range(-2.4, 2.4), -0.17, -random.randf_range(4.0, 22.0)), 1.0, 1.8))
	green.append(_scatter(Shapes.grass(), reeds, Materials.foliage()))
	green.append(_batch("plant_bush", bushes))
	_batch("stump_old", stumps)
	_batch("lily_large", lilies)


func _spot(random: RandomNumberGenerator, at: Vector3, smallest: float, largest: float) -> Transform3D:
	var basis := Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(Vector3.ONE * random.randf_range(smallest, largest))
	return Transform3D(basis, at)


func show_water(level: float) -> void:
	land.set_shader_parameter("water_level", level)


## Upstream of the road, below where the water stood: bare mud.
func _was_pond(y: float, z: float) -> bool:
	return z > 0.0 and y < WaterView.FLOOD_Y


func _batch(model: String, places: Array) -> MultiMeshInstance3D:
	return _scatter(Models.mesh(model), places)


## Many copies of one mesh in as few draw calls as it has surfaces.
func _scatter(mesh: Mesh, places: Array, material: Material = null) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = places.size()
	for i in places.size():
		multimesh.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	# headless Godot does not give the transforms back, so tests read them here
	instance.set_meta("places", places)
	instance.material_override = material
	add_child(instance)
	return instance


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material


func _mesh(mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	add_child(instance)
	return instance


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, at, material)
