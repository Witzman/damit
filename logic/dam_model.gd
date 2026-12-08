extends RefCounted
## Rules of one dam: a pile, held together by weight, tangles, water and mud.
## No scene access. A hold of 1.0 is all a person can pull.
## pieces: id -> {kind, layer, column, columns, above, hooked_by, wash}

const NORMAL_Y := 0.15
const LAYER_HEIGHT := 1.25 / 6.0
const COLUMNS := 6
const WEIGHT := {&"branch": 0.2, &"leaves": 0.05, &"mud": 0.25, &"log": 1.3}
static var tuning := preload("res://tuning.tres")

var pieces := {}
var _gone := {}


## Height of the middle of a layer.
static func height(layer: int) -> float:
	return NORMAL_Y + layer * LAYER_HEIGHT - 0.1


func hold(id: int, surface: float) -> float:
	var sum: float = WEIGHT[pieces[id].kind]
	for part: float in _parts(id, surface).values():
		sum += part
	return sum


func state(id: int, surface: float) -> StringName:
	if _gone.has(id):
		return &"gone"
	var force := hold(id, surface)
	if force <= 0.5:
		return &"free"
	return &"heavy" if force <= 1.0 else &"wedged"


## What holds a piece the most.
func reason(id: int, surface: float) -> String:
	if not pieces.has(id) or _gone.has(id):
		return ""
	if pieces[id].kind == &"log":
		return "Too heavy to move by hand"
	var parts := _parts(id, surface)
	var worst := ""
	for name: String in parts:
		if worst == "" or parts[name] > parts[worst]:
			worst = name
	return worst


## Pulls a piece out and returns the ids that were resting on it.
func remove(id: int, surface: float) -> Array[int]:
	if not state(id, surface) in [&"free", &"heavy"]:
		return [] as Array[int]
	var slid := _present(pieces[id].above)
	_gone[id] = true
	return slid


## Top of the dam in every column: where the water can run over.
func crests() -> PackedFloat32Array:
	var tops := PackedFloat32Array()
	tops.resize(COLUMNS)
	tops.fill(NORMAL_Y)
	for id: int in pieces:
		if not _gone.has(id):
			var piece: Dictionary = pieces[id]
			tops[piece.column] = maxf(tops[piece.column], NORMAL_Y + piece.layer * LAYER_HEIGHT)
	return tops


## Running water carries the mud out of whatever lies bare.
func wash(flows: PackedFloat32Array, delta: float) -> void:
	for id: int in pieces:
		var piece: Dictionary = pieces[id]
		if not _gone.has(id) and _present(piece.above).is_empty():
			piece.wash = minf(piece.wash + tuning.wash_rate * flows[piece.column] * delta, 1.0)


## A strong current takes loose leaves off the crest. Returns what it took.
func drift(flows: PackedFloat32Array) -> Array[int]:
	var top := {}
	for id: int in pieces:
		var column: int = pieces[id].column
		if not _gone.has(id) and (not top.has(column) or pieces[id].layer > pieces[top[column]].layer):
			top[column] = id
	var taken: Array[int] = []
	for column: int in top:
		var piece: Dictionary = pieces[top[column]]
		if flows[column] > tuning.drift_flow and piece.kind == &"leaves" and _present(piece.above).is_empty():
			taken.append(top[column])
	for id in taken:
		_gone[id] = true
	return taken


func _present(ids: Array) -> Array[int]:
	var left: Array[int] = []
	for id: int in ids:
		if not _gone.has(id):
			left.append(id)
	return left


func _parts(id: int, surface: float) -> Dictionary:
	var piece: Dictionary = pieces[id]
	var direct := _present(piece.above)
	var seen := {}
	var queue := direct.duplicate()
	while not queue.is_empty():
		for other in _present(pieces[queue.pop_back()].above):
			if not seen.has(other) and not other in direct:
				seen[other] = true
				queue.append(other)
	var hooked: bool = piece.hooked_by != -1 and not _gone.has(piece.hooked_by)
	return {
		"Wedged under the pile": 0.35 * direct.size() + 0.1 * seen.size(),
		"Tangled with another branch": 0.25 if hooked else 0.0,
		"Pressed in by the water": 0.3 * maxf(0.0, surface - height(piece.layer)),
		"Stuck in the mud": 0.25 * (1.0 - piece.wash),
	}
