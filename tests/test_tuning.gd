extends "res://tests/case.gd"

var Tuning: Resource = load("res://tuning.tres")
const DamGrid := preload("res://logic/dam_grid.gd")


func _dug(seed: int) -> DamGrid:
	var grid := DamGrid.new(seed)
	for z in DamGrid.NZ:
		grid.dig(Vector2(24, z), 3.0, 5.0)
	return grid


func test_tuning_values_drive_the_game() -> void:
	var before := [Tuning.time_scale, Tuning.pond_speed, Tuning.water_points, Tuning.erosion]
	Tuning.pond_speed = 1.0
	var slow := _dug(5)
	for step in 200:
		slow.advance(DamGrid.STEP)

	Tuning.pond_speed = 20.0
	var fast := _dug(5)
	for step in 200:
		fast.advance(DamGrid.STEP)
	check(fast.surface < slow.surface, "pond speed ignored: %f %f" % [fast.surface, slow.surface])

	Tuning.pond_speed = 1.0
	Tuning.time_scale = 2.0
	var quick := _dug(5)
	quick.advance(200 * DamGrid.STEP / 2.0)
	check(absf(quick.surface - slow.surface) < 0.01, "time scale ignored: %f %f" % [quick.surface, slow.surface])

	Tuning.time_scale = 1.0
	Tuning.water_points = 40
	Tuning.pond_speed = 60.0
	var drained := _dug(5)
	for x in range(18, 31, 3):
		for z in DamGrid.NZ:
			drained.dig(Vector2(x, z), 3.0, 5.0)
	for step in 2000:
		drained.advance(DamGrid.STEP)
		if drained.done():
			break
	check(drained.points() == 40, "water points ignored: %d" % drained.points())

	Tuning.time_scale = before[0]
	Tuning.pond_speed = before[1]
	Tuning.water_points = before[2]
	Tuning.erosion = before[3]
