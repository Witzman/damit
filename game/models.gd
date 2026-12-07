extends RefCounted
## Kenney Nature Kit models (CC0, see assets/kenney_nature/License.txt).

const DIR := "res://assets/kenney_nature/"

## The kit's pastel colours, by material name, repainted for Muskoka.
const COLORS := {
	"leafsDark": Color(0.13, 0.29, 0.17), "leafsGreen": Color(0.27, 0.47, 0.2),
	"grass": Color(0.36, 0.46, 0.2), "dirt": Color(0.43, 0.42, 0.4),
	"_defaultMat": Color(0.55, 0.55, 0.53), "woodBark": Color(0.37, 0.25, 0.15),
	"woodBarkDark": Color(0.28, 0.19, 0.12), "woodInner": Color(0.72, 0.56, 0.36),
}

static var _cache := {}


## The model's own mesh with its own materials.
static func mesh(name: String) -> Mesh:
	if not _cache.has(name):
		var scene: Node = load(DIR + name + ".glb").instantiate()
		var found := scene.find_children("*", "MeshInstance3D", true, false)
		var model: Mesh = (found[0] as MeshInstance3D).mesh.duplicate()
		for surface in model.get_surface_count():
			var material: BaseMaterial3D = model.surface_get_material(surface).duplicate()
			material.albedo_color = COLORS.get(material.resource_name, material.albedo_color)
			if name.begins_with("rock") and material.resource_name == "grass":
				material.albedo_color = Color(0.33, 0.37, 0.27)
			model.surface_set_material(surface, material)
		_cache[name] = model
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
