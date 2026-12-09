extends "res://tests/case.gd"

const DamGrid := preload("res://logic/dam_grid.gd")
var Tuning: Resource = load("res://tuning.tres")


func _sum(values: PackedFloat32Array) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total


## A channel through the whole dam at column x.
func _channel(grid: DamGrid, x: int) -> void:
	for z in DamGrid.NZ:
		grid.dig(Vector2(x, z), 3.0, 5.0)


func test_same_seed_same_dam_other_seed_other_dam() -> void:
	var a := DamGrid.new(5)
	var b := DamGrid.new(5)
	var c := DamGrid.new(6)
	check(a.ground == b.ground and a.soft == b.soft, "same seed differs")
	check(a.ground != c.ground, "other seed is the same dam")
	check(a.ground.size() == DamGrid.NX * DamGrid.NZ, "grid size")


func test_the_dam_stands_over_the_creek_bed_and_holds_a_full_pond() -> void:
	var grid := DamGrid.new(5)
	var low := 99.0
	for height in grid.ground:
		low = minf(low, height)
	check(low >= DamGrid.FLOOR, "ground below the creek bed: %f" % low)
	grid.advance(10.0)
	check(grid.surface > DamGrid.FULL - 0.1, "closed dam leaks: %f" % grid.surface)
	check(grid.outflow < 0.05, "water through a closed dam: %f" % grid.outflow)
	check(grid.points() < 50 and not grid.done(), "points for a closed dam: %d" % grid.points())


func test_the_shovel_takes_mud_but_never_digs_below_the_creek_bed() -> void:
	var grid := DamGrid.new(5)
	var at := Vector2(24, 10)
	var before := grid.ground[10 * DamGrid.NX + 24]
	var taken := grid.dig(at, 2.4, 0.2)
	check(taken > 0.0, "nothing taken")
	check(grid.ground[10 * DamGrid.NX + 24] < before, "ground did not sink")
	for i in 40:
		grid.dig(at, 2.4, 1.0)
	var low := 99.0
	for height in grid.ground:
		low = minf(low, height)
	check(is_equal_approx(low, DamGrid.FLOOR) or low > DamGrid.FLOOR, "dug below the bed: %f" % low)
	check(grid.dig(Vector2(-50, -50), 2.4, 1.0) == 0.0, "dug outside the dam")


func test_loose_mud_gives_more_than_packed_mud() -> void:
	var grid := DamGrid.new(5)
	grid.soft.fill(0.4)
	var packed := grid.dig(Vector2(24, 10), 2.4, 0.1)
	grid.soft.fill(1.8)
	var loose := grid.dig(Vector2(10, 10), 2.4, 0.1)
	check(loose > packed, "loose %f packed %f" % [loose, packed])


func test_water_runs_through_a_channel_and_the_pond_sinks() -> void:
	var before: float = Tuning.pond_speed
	Tuning.pond_speed = 30.0
	var grid := DamGrid.new(5)
	_channel(grid, 24)
	var most := 0.0
	for step in 900:
		grid.advance(DamGrid.STEP)
		most = maxf(most, grid.outflow)
	check(most > 0.05, "no outflow: %f" % most)
	check(grid.surface < DamGrid.FULL - 0.2, "pond did not sink: %f" % grid.surface)
	check(grid.level < 1.0 and grid.points() > 0, "no points for drained water")
	var wet := 0
	for z in DamGrid.NZ:
		if grid.depth[z * DamGrid.NX + 24] > 0.0:
			wet += 1
	check(wet > DamGrid.NZ / 2, "the channel is dry: %d wet cells" % wet)
	Tuning.pond_speed = before


func test_a_cleared_dam_ends_the_round() -> void:
	var before: float = Tuning.pond_speed
	Tuning.pond_speed = 60.0
	var grid := DamGrid.new(5)
	for x in range(18, 31, 3):
		_channel(grid, x)
	for step in 2000:
		grid.advance(DamGrid.STEP)
		if grid.done():
			break
	check(grid.done(), "never done, surface %f" % grid.surface)
	check(grid.points() == Tuning.water_points, "points %d" % grid.points())
	Tuning.pond_speed = before


func test_no_water_appears_from_nowhere() -> void:
	var before: float = Tuning.pond_speed
	Tuning.pond_speed = 1.0
	var grid := DamGrid.new(5)
	_channel(grid, 24)
	for step in 400:
		grid.advance(DamGrid.STEP)
		for i in grid.depth.size():
			if grid.depth[i] < 0.0 or is_nan(grid.depth[i]) or is_nan(grid.ground[i]):
				check(false, "bad cell %d" % i)
				return
	check(_sum(grid.depth) > 0.0, "no water at all")
	check(grid.surface <= DamGrid.FULL and grid.surface >= DamGrid.FLOOR, "surface %f" % grid.surface)
	Tuning.pond_speed = before


func test_a_stretch_that_gets_thin_gives_way_after_a_warning() -> void:
	var grid := DamGrid.new(5)
	# dig the dam away on both sides of column 24 except for a sliver two cells thick
	for x in range(22, 27):
		for z in DamGrid.NZ:
			var keep := (x == 24 and z in [9, 10]) or (x != 24 and z in [9, 10, 11])
			if not keep:
				grid.ground[z * DamGrid.NX + x] = DamGrid.FLOOR + 0.3
			elif x == 24:
				grid.ground[z * DamGrid.NX + x] = DamGrid.FULL + 0.05
	check(grid.wall(24) == 2, "setup: wall(24) = %d" % grid.wall(24))
	var warned := false
	for step in 45 * 14:
		grid.advance(DamGrid.STEP)
		warned = warned or grid.cracking >= 0
		if grid.breaches > 0:
			break
	var state := "surface %f, cracking %d, wall(24) %d" % [grid.surface, grid.cracking, grid.wall(24)]
	check(warned, "no warning before the breach: " + state)
	check(grid.breaches == 1, "breaches: %d, %s" % [grid.breaches, state])
	check(grid.ground[9 * DamGrid.NX + 24] < DamGrid.FULL, "the sliver is still standing")
