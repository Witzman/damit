extends Node3D
## Draws a DamGrid: the mud as one mesh and the water running over it as another,
## both rebuilt from the grid a few times a second. Also turns a mouse position into
## the cell under it.

const DamGrid := preload("res://logic/dam_grid.gd")
const Materials := preload("res://game/materials.gd")
## World position of cell 0,0.
const ORIGIN := Vector3(-2.35, 0.0, 2.95)
const REDRAW_EVERY := 1.0 / 20.0

var grid: DamGrid
var _dam := ArrayMesh.new()
var _water := ArrayMesh.new()
var _since := 0.0


func _init() -> void:
	var mud := Materials.textured("mud", Color.WHITE, 1.4)
	mud.vertex_color_use_as_albedo = true
	mud.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add(_dam, mud)
	var stream := ShaderMaterial.new()
	stream.shader = preload("res://game/stream.gdshader")
	_add(_water, stream)


func show_grid(shown: DamGrid) -> void:
	grid = shown
	redraw()


## Redraws now when it is time to (or always, with delta -1).
func update(delta: float) -> void:
	_since -= delta
	if _since <= 0.0:
		_since = REDRAW_EVERY
		redraw()


func world(cell: Vector2, y: float) -> Vector3:
	return Vector3(ORIGIN.x + cell.x * DamGrid.CELL, y, ORIGIN.z + cell.y * DamGrid.CELL)


## The ground cell the ray from the camera through the screen point hits, or (-1, -1).
func cell_at(camera: Camera3D, point: Vector2) -> Vector2:
	var from := camera.project_ray_origin(point)
	var along := camera.project_ray_normal(point)
	for step in 400:
		var at := from + along * (step * 0.04)
		var x := int(floorf((at.x - ORIGIN.x) / DamGrid.CELL + 0.5))
		var z := int(floorf((at.z - ORIGIN.z) / DamGrid.CELL + 0.5))
		if x >= 0 and x < DamGrid.NX and z >= 0 and z < DamGrid.NZ \
				and at.y <= grid.ground[z * DamGrid.NX + x]:
			return Vector2(x, z)
	return Vector2(-1, -1)


## The cell of a column whose ground is highest.
func crest(x: int) -> Vector3:
	var best := 0
	for z in DamGrid.NZ:
		if grid.ground[z * DamGrid.NX + x] > grid.ground[best * DamGrid.NX + x]:
			best = z
	return world(Vector2(x, best), grid.ground[best * DamGrid.NX + x])


func redraw() -> void:
	# one ring of extra vertices drops to the creek bed: the sides of the dam
	var wide := DamGrid.NX + 2
	var long := DamGrid.NZ + 2
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var wet_points := PackedVector3Array()
	var wet_colours := PackedColorArray()
	var wet_dirs := PackedVector2Array()
	for row in long:
		for column in wide:
			var x := clampi(column - 1, 0, DamGrid.NX - 1)
			var z := clampi(row - 1, 0, DamGrid.NZ - 1)
			var i := z * DamGrid.NX + x
			var edge := column == 0 or column == wide - 1 or row == 0 or row == long - 1
			points.append(world(Vector2(x, z), -0.8 if edge else grid.ground[i]))
			# loose mud is light and brown, packed mud dark and grey
			var loose := (grid.soft[i] - 0.4) / 1.4
			var colour := Color(0.36, 0.34, 0.33).lerp(Color(1.0, 0.72, 0.45), loose)
			colours.append(colour.darkened(0.45) if grid.depth[i] > 0.004 else colour)
			var deep := grid.depth[i]
			wet_points.append(world(Vector2(x, z), grid.ground[i] + (deep if deep > 0.004 else -0.03)))
			wet_colours.append(Color(clampf(grid.flow[i] * 45.0, 0.0, 1.0), clampf(deep * 2.0, 0.0, 1.0), 0.0,
				1.0 if deep > 0.004 else 0.0))
			wet_dirs.append(grid.push[i].limit_length(1.0) if grid.push[i].length() > 0.001 else Vector2.ZERO)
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


func _add(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	add_child(instance)
	return instance
