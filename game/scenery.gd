extends Node3D
## Static Muskoka-flavoured backdrop: creek bed, road, culvert, ledge, rocks, pines.
## The road runs along X at z = 0; the culvert passes under it along Z.

const Models := preload("res://game/models.gd")
const Materials := preload("res://game/materials.gd")
const Shapes := preload("res://game/shapes.gd")
const ROAD_TOP := 1.0
## x and z of the depth stake.
const STAKE := Vector2(1.55, 2.55)
const EMBANKMENT := AABB(Vector3(-40, -0.95, -2.0), Vector3(80, 1.9, 4.0))
const LEDGE := AABB(Vector3(-2.5, -1.1, 3.9), Vector3(5.0, 1.7, 2.6))


func _ready() -> void:
	var grass := Materials.shared("grass", Color(0.5, 0.55, 0.36), 0.6)
	var gravel := Materials.shared("gravel", Color(0.46, 0.4, 0.34), 0.8)
	var steel := Materials.shared("steel", Color(0.72, 0.62, 0.52), 1.2)
	var dark := _material(Color(0.015, 0.012, 0.01))

	_box(Vector3(80, 1, 80), Vector3(0, -1.2, 0), Materials.shared("ground", Color(0.6, 0.5, 0.4), 0.5))
	# banks left and right of the creek
	for side in [-1.0, 1.0]:
		_box(Vector3(30, 2, 60), Vector3(side * 19.0, -0.4, 0), grass)
	# road embankment and surface
	_box(EMBANKMENT.size, EMBANKMENT.get_center(), gravel)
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
	# gravel ledge the player stands on
	_box(LEDGE.size, LEDGE.get_center(), gravel)

	# depth stake beside the inlet: 5 cm stripes make the falling water readable
	var red := _material(Color(0.75, 0.16, 0.1))
	var white := _material(Color(0.92, 0.92, 0.88))
	for i in 20:
		_box(Vector3(0.08, 0.05, 0.08), Vector3(STAKE.x, 0.525 + i * 0.05, STAKE.y), red if i % 2 == 0 else white)

	var random := RandomNumberGenerator.new()
	random.seed = 7
	var rocks: Array[Transform3D] = []
	for i in 40:
		var side := -1.0 if i % 2 == 0 else 1.0
		rocks.append(_spot(random, Vector3(side * random.randf_range(3.5, 4.8), 0.4, random.randf_range(-12, 12)), 0.5, 1.4))
	_scatter(Shapes.rock(0), rocks.slice(0, 20), Materials.shared("gravel", Color(0.42, 0.4, 0.36), 0.7))
	_scatter(Shapes.rock(1), rocks.slice(20), Materials.shared("ground", Color(0.55, 0.5, 0.42), 0.7))

	var trees := {}
	for i in 420:
		var x := random.randf_range(5.5, 30.0) * (-1.0 if i % 2 == 0 else 1.0)
		var z := random.randf_range(-34.0, 30.0)
		if absf(z) < 3.0:
			continue
		trees.get_or_add(i % 3, []).append(_spot(random, Vector3(x, 0.55, z), 1.5, 3.4))
	for variant: int in trees:
		_scatter(Shapes.pine(variant), trees[variant], Materials.foliage())

	var reeds: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var stumps: Array[Transform3D] = []
	var lilies: Array[Transform3D] = []
	for i in 450:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := random.randf_range(3.0, 24.0) * (-1.0 if i % 5 == 0 else 1.0)
		reeds.append(_spot(random, Vector3(side * random.randf_range(4.1, 6.5), 0.58, z), 1.2, 2.4))
		if i % 23 == 0:
			bushes.append(_spot(random, Vector3(side * random.randf_range(5.0, 9.0), 0.58, z), 1.2, 2.2))
		if i % 71 == 0:
			stumps.append(_spot(random, Vector3(side * random.randf_range(4.5, 8.0), 0.58, z), 1.0, 1.8))
		if i % 31 == 0:
			# downstream only: upstream the water level moves
			lilies.append(_spot(random, Vector3(random.randf_range(-3.2, 3.2), -0.17, -random.randf_range(4.0, 22.0)), 1.0, 1.8))
	_scatter(Shapes.grass(), reeds, Materials.foliage())
	_batch("plant_bush", bushes)
	_batch("stump_old", stumps)
	_batch("lily_large", lilies)


func _spot(random: RandomNumberGenerator, at: Vector3, smallest: float, largest: float) -> Transform3D:
	var basis := Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(Vector3.ONE * random.randf_range(smallest, largest))
	return Transform3D(basis, at)


func _batch(model: String, places: Array) -> void:
	_scatter(Models.mesh(model), places)


## Many copies of one mesh in as few draw calls as it has surfaces.
func _scatter(mesh: Mesh, places: Array, material: Material = null) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = places.size()
	for i in places.size():
		multimesh.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = material
	add_child(instance)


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
