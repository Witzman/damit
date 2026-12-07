extends RefCounted
## One piece being dragged towards the player.

const PIXELS_PER_UNIT := 600.0
const JERK := 0.25

var required: float
var _dragged := 0.0


func _init(required_units: float) -> void:
	required = required_units


func drag(pixels_toward_player: float) -> void:
	_dragged += maxf(pixels_toward_player, 0.0)


## A piece that gets lighter or heavier stays as far out as it is.
func change_required(required_units: float) -> void:
	_dragged = progress() * PIXELS_PER_UNIT * required_units
	required = required_units


func progress() -> float:
	return clampf(_dragged / (PIXELS_PER_UNIT * required), 0.0, 1.0)


## Heavy pieces move in visible jerks.
func shown_progress() -> float:
	return floorf(progress() / JERK) * JERK if required > 1.0 else progress()


func done() -> bool:
	return progress() >= 1.0
