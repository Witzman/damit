extends "res://tests/case.gd"

const Pull := preload("res://logic/pull.gd")


func test_release_keeps_progress() -> void:
	var pull := Pull.new(1.0)
	pull.drag(300)
	check(is_equal_approx(pull.progress(), 0.5), "not half")
	check(is_equal_approx(pull.progress(), 0.5) and not pull.done(), "changed without input")
	pull.drag(-100)
	check(is_equal_approx(pull.progress(), 0.5), "pushing back lowered it")
	pull.drag(300)
	check(pull.done(), "not done")


func test_heavy_pieces_give_way_in_jerks() -> void:
	var pull := Pull.new(2.0)
	pull.drag(500)
	check(pull.shown_progress() == 0.25, "shown %f" % pull.shown_progress())


func test_getting_lighter_keeps_the_progress() -> void:
	var pull := Pull.new(2.0)
	pull.drag(600)
	pull.change_required(1.0)
	check(is_equal_approx(pull.progress(), 0.5), "progress jumped to %f" % pull.progress())
