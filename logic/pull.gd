extends RefCounted
## One piece being dragged towards the player.

static var tuning := preload("res://tuning.tres")

var required: float
var _dragged := 0.0


func _init(required_units: float) -> void:
	required = required_units


func drag(pixels_toward_player: float) -> void:
	_dragged += maxf(pixels_toward_player, 0.0)


## A piece that gets lighter or heavier stays as far out as it is.
func change_required(required_units: float) -> void:
	_dragged = progress() * tuning.pull_distance * required_units
	required = required_units


func progress() -> float:
	return clampf(_dragged / (tuning.pull_distance * required), 0.0, 1.0)


## Heavy pieces move in visible jerks.
func shown_progress() -> float:
	return floorf(progress() / tuning.heavy_jerk) * tuning.heavy_jerk if required > 1.0 else progress()


func done() -> bool:
	return progress() >= 1.0
