extends "res://tests/case.gd"

const Water := preload("res://logic/water_model.gd")


func _settle(water: Water, delta := 0.1) -> void:
	for i in 1000:
		water.advance(delta)


func test_closed_dam_gives_nothing() -> void:
	var water := Water.new()
	water.set_dam(0.0, false)
	_settle(water)
	check(water.points() == 0 and water.level == 1.0 and not water.road_clear(), "moved")


func test_partial_opening_lowers_partially() -> void:
	var water := Water.new()
	water.set_dam(0.5, false)
	_settle(water)
	check(is_equal_approx(water.level, 0.7), "level %f" % water.level)


func test_breakthrough_gives_exactly_1000() -> void:
	var water := Water.new()
	water.set_dam(0.4, true)
	_settle(water)
	check(water.points() == 1000 and water.road_clear(), "points %d" % water.points())


func test_huge_frame_times_never_overshoot() -> void:
	for delta: float in [0.5, 100.0]:
		var water := Water.new()
		water.set_dam(0.5, false)
		for i in 50:
			water.advance(delta)
			check(water.level >= 0.7 - 0.0001 and water.points() >= 0 and water.points() <= 1000, "overshoot")
		water.set_dam(0.5, true)
		water.advance(delta)
		check(water.level >= 0.0 and water.points() <= 1000, "overshoot after break")


func test_the_wider_the_opening_the_faster_it_drains() -> void:
	var drops: Array[float] = []
	for opening: float in [0.05, 0.3, 0.6]:
		var water := Water.new()
		water.set_dam(opening, false)
		water.advance(0.2)
		drops.append(1.0 - water.level)
	check(drops[0] > 0.0 and drops[1] > drops[0] and drops[2] > drops[1], "not accelerating: %s" % [drops])


func test_the_first_piece_is_not_gone_in_a_blink() -> void:
	var water := Water.new()
	water.set_dam(0.02, false)
	water.advance(0.3)
	check(water.level > water.target, "settled at once, nobody sees it sink")
