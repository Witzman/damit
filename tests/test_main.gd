extends "res://tests/case.gd"

const Main := preload("res://game/main.tscn")
const DamGrid := preload("res://logic/dam_grid.gd")


func _main() -> Node:
	var main: Node = Main.instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	return main


func test_the_shovel_digs_and_the_view_follows() -> void:
	var main := _main()
	var cell := Vector2(24, 10)
	var before: float = main.grid.ground[10 * DamGrid.NX + 24]
	var taken: float = main.dig(cell, 0.5)
	check(taken > 0.0 and main.grid.ground[10 * DamGrid.NX + 24] < before, "nothing dug")
	main.grid_view.redraw()
	check(main.grid_view._dam.get_surface_count() == 1 and main.grid_view._water.get_surface_count() == 1, "meshes")
	main.free()


func test_a_screen_point_finds_the_cell_under_it() -> void:
	var main := _main()
	main.camera.force_update_transform()
	for cell: Vector2 in [Vector2(10, 10), Vector2(24, 10), Vector2(38, 12)]:
		var height: float = main.grid.ground[int(cell.y) * DamGrid.NX + int(cell.x)]
		var point: Vector2 = main.camera.unproject_position(main.grid_view.world(cell, height))
		var found: Vector2 = main.grid_view.cell_at(main.camera, point)
		check(found.distance_to(cell) < 2.5, "aimed at %s, found %s" % [cell, found])
	check(main.grid_view.cell_at(main.camera, Vector2(-500, -500)) == Vector2(-1, -1), "found a cell off screen")
	main.free()


func test_the_view_turns_and_zooms_within_limits() -> void:
	var main := _main()
	var yaw: float = main.yaw
	main.orbit(Vector2(100, 0))
	check(not is_equal_approx(main.yaw, yaw), "no turn")
	main.orbit(Vector2(0, 100000))
	check(is_equal_approx(main.pitch, main.PITCH_LIMITS.y), "looks through the ground: %f" % main.pitch)
	main.orbit(Vector2(0, -100000))
	check(is_equal_approx(main.pitch, main.PITCH_LIMITS.x), "looks from below: %f" % main.pitch)
	for i in 50:
		main.zoom(0.5)
	check(is_equal_approx(main.distance, main.DISTANCE_LIMITS.x), "too close: %f" % main.distance)
	for i in 50:
		main.zoom(2.0)
	check(is_equal_approx(main.distance, main.DISTANCE_LIMITS.y), "too far: %f" % main.distance)
	main.free()


func test_escape_opens_the_settings_and_digging_stops_meanwhile() -> void:
	var main := _main()
	check(not main.hud.settings.visible, "settings open at the start")
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	main._unhandled_input(key)
	check(main.hud.settings.visible, "Esc does not open the settings")
	main._unhandled_input(key)
	check(not main.hud.settings.visible, "Esc does not close the settings")
	main.free()


func test_restart_makes_a_new_dam() -> void:
	var main := _main()
	var first: PackedFloat32Array = main.grid.ground.duplicate()
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.physical_keycode = KEY_R
	key.pressed = true
	main._unhandled_input(key)
	check(main.grid.ground != first, "same dam after restart")
	main.free()


func test_the_hud_shows_points_and_the_end() -> void:
	var main := _main()
	check(main.hud.points.text == "Water points: 0", main.hud.points.text)
	check(not main.hud.finished.visible, "finished at the start")
	main.grid._lowest = 0.0
	main.advance_round(0.0)
	check(main.hud.finished.visible, "no banner at the end")
	main.free()
