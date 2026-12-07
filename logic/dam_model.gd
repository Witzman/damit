extends RefCounted
## Rules of one dam. No scene access.
## pieces: id -> {kind, layer, column, columns, flow_gain, is_key, jammed_by, above}

var pieces := {}
var _gone := {}


func state(id: int) -> StringName:
	if _gone.has(id):
		return &"gone"
	if blocker(id) != -1:
		return &"jammed"
	for other: int in pieces[id].above:
		if not _gone.has(other):
			return &"loaded"
	return &"free"


func blocker(id: int) -> int:
	var by: int = pieces[id].jammed_by
	return -1 if by == -1 or _gone.has(by) or _gone.has(id) else by


## Removes a piece and returns the ids that were resting on it.
func remove(id: int) -> Array[int]:
	var slid: Array[int] = []
	if state(id) in [&"gone", &"jammed"]:
		return slid
	_gone[id] = true
	for other: int in pieces[id].above:
		if not _gone.has(other):
			slid.append(other)
	return slid


func opening() -> float:
	var sum := 0.0
	for id: int in _gone:
		sum += pieces[id].flow_gain
	return clampf(sum, 0.0, 1.0)


func breakthrough() -> bool:
	for id: int in pieces:
		if pieces[id].is_key and not _gone.has(id):
			return false
	return true
