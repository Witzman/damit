extends RefCounted
## The shape of the land: a winding creek, rounded banks, the road embankment, the
## gravel bar the player stands on and hills at the horizon. The road runs along X.

const HALF := 40.0
const STEP := 0.4

static var _noise: FastNoiseLite


static func height(x: float, z: float) -> float:
	_prepare()
	var rough := _noise.get_noise_2d(x * 4.0, z * 4.0)
	var wide := _noise.get_noise_2d(x, z)
	var away := absf(z)
	# the creek winds, but runs straight into the pipe
	var middle := _noise.get_noise_2d(0.0, z * 0.8) * 5.0 * smoothstep(6.0, 16.0, away)
	var half_width := 3.5 + _noise.get_noise_2d(40.0, z * 3.0) * 1.2
	var from_creek := absf(x - middle) - half_width
	var land := 0.55 + wide * 0.7 + rough * 0.12 \
		+ smoothstep(9.0, 34.0, absf(x - middle)) * (3.2 + wide * 4.0) \
		+ smoothstep(22.0, 40.0, away) * smoothstep(4.0, 18.0, absf(x - middle)) * 3.0
	if away <= 1.9:
		# under the road: filled up, except where the headwall and pipe are
		return -0.95 if from_creek < 0.4 else 0.92 + maxf(land - 0.92, 0.0) * 0.1
	var bed := -0.72 + rough * 0.14
	var ground := lerpf(bed, land, smoothstep(-0.7, 1.5, from_creek + rough * 0.8))
	# the embankment slopes down from the road to the land
	var slope := (1.0 - smoothstep(1.9, 4.5, away)) * smoothstep(0.0, 1.2, from_creek)
	ground = lerpf(ground, 0.92 + rough * 0.06, slope)
	return maxf(ground, _gravel_bar(x, z, rough))


## Flat where the player can walk, rounded off towards the water.
static func _gravel_bar(x: float, z: float, rough: float) -> float:
	var outside := maxf(maxf(absf(x) - 2.25, 4.08 - z), z - 5.9)
	return lerpf(0.58 + rough * 0.015, -2.0, smoothstep(0.0, 1.1 if z > 4.2 else 0.25, outside))


## A point on the earth bank the pipe comes out of. down: 0 at the road, 1 in the
## creek bed. side: 1 for the player's side of the road, -1 for the other.
static func bank_point(x: float, down: float, side: float) -> Vector3:
	_prepare()
	var rough := _noise.get_noise_2d(x * 11.0, down * 17.0 + side * 30.0)
	var lumps := _noise.get_noise_2d(x * 4.0 + 70.0, down * 6.0 + side * 30.0)
	# set back around the pipe, bulging and sloping out to both sides of it
	var beside := smoothstep(0.7, 2.4, absf(x))
	var z := 1.86 + rough * 0.18 + beside * (down * 1.25 + lumps * 0.7 * down)
	var y := lerpf(0.94, -0.98, down) + rough * 0.28 * minf(down * 4.0, 1.0)
	return Vector3(x, y, side * z)


## The embankment face on one side of the road.
static func bank(side: float) -> ArrayMesh:
	var across := 96
	var rows := 16
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows + 1:
		for column in across + 1:
			var x := -8.0 + column * 16.0 / across
			# the first row reaches back under the road
			var point := bank_point(x, maxf(row - 1, 0) / float(rows - 1), side)
			if row == 0:
				point.z = side * 1.6
			var stony := clampf(0.45 + _noise.get_noise_2d(x * 14.0, row * 9.0) * 1.6, 0.0, 1.0)
			var grass := (1.0 - stony) * (1.0 - smoothstep(2.0, 5.0, row))
			tool.set_color(Color(stony, grass, 0.0))
			# flat facets: broken earth, not a smooth skin
			tool.set_smooth_group(-1)
			tool.add_vertex(point)
	for row in rows:
		for column in across:
			var a := row * (across + 1) + column
			var b := a + across + 1
			var order: Array = [a, a + 1, b, a + 1, b + 1, b] if side > 0.0 else [a, b, a + 1, a + 1, b, b + 1]
			for index: int in order:
				tool.add_index(index)
	tool.deindex()
	tool.generate_normals()
	return tool.commit()


static func _prepare() -> void:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 11
		_noise.frequency = 0.09
		_noise.fractal_octaves = 4


static func mesh() -> ArrayMesh:
	var cells := int(HALF * 2.0 / STEP)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in cells + 1:
		for column in cells + 1:
			var x := -HALF + column * STEP
			var z := -HALF + row * STEP
			var y := height(x, z)
			var steep := Vector2(height(x + 0.3, z) - y, height(x, z + 0.3) - y).length() / 0.3
			# red: gravel (steep, wet, walked on), green: grass, the rest is soil
			var gravel := clampf(maxf(maxf(steep - 0.35, smoothstep(0.25, -0.2, y)),
				1.0 if _gravel_bar(x, z, 0.0) > 0.4 else 0.0), 0.0, 1.0)
			var grass := (1.0 - gravel) * smoothstep(0.2, 0.7, y + _noise.get_noise_2d(x * 9.0, z * 9.0))
			tool.set_color(Color(gravel, grass, 0.0))
			tool.add_vertex(Vector3(x, y, z))
	for row in cells:
		for column in cells:
			var a := row * (cells + 1) + column
			var b := a + cells + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()
