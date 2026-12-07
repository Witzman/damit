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


func test_outflow_is_visible_while_water_drains() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	main.water.set_dam(1.0, true)
	for step in 4:
		main.advance_round(0.7)
		var flow: Node3D = main.water_view.flow
		check(flow.visible, "no flow shown")
		for eye in _eyes():
			check(_visible(eye, flow.position), "flow at %s hidden from %s" % [flow.position, eye])
	main.free()


func test_the_current_grows_with_the_opening() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	tree.root.add_child(main)
	var widths: Array[float] = []
	var model: RefCounted = main.dam_view.model
	for share: float in [0.05, 0.3, 0.6]:
		for id: int in model.pieces:
			if model.opening() >= share:
				break
			model.remove(id)
		main.water.set_dam(model.opening(), false)
		main.advance_round(0.05)
		check(main.water_view.flow.visible, "no current at %s" % share)
		widths.append(main.water_view.flow.scale.x)
	check(widths[1] > widths[0] and widths[2] > widths[1], "same current: %s" % [widths])
	main.free()
