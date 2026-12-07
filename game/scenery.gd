extends Node3D
## Static Muskoka-flavoured backdrop: creek bed, road, culvert, ledge, rocks, pines.
## The road runs along X at z = 0; the culvert passes under it along Z.

const ROAD_TOP := 1.0
const EMBANKMENT := AABB(Vector3(-40, -0.95, -2.0), Vector3(80, 1.9, 4.0))
const LEDGE := AABB(Vector3(-2.5, -1.1, 3.9), Vector3(5.0, 1.7, 2.6))


func _ready() -> void:
	var grass := _material(Color(0.27, 0.36, 0.19))
	var gravel := _material(Color(0.45, 0.42, 0.37))
	var rock := _material(Color(0.42, 0.43, 0.45))
	var steel := _material(Color(0.55, 0.58, 0.6))
	var dark := _material(Color(0.04, 0.04, 0.04))

	_box(Vector3(80, 1, 80), Vector3(0, -1.2, 0), _material(Color(0.2, 0.17, 0.12)))
	# banks left and right of the creek
	for side in [-1.0, 1.0]:
		_box(Vector3(30, 2, 60), Vector3(side * 19.0, -0.4, 0), grass)
	# road embankment and surface
	_box(EMBANKMENT.size, EMBANKMENT.get_center(), gravel)
	_box(Vector3(80, 0.1, 3.4), Vector3(0, ROAD_TOP - 0.04, 0), _material(Color(0.2, 0.2, 0.21)))
	var paint := _material(Color(0.85, 0.7, 0.2))
	for i in range(-12, 13):
		_box(Vector3(1.0, 0.02, 0.1), Vector3(i * 2.4, ROAD_TOP + 0.015, 0), paint)
	# culvert: pipe mouths on both sides of the road
	for side in [-1.0, 1.0]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.6
		ring.outer_radius = 0.75
		_mesh(ring, Vector3(0, 0.1, side * 2.05), steel).rotation.x = PI / 2
		var hole := CylinderMesh.new()
		hole.top_radius = 0.6
		hole.bottom_radius = 0.6
		hole.height = 0.06
		_mesh(hole, Vector3(0, 0.1, side * 2.02), dark).rotation.x = PI / 2
	# gravel ledge the player stands on
	_box(LEDGE.size, LEDGE.get_center(), gravel)

	var random := RandomNumberGenerator.new()
	random.seed = 7
	var stone := SphereMesh.new()
	stone.radial_segments = 6
	stone.rings = 3
	for i in 40:
		var side := -1.0 if i % 2 == 0 else 1.0
		var m := _mesh(stone, Vector3(side * random.randf_range(3.5, 4.8), 0.5, random.randf_range(-12, 12)), rock)
		m.scale = Vector3.ONE * random.randf_range(0.3, 0.9)

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.18
	trunk.height = 1.2
	trunk.radial_segments = 5
	var crown := CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 1.1
	crown.height = 2.8
	crown.radial_segments = 7
	var bark := _material(Color(0.3, 0.2, 0.12))
	var pine := _material(Color(0.12, 0.27, 0.17))
	for i in 140:
		var x := random.randf_range(5.5, 28.0) * (-1.0 if i % 2 == 0 else 1.0)
		var z := random.randf_range(-28.0, 28.0)
		if absf(z) < 3.0:
			continue
		var size := random.randf_range(0.8, 1.7)
		_mesh(trunk, Vector3(x, 0.6 + 0.6 * size, z), bark).scale = Vector3.ONE * size
		_mesh(crown, Vector3(x, 0.6 + 2.4 * size, z), pine).scale = Vector3.ONE * size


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
