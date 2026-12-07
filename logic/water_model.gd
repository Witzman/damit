extends RefCounted
## Water behind the dam. level: 1 = road flooded, 0 = normal.

static var tuning := preload("res://tuning.tres")

var level := 1.0
var target := 1.0
var _rate: float = tuning.drain_speed


func set_dam(opening: float, broke: bool) -> void:
	target = 0.0 if broke else 1.0 - 0.6 * clampf(opening, 0.0, 1.0)
	_rate = tuning.breakthrough_speed if broke else tuning.drain_speed


func advance(delta: float) -> void:
	level = move_toward(level, target, _rate * delta)


func points() -> int:
	return floori((1.0 - level) * tuning.water_points)


func road_clear() -> bool:
	return level < 0.5
