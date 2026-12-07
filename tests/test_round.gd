extends "res://tests/case.gd"

const Main := preload("res://game/main.tscn")


func _clear_keys(main: Node) -> void:
	var view: Node = main.dam_view
	while not view.model.breakthrough():
		for id: int in view.nodes.keys():
			var piece: Dictionary = view.model.pieces[id]
			var wanted: bool = piece.is_key or view.model.pieces.values().any(
				func(p: Dictionary) -> bool: return p.is_key and p.jammed_by == id)
			if wanted and view.grab(id):
				view.drag(5000)
				break
		# a blocker of a blocker
		for id: int in view.nodes.keys():
			if view.model.state(id) == &"free" and view.model.pieces[id].layer > 1 and view.grab(id):
				view.drag(5000)
				break


func test_removing_the_keys_wins_the_round() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	check(not main.hud.finished.visible and main.water.points() == 0, "not fresh")
	_clear_keys(main)
	check(main.dam_view.nodes.is_empty(), "rest of the dam not washed away")
	for i in 100:
		main.advance_round(0.1)
	check(main.water.points() == 1000 and main.hud.finished.visible, "points %d" % main.water.points())
	check("1000" in main.hud.points.text, "HUD text %s" % main.hud.points.text)
	main.free()


func test_restart_during_animations_is_clean() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	_clear_keys(main)
	main.advance_round(1.0)
	await tree.process_frame
	main.new_round(6)
	await tree.process_frame
	await tree.process_frame
	check(main.water.points() == 0 and not main.hud.finished.visible, "old state left")
	check(main.dam_view.get_child_count() == main.dam_view.model.pieces.size(), "old pieces left")
	check(main.find_children("*", "Node3D", true, false).filter(
		func(n: Node) -> bool: return n.get_script() == main.dam_view.get_script()).size() <= 1, "two dams")
	check(not main.player.look_locked, "camera locked")
	main.free()
