extends "res://tests/case.gd"

const Main := preload("res://game/main.tscn")


const Generator := preload("res://logic/dam_generator.gd")
const DamModel := preload("res://logic/dam_model.gd")
const WaterModel := preload("res://logic/water_model.gd")


## The highest piece that gives way, or -1.
func _highest(model: DamModel, surface: float) -> int:
	var best := -1
	for id: int in model.pieces:
		if model.state(id, surface) in [&"free", &"heavy"] \
				and (best == -1 or model.pieces[id].layer > model.pieces[best].layer):
			best = id
	return best


## Pulls from the top, waiting when nothing gives way, until the pond is empty
## or the given number of pieces is out.
func _dig(main: Node, pieces := 100) -> void:
	var view: Node = main.dam_view
	var pulled := 0
	for i in 400:
		if main.water.done() or pulled >= pieces:
			return
		var id := _highest(view.model, main.water.surface)
		if id != -1 and view.grab(id):
			view.drag(5000)
			pulled += 1
		main.advance_round(5.0)


func test_digging_down_empties_the_pond() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	check(not main.hud.finished.visible and main.water.points() == 0, "not fresh")
	_dig(main)
	check(main.water.points() == 1000 and main.hud.finished.visible, "points %d" % main.water.points())
	check("1000" in main.hud.points.text, "HUD text %s" % main.hud.points.text)
	check(main.sounds.last == "breakthrough", "silent end: " + main.sounds.last)
	main.free()


func test_water_sinks_while_digging() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	_dig(main, 12)
	check(main.water.points() > 0 and main.water.points() < 1000, "points %d" % main.water.points())
	check(main.water_view.surface_height() < 1.39, "surface did not move")
	main.free()


func test_there_is_always_a_move() -> void:
	for dam_seed in 100:
		for way in 3:
			var dam := Generator.generate(dam_seed)
			var water := WaterModel.new()
			var random := RandomNumberGenerator.new()
			random.seed = dam_seed
			var stuck := 0
			while not water.done() and stuck <= 600:
				var open: Array = dam.pieces.keys().filter(
					func(id: int) -> bool: return dam.state(id, water.surface) in [&"free", &"heavy"])
				var id := -1
				if not open.is_empty():
					if way == 0:
						id = _highest(dam, water.surface)
					elif way == 1:
						open.sort_custom(func(a: int, b: int) -> bool: return dam.pieces[a].column < dam.pieces[b].column)
						id = open[0]
					else:
						id = open[random.randi_range(0, open.size() - 1)]
				if id == -1:
					stuck += 10
				else:
					stuck = 0
					dam.remove(id, water.surface)
				water.advance(10.0, dam.crests())
				dam.wash(water.flows, 10.0)
				dam.drift(water.flows)
				if id == -1 and open.is_empty() and water.done():
					break
			check(water.done(), "seed %d way %d: stuck at %f" % [dam_seed, way, water.surface])


func test_restart_during_animations_is_clean() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	_dig(main, 8)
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
