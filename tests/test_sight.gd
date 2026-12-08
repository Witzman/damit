extends "res://tests/case.gd"
## Nothing the player has to see may hide behind the ledge or the road.

const Main := preload("res://game/main.tscn")
const Player := preload("res://game/player.gd")
const Scenery := preload("res://game/scenery.gd")


func _eyes() -> Array[Vector3]:
	var eyes: Array[Vector3] = []
	var area: AABB = Player.AREA
	for x: float in [area.position.x, 0.0, area.end.x]:
		for z: float in [area.position.z, area.end.z]:
			eyes.append(Vector3(x, area.position.y + Player.EYE_HEIGHT, z))
	return eyes


func _visible(eye: Vector3, point: Vector3) -> bool:
	return Scenery.LEDGE.intersects_segment(eye, point) == null \
		and Scenery.EMBANKMENT.intersects_segment(eye, point) == null


func test_every_piece_is_visible_from_the_whole_ledge() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	for dam_seed in 20:
		main.new_round(dam_seed)
		for node: Node3D in main.dam_view.nodes.values():
			for eye in _eyes():
				check(_visible(eye, node.position), "seed %d: %s hidden from %s" % [dam_seed, node.position, eye])
	main.free()


## Takes the top layers off some columns.
func _notch(main: Node, columns: int, down_to := 3) -> void:
	var model: RefCounted = main.dam_view.model
	for id: int in model.pieces:
		if model.pieces[id].column < columns and model.pieces[id].layer > down_to:
			model._gone[id] = true


func test_outflow_is_visible_while_water_drains() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	_notch(main, 6, 0)
	for step in 4:
		main.advance_round(20.0)
		var flow: Node3D = main.water_view.flow
		check(flow.visible, "no flow shown")
		for eye in _eyes():
			check(_visible(eye, flow.position), "flow at %s hidden from %s" % [flow.position, eye])
	main.free()


func test_the_current_grows_with_the_opening() -> void:
	var widths: Array[float] = []
	for columns: int in [1, 2, 3]:
		var main: Node = load("res://game/main.tscn").instantiate()
		tree.root.add_child(main)
		_notch(main, columns)
		main.advance_round(0.05)
		check(main.water_view.flow.visible, "no current at %d" % columns)
		widths.append(main.water_view.flow.scale.x)
		main.free()
	check(widths[1] > widths[0] and widths[2] > widths[1], "same current: %s" % [widths])


func test_one_water_level_and_mud_where_the_water_was() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	tree.root.add_child(main)
	var scenery: Node = main.scenery
	var water_view: Node = main.water_view
	for down_to: int in [3, 0]:
		_notch(main, 6, down_to)
		main.advance_round(60.0)
		check(is_equal_approx(scenery.land.get_shader_parameter("water_level"), water_view.surface_height()),
			"land does not know the level")
	check(is_equal_approx(scenery.land.get_shader_parameter("old_shore"), water_view.FLOOD_Y), "old shore line")
	# nothing green grows where the pond stood
	for batch: MultiMeshInstance3D in scenery.green:
		for place: Transform3D in batch.get_meta("places"):
			var at := place.origin
			check(at.z < 0.0 or at.y > water_view.FLOOD_Y - 0.1, "green under the old water line: %s" % at)
	check(scenery.green.size() >= 3, "no plants listed")
	main.free()


func test_the_embankment_is_a_bank_not_a_wall() -> void:
	var terrain: GDScript = load("res://game/terrain.gd")
	var fronts := {}
	for x: float in [0.0, 0.5, 2.5, 3.0, 3.5]:
		var z: float = terrain.bank_point(x, 0.8, 1.0).z
		fronts[x] = z
		if x < 0.7:
			check(z < 2.02, "bank covers the pipe at %s: %s" % [x, z])
		else:
			check(z > 2.4, "no slope at %s: %s" % [x, z])
	check(absf(fronts[2.5] - fronts[3.0]) + absf(fronts[3.0] - fronts[3.5]) > 0.05, "dead straight: %s" % fronts)
