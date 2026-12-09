extends "res://tests/case.gd"


func _main() -> Node:
	var main: Node = load("res://game/main.tscn").instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	return main


func test_a_warning_and_a_breakthrough_make_noise() -> void:
	var main := _main()
	main.grid.cracking = 7
	main.advance_round(0.0)
	check(main.sounds.last == "jerk", "silent warning: " + main.sounds.last)
	main.grid.cracking = -1
	main.advance_round(0.0)
	check(main.sounds.last == "breakthrough", "silent breakthrough: " + main.sounds.last)
	main.free()


func test_the_current_gets_louder_and_the_birds_never_stop() -> void:
	var main := _main()
	main.advance_round(0.1)
	check(main.sounds.current.volume_db < -50.0, "noise from a closed dam")
	var levels: Array[float] = []
	for strength: float in [0.2, 0.6, 1.0]:
		main.sounds.set_flow(strength)
		levels.append(main.sounds.current.volume_db)
	check(levels[0] < levels[1] and levels[1] < levels[2], "same loudness: %s" % [levels])
	for player: AudioStreamPlayer in [main.sounds.current, main.sounds.creek, main.sounds.birds]:
		check(player.stream.loop and player.playing, "no loop")
	main.free()


func test_volume_is_applied_and_remembered() -> void:
	var first := _main()
	first.hud.volume.value = 0.0
	check(AudioServer.is_bus_mute(0), "zero is not silent")
	first.hud.volume.value = 0.5
	check(not AudioServer.is_bus_mute(0) and is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.5), "not applied")
	first.free()
	var second := _main()
	check(is_equal_approx(second.hud.volume.value, 0.5), "forgotten")
	second.hud.volume.value = 1.0
	second.free()
