extends "res://tests/case.gd"
## The water shows what the numbers say.

const Main := preload("res://game/main.tscn")


func _main() -> Node:
	var main := Main.instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	return main


func _notch(main: Node, columns: Array) -> void:
	var model: RefCounted = main.dam_view.model
	for id: int in model.pieces:
		if model.pieces[id].column in columns and model.pieces[id].layer > 3:
			model._gone[id] = true


func _running(main: Node) -> int:
	return main.effects.bursts.filter(func(b: Node) -> bool: return b.emitting()).size()


func test_a_jet_in_every_open_column_and_nowhere_else() -> void:
	var main := _main()
	check(main.water_view.jets.size() == 6, "jets %d" % main.water_view.jets.size())
	check(main.water_view.jets.all(func(j: Node3D) -> bool: return not j.visible), "jet from a closed dam")
	_notch(main, [1, 4])
	main.advance_round(0.1)
	for column in 6:
		var jet: Node3D = main.water_view.jets[column]
		check(jet.visible == (column in [1, 4]), "column %d" % column)
		if jet.visible:
			check(is_equal_approx(jet.position.x, (column - 2.5) * 0.34), "jet %d at %s" % [column, jet.position])
	check(main.water_view.flow.visible and main.water_view.flow in main.water_view.jets, "no main jet")
	main.free()


func test_work_stirs_up_the_water() -> void:
	var main := _main()
	check(_running(main) == 0, "mud before anyone touched it")
	var view: Node = main.dam_view
	for id: int in view.nodes:
		if view.model.state(id, view.surface) == &"free" and view.grab(id):
			break
	check(_running(main) == 1, "grabbing stirs nothing")
	var at: Vector3 = main.effects.bursts.filter(func(b: Node) -> bool: return b.emitting())[0].position
	check(at.is_equal_approx(view.nodes[view.held].position), "stirred at %s" % at)
	check(main.water_view.ripple_age() < 0.1, "no ripple")
	view.drag(5000)
	check(_running(main) >= 2, "pulling out stirs nothing")
	main.free()


func test_effects_stay_bounded() -> void:
	var main := _main()
	var before: int = main.effects.get_child_count()
	for i in 50:
		main.effects.stir(Vector3(0, 1, 2.5), 1.4, 1.0)
	check(main.effects.get_child_count() == before, "new nodes per pull")
	var total := 0
	for particles: CPUParticles3D in main.effects.find_children("*", "CPUParticles3D", true, false):
		total += particles.amount
	check(total > 0 and total <= 200, "%d particles" % total)
	main.free()


func test_flecks_drift_only_with_a_current_and_restart_clears() -> void:
	var main := _main()
	main.advance_round(0.1)
	check(not main.effects.drifting.emitting, "drifting in still water")
	_notch(main, [2, 3])
	main.advance_round(0.1)
	check(main.effects.drifting.emitting, "nothing drifts")
	check(main.effects.drifting.direction.z < 0.0, "away from the pipe")
	main.effects.stir(Vector3(0, 1, 2.5), 1.4, 1.0)
	main.new_round(6)
	check(_running(main) == 0 and not main.effects.drifting.emitting, "old mud left")
	main.free()


func test_bubbles_stop_at_the_surface() -> void:
	var main := _main()
	main.effects.stir(Vector3(0, 0.3, 2.5), 1.4, 1.0)
	var bubbles: CPUParticles3D = main.effects.bursts.filter(func(b: Node) -> bool: return b.emitting())[0].bubbles
	var rise := bubbles.initial_velocity_max * bubbles.lifetime + 0.5 * bubbles.gravity.y * bubbles.lifetime ** 2
	check(rise <= 1.4 - 0.3 + 0.05 and rise > 0.3, "rises %f" % rise)
	main.free()


func test_bubbles_go_up() -> void:
	var main := _main()
	for burst: Node in main.effects.bursts:
		check(burst.bubbles.direction.is_equal_approx(Vector3.UP), "bubbles go %s" % burst.bubbles.direction)
	main.free()


func test_a_dry_piece_stirs_no_mud_or_bubbles_in_the_air() -> void:
	var main := _main()
	main.effects.stir(Vector3(0, 1.2, 2.5), 0.4, 1.0)
	var burst: Node = main.effects.bursts[0]
	check(not burst.mud.emitting and not burst.bubbles.emitting, "cloud in the air")
	check(burst.bits.emitting, "nothing falls off")
	main.free()


func test_restart_leaves_no_ring() -> void:
	var main := _main()
	main.water_view.ripple(Vector3(0, 1, 2.5))
	main.new_round(6)
	check(main.water_view.ripple_age() > 10.0, "ring from the old round")
	main.free()
