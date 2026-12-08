extends "res://tests/case.gd"

const Water := preload("res://logic/water_model.gd")


func _crests(value: float, columns := 6) -> PackedFloat32Array:
	var tops := PackedFloat32Array()
	for column in 6:
		tops.append(value if column < columns else 1.4)
	return tops


func _run(water: Water, tops: PackedFloat32Array, seconds: int) -> void:
	for i in seconds:
		water.advance(1.0, tops)


func test_closed_dam_holds_the_pond() -> void:
	var water := Water.new()
	_run(water, _crests(1.4), 600)
	check(is_equal_approx(water.surface, 1.4) and water.flow() == 0.0 and water.points() == 0 and not water.done(),
		"moved: %f %f %d" % [water.surface, water.flow(), water.points()])


func test_a_notch_drains_down_to_its_crest() -> void:
	var water := Water.new()
	_run(water, _crests(0.98, 1), 20000)  # the last centimetres are slow
	check(water.surface >= 0.98 and water.surface <= 1.04, "surface %f" % water.surface)
	check(water.points() > 0 and water.points() < 1000, "points %d" % water.points())


func test_flow_grows_with_width_and_depth() -> void:
	var flows: Array[float] = []
	for tops: PackedFloat32Array in [_crests(1.19, 1), _crests(1.19, 3), _crests(0.77, 3)]:
		var water := Water.new()
		water.advance(0.1, tops)
		flows.append(water.flow())
	check(flows[0] > 0.0 and flows[1] > flows[0] * 2.0 and flows[2] > flows[1] * 2.0, "%s" % [flows])
	var water := Water.new()
	water.advance(0.1, _crests(0.98, 2))
	check(water.flows[0] > 0.0 and water.flows[5] == 0.0, "wrong columns: %s" % water.flows)


func test_flow_weakens_as_the_pond_empties() -> void:
	var water := Water.new()
	var last := INF
	for i in 5:
		_run(water, _crests(0.15), 30)
		check(water.flow() < last, "not weaker: %f then %f" % [last, water.flow()])
		last = water.flow()


func test_a_cleared_dam_takes_minutes() -> void:
	var water := Water.new()
	var seconds := 0
	while not water.done() and seconds < 3600:
		water.advance(1.0, _crests(0.15))
		seconds += 1
	check(seconds >= 240 and seconds <= 480, "took %d s" % seconds)
	check(water.points() == 1000 and water.level == 0.0, "points %d" % water.points())


func test_one_open_column_still_finishes() -> void:
	var water := Water.new()
	_run(water, _crests(0.15, 1), 3600)
	check(water.done() and water.points() == 1000, "stuck at %f" % water.surface)


func test_points_are_not_taken_back() -> void:
	var water := Water.new()
	_run(water, _crests(0.98), 60)
	var before := water.points()
	_run(water, _crests(1.4), 3000)
	check(before > 0 and water.points() == before, "%d then %d" % [before, water.points()])


func test_huge_frame_times_never_overshoot() -> void:
	for delta: float in [0.0, 0.5, 100.0]:
		var water := Water.new()
		for i in 50:
			water.advance(delta, _crests(0.15))
			check(water.surface >= 0.15 and water.surface <= 1.4 and water.flow() >= 0.0
				and water.points() >= 0 and water.points() <= 1000, "overshoot at %f" % delta)
