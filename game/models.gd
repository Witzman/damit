extends RefCounted
## Kenney Nature Kit models (CC0, see assets/kenney_nature/License.txt).

const DIR := "res://assets/kenney_nature/"

static var _cache := {}


## The model's own mesh with its own materials.
static func mesh(name: String) -> Mesh:
	if not _cache.has(name):
		var scene: Node = load(DIR + name + ".glb").instantiate()
		var found := scene.find_children("*", "MeshInstance3D", true, false)
		_cache[name] = (found[0] as MeshInstance3D).mesh
		scene.free()
	return _cache[name]


## One surface, turned by yaw, centred on the origin and stretched to size.
static func fitted(name: String, size: Vector3, yaw := 0.0) -> ArrayMesh:
	var key := "%s %s %s" % [name, size, yaw]
	if not _cache.has(key):
		var source := mesh(name)
		var turn := Basis(Vector3.UP, yaw)
		var box := Transform3D(turn) * source.get_aabb()
		var scale := Basis.from_scale(size / box.size)
		var fit := Transform3D(scale * turn, -(scale * box.get_center()))
		var tool := SurfaceTool.new()
		for surface in source.get_surface_count():
			tool.append_from(source, surface, fit)
		_cache[key] = tool.commit()
	return _cache[key]
