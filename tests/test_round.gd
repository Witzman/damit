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


func test_road_stays_flooded_until_the_breakthrough() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	var road: float = preload("res://game/scenery.gd").ROAD_TOP
	main.water.set_dam(1.0, false)
	for i in 200:
		main.advance_round(0.1)
	var surface: float = main.water_view.surface_height()
	check(surface > road + 0.03, "road dry before the breakthrough: %f" % surface)
	check(surface < main.water_view.FLOOD_Y - 0.15, "level barely drops: %f" % surface)
	main.water.set_dam(1.0, true)
	for i in 200:
		main.advance_round(0.1)
	check(main.water_view.surface_height() < road, "road still flooded")
	main.free()


func test_menu_checkbox_inverts_the_mouse_and_survives_restart() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	check(main.hud.settings.visible and not main.player.invert_y, "menu missing while the mouse is free")
	main.hud.invert.button_pressed = true
	check(main.player.invert_y, "checkbox has no effect")
	main.new_round(9)
	check(main.player.invert_y and main.hud.invert.button_pressed, "lost on restart")
	main.free()


func test_invert_setting_is_still_there_after_a_new_start() -> void:
	var first := Main.instantiate()
	tree.root.add_child(first)
	first.hud.invert.button_pressed = true
	first.free()
	var second := Main.instantiate()
	tree.root.add_child(second)
	check(second.player.invert_y and second.hud.invert.button_pressed, "not loaded")
	await tree.process_frame
	check(second.hud.settings.visible, "settings menu hidden while the mouse is free")
	second.free()


func test_settings_apply_persist_and_survive_restart() -> void:
	var first := Main.instantiate()
	tree.root.add_child(first)
	first.hud.sensitivity.value = 2.0
	first.hud.pull_strength.value = 1.5
	first.hud.fullscreen.button_pressed = true
	first.hud.show_fps.button_pressed = false
	first.new_round(2)
	check(first.player.sensitivity == 2.0 and first.dam_view.pull_scale == 1.5, "not applied")
	first.free()
	var second := Main.instantiate()
	tree.root.add_child(second)
	check(second.player.sensitivity == 2.0 and second.dam_view.pull_scale == 1.5, "not loaded")
	check(second.hud.fullscreen.button_pressed and not second.hud.fps.visible, "switches not loaded")
	second.free()


func test_hand_edited_values_are_kept_in_range() -> void:
	var profile := preload("res://logic/profile.gd").new()
	profile.set_setting("mouse_sensitivity", 0.0)
	profile.set_setting("pull_strength", 99.0)
	var main := Main.instantiate()
	tree.root.add_child(main)
	check(main.player.sensitivity == 0.25 and main.dam_view.pull_scale == 2.0,
		"%f %f" % [main.player.sensitivity, main.dam_view.pull_scale])
	main.free()


func test_fps_is_shown_by_default() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	check(main.hud.fps.visible and main.hud.fps.text.begins_with("FPS: "), "no FPS")
	main.free()


func test_the_whole_ui_wears_the_one_theme() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	var theme: Theme = load("res://game/ui_theme.gd").theme()
	for layer: Node in [main.hud, main.notes]:
		for control: Control in layer.get_children():
			check(control.theme == theme, "%s has its own look" % control.get_class())
	for control: Control in main.hud.find_children("*", "Control", true, false):
		check(not control.has_theme_font_size_override("font_size")
			and not control.has_theme_color_override("font_color"), "local style on " + control.get_class())
	check(main.hud.hint.visible == (main.hud.hint.text != ""), "empty hint box shown")
	main.free()
