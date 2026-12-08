extends "res://tests/case.gd"

var Tuning: Resource = load("res://tuning.tres")
const Generator := preload("res://logic/dam_generator.gd")
const WaterModel := preload("res://logic/water_model.gd")
const Pull := preload("res://logic/pull.gd")


func test_tuning_values_drive_the_game() -> void:
	var before := [Tuning.time_scale, Tuning.water_points, Tuning.hook_chance, Tuning.pull_distance]
	Tuning.time_scale = 1.0
	var slow := WaterModel.new()
	slow.advance(5.0, PackedFloat32Array([0.15, 0.15, 0.15, 0.15, 0.15, 0.15]))
	Tuning.time_scale = 10.0
	Tuning.water_points = 40
	Tuning.hook_chance = 0.0
	Tuning.pull_distance = 100.0

	var water := WaterModel.new()
	water.advance(5.0, PackedFloat32Array([0.15, 0.15, 0.15, 0.15, 0.15, 0.15]))
	check(water.surface < slow.surface, "time scale ignored")
	water.advance(1000.0, PackedFloat32Array([0.15, 0.15, 0.15, 0.15, 0.15, 0.15]))
	check(water.points() == 40, "water points ignored: %d" % water.points())
	var hooked := Generator.generate(1).pieces.values().filter(func(p: Dictionary) -> bool: return p.hooked_by != -1)
	check(hooked.is_empty(), "hook chance ignored: %d" % hooked.size())
	var pull := Pull.new(1.0)
	pull.drag(100.0)
	check(pull.done(), "pull distance ignored")

	Tuning.time_scale = before[0]
	Tuning.water_points = before[1]
	Tuning.hook_chance = before[2]
	Tuning.pull_distance = before[3]
