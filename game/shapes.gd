extends RefCounted
## Generated meshes: crooked sticks, lumps, leaves, pines, grass.

static var _cache := {}


## A tapered, bent stick from a to b added to the tool.
static func stick(tool: SurfaceTool, random: RandomNumberGenerator, a: Vector3, b: Vector3,
		radius: float, color := Color.WHITE, sides := 6) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := along.cross(side)
	var rings: Array[Array] = []
	var parts := 4
	for i in parts + 1:
		var t := float(i) / parts
		var bend := radius * 1.6 if i > 0 and i < parts else 0.0
		var at := a.lerp(b, t) + side * random.randf_range(-bend, bend) + other * random.randf_range(-bend, bend)
		var width := radius * lerpf(1.0, 0.6, t) * random.randf_range(0.85, 1.15)
		var ring: Array[Vector3] = []
		for s in sides:
			var angle := TAU * s / sides
			ring.append(at + (side * cos(angle) + other * sin(angle)) * width)
		rings.append(ring)
	for i in parts:
		for s in sides:
			var n := (s + 1) % sides
			_triangle(tool, rings[i][s], rings[i + 1][s], rings[i + 1][n], color)
			_triangle(tool, rings[i][s], rings[i + 1][n], rings[i][n], color)
	for end: int in [0, parts]:
		var middle := Vector3.ZERO
		for point: Vector3 in rings[end]:
			middle += point / sides
		for s in sides:
			var n := (s + 1) % sides
			if end == 0:
				_triangle(tool, middle, rings[end][s], rings[end][n], color)
			else:
				_triangle(tool, middle, rings[end][n], rings[end][s], color)


## A pointed leaf around a point, tilted at random.
static func leaf(tool: SurfaceTool, random: RandomNumberGenerator, at: Vector3, size: float, color: Color) -> void:
	var turn := Basis.from_euler(Vector3(random.randf_range(-0.9, 0.9), random.randf_range(0, TAU), random.randf_range(-0.9, 0.9)))
	var tip := turn * Vector3(size, 0, 0)
	var wide := turn * Vector3(0, 0, size * 0.55)
	_triangle(tool, at - tip, at + wide, at + tip, color)
	_triangle(tool, at - tip, at + tip, at - wide, color)


## A rough ball: mud clods and rocks.
static func lump(tool: SurfaceTool, random: RandomNumberGenerator, at: Vector3, size: Vector3, color := Color.WHITE) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 1.3
	var rows := 7
	var around := 10
	var points: Array[Array] = []
	for r in rows + 1:
		var ring: Array[Vector3] = []
		var polar := PI * r / rows
		for s in around:
			var angle := TAU * s / around
			var out := Vector3(sin(polar) * cos(angle), cos(polar), sin(polar) * sin(angle))
			ring.append(at + out * size * 0.5 * (1.0 + noise.get_noise_3dv(out) * 0.7))
		points.append(ring)
	for r in rows:
		for s in around:
			var n := (s + 1) % around
			_triangle(tool, points[r][s], points[r + 1][s], points[r + 1][n], color, true)
			_triangle(tool, points[r][s], points[r + 1][n], points[r][n], color, true)


static func start() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


## Finished mesh, centred on the origin and no larger than limit.
static func finish_within(tool: SurfaceTool, limit: Vector3) -> ArrayMesh:
	tool.generate_normals()
	var mesh := tool.commit()
	var box := mesh.get_aabb()
	# a hair inside the limit: scaled floats can land just above it
	limit *= 0.999
	var shrink := Vector3(minf(1.0, limit.x / box.size.x), minf(1.0, limit.y / box.size.y), minf(1.0, limit.z / box.size.z))
	var scale := Basis.from_scale(shrink)
	var fit := SurfaceTool.new()
	fit.append_from(mesh, 0, Transform3D(scale, -(scale * box.get_center())))
	return fit.commit()


## A white pine about 1.4 high, standing on the origin.
static func pine(variant: int) -> ArrayMesh:
	var key := "pine %d" % variant
	if not _cache.has(key):
		var random := RandomNumberGenerator.new()
		random.seed = 100 + variant
		var tool := start()
		var height := 1.3 + variant * 0.15
		stick(tool, random, Vector3.ZERO, Vector3(0, height, 0), 0.035, Color(0.2, 0.13, 0.08))
		var tiers := 13
		for tier in tiers:
			var t := float(tier) / tiers
			var y := lerpf(0.28, height, t)
			var reach := lerpf(0.42 - variant * 0.04, 0.05, t)
			for b in 7:
				var angle := TAU * b / 7 + tier * 0.9 + random.randf_range(-0.3, 0.3)
				var out := Vector3(cos(angle), 0, sin(angle))
				var across := out.cross(Vector3.UP) * reach * 0.28
				var root := Vector3(0, y + 0.05, 0)
				var middle := root + out * reach * 0.55 + Vector3(0, -0.03, 0)
				var tip := root + out * reach * random.randf_range(0.85, 1.15) + Vector3(0, -0.11, 0)
				var green := Color(0.07, 0.17, 0.09).lerp(Color(0.2, 0.3, 0.11), random.randf())
				_triangle(tool, root, middle + across, tip, green)
				_triangle(tool, root, tip, middle - across, green)
		tool.generate_normals()
		_cache[key] = tool.commit()
	return _cache[key]


## A clump of grass or sedge, standing on the origin.
static func grass() -> ArrayMesh:
	if not _cache.has("grass"):
		var random := RandomNumberGenerator.new()
		random.seed = 5
		var tool := start()
		for i in 45:
			var at := Vector3(random.randf_range(-0.12, 0.12), 0, random.randf_range(-0.12, 0.12))
			var tip := at * 2.0 + Vector3(0, random.randf_range(0.12, 0.34), 0)
			var wide := Vector3(0.009, 0, 0).rotated(Vector3.UP, random.randf_range(0, TAU))
			var color := Color(0.24, 0.32, 0.1).lerp(Color(0.44, 0.37, 0.15), random.randf())
			_triangle(tool, at - wide, tip, at + wide, color)
		tool.generate_normals()
		_cache["grass"] = tool.commit()
	return _cache["grass"]


static func rock(variant: int) -> ArrayMesh:
	var key := "rock %d" % variant
	if not _cache.has(key):
		var random := RandomNumberGenerator.new()
		random.seed = 40 + variant
		var tool := start()
		lump(tool, random, Vector3.ZERO, Vector3(0.8, 0.55, 0.65))
		tool.generate_normals()
		_cache[key] = tool.commit()
	return _cache[key]


static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color,
		smooth := false) -> void:
	for point: Vector3 in [a, b, c]:
		tool.set_color(color)
		tool.set_smooth_group(0 if smooth else -1)
		tool.add_vertex(point)
