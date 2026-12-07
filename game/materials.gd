extends RefCounted
## Photo textures (ambientCG, CC0) as materials. Colours of the whole look live here.

const DIR := "res://assets/ambientcg/"

static var _cache := {}


## Textured and projected from all sides, so any generated mesh can wear it.
static func textured(name: String, tint := Color.WHITE, repeat := 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(DIR + name + "_color.jpg")
	material.albedo_color = tint
	material.normal_enabled = true
	material.normal_texture = load(DIR + name + "_normal.jpg")
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * repeat
	material.roughness = 1.0
	return material


## The same one again for the same arguments, for static scenery.
static func shared(name: String, tint := Color.WHITE, repeat := 1.0) -> StandardMaterial3D:
	var key := "%s %s %s" % [name, tint, repeat]
	if not _cache.has(key):
		var material := textured(name, tint, repeat)
		material.uv1_world_triplanar = true
		_cache[key] = material
	return _cache[key]


## Coloured per vertex, both sides: leaves, needles, grass.
static func foliage() -> StandardMaterial3D:
	if not _cache.has("foliage"):
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.roughness = 0.9
		_cache["foliage"] = material
	return _cache["foliage"]
