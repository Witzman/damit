extends RefCounted
## The pond behind the dam as a volume. It runs over the crest of every column
## like over a weir, and no faster than the pipe takes it. No scene access.

const NORMAL_Y := 0.15
const FLOOD_Y := 1.4
## Below this the creek is back in its bed.
const DONE_Y := 0.22
const COLUMN_WIDTH := 0.34
## What the creek brings, in m3/s.
const INFLOW := 0.005
const STEP := 0.1
static var tuning := preload("res://tuning.tres")

var surface := FLOOD_Y
## 1 = pond full, 0 = drained.
var level: float:
	get:
		return clampf((surface - DONE_Y) / (FLOOD_Y - DONE_Y), 0.0, 1.0)
## m3/s over each column.
var flows := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _lowest := 1.0


func flow() -> float:
	var sum := 0.0
	for column in flows:
		sum += column
	return sum


## Most the pipe can take at this height.
static func capacity(height: float) -> float:
	return 0.6 * 1.1 * sqrt(19.6 * maxf(0.0, height - NORMAL_Y))


func advance(delta: float, crests: PackedFloat32Array) -> void:
	var left: float = delta * tuning.time_scale
	_measure(crests)
	while left > 0.0:
		var step := minf(left, STEP)
		left -= step
		_measure(crests)
		var area: float = tuning.pond_area_low \
				+ tuning.pond_area_rise * (surface - NORMAL_Y) / (FLOOD_Y - NORMAL_Y)
		surface = clampf(surface + (INFLOW - flow()) * step / area, NORMAL_Y, FLOOD_Y)
		_lowest = minf(_lowest, level)


func points() -> int:
	return floori((1.0 - _lowest) * tuning.water_points)


func done() -> bool:
	return _lowest <= 0.0


func _measure(crests: PackedFloat32Array) -> void:
	var sum := 0.0
	for column in crests.size():
		# a millimetre is nothing: the crests arrive as 32-bit floats
		var over := maxf(0.0, surface - crests[column] - 0.001)
		flows[column] = 1.7 * COLUMN_WIDTH * pow(over, 1.5) + tuning.seep * over
		sum += flows[column]
	var most := capacity(surface)
	if sum > most:
		for column in flows.size():
			flows[column] *= most / sum
