extends RefCounted
## Water behind the dam. level: 1 = road flooded, 0 = normal.

const TOTAL_POINTS := 1000
const RATE := 0.08
const BREAK_RATE := 0.35

var level := 1.0
var target := 1.0
var _rate := RATE


func set_dam(opening: float, broke: bool) -> void:
	target = 0.0 if broke else 1.0 - 0.6 * clampf(opening, 0.0, 1.0)
	_rate = BREAK_RATE if broke else RATE


func advance(delta: float) -> void:
	level = move_toward(level, target, _rate * delta)


func points() -> int:
	return floori((1.0 - level) * TOTAL_POINTS)


func road_clear() -> bool:
	return level < 0.5
