extends "res://tests/case.gd"

var Tuning: Resource = load("res://tuning.tres")
const Generator := preload("res://logic/dam_generator.gd")
const WaterModel := preload("res://logic/water_model.gd")
const Pull := preload("res://logic/pull.gd")


func test_tuning_values_drive_the_game() -> void:
	var before := [Tuning.drain_speed, Tuning.water_points, Tuning.key_pieces, Tuning.pull_distance]
	Tuning.drain_speed = 0.5
	Tuning.water_points = 40
	Tuning.key_pieces = 1
	Tuning.pull_distance = 100.0

	var water := WaterModel.new()
	water.set_dam(1.0, false)
	water.advance(0.5)
	check(is_equal_approx(water.level, 0.75), "drain speed ignored: %s" % water.level)
	check(water.points() == 10, "water points ignored: %d" % water.points())
	var keys := Generator.generate(1).pieces.values().filter(func(p: Dictionary) -> bool: return p.is_key)
	check(keys.size() == 1, "key pieces ignored: %d" % keys.size())
	var pull := Pull.new(1.0)
	pull.drag(100.0)
	check(pull.done(), "pull distance ignored")

	Tuning.drain_speed = before[0]
	Tuning.water_points = before[1]
	Tuning.key_pieces = before[2]
	Tuning.pull_distance = before[3]
