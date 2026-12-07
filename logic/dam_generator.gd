extends RefCounted
## Builds a dam from a seed. A piece can only be jammed by a piece in a higher
## layer, so the blockers never form a cycle and there is always a move.

const DamModel := preload("res://logic/dam_model.gd")
const LAYERS := 4
static var tuning := preload("res://tuning.tres")
const KINDS: Array[StringName] = [&"branch", &"branch", &"leaves", &"mud"]


static func generate(dam_seed: int) -> DamModel:
	var random := RandomNumberGenerator.new()
	random.seed = dam_seed
	var dam := DamModel.new()
	var layers: Array[Array] = []
	var next_id := 0
	for layer in LAYERS:
		var columns := random.randi_range(5, 7)
		var ids: Array[int] = []
		for column in columns:
			var above: Array[int] = []
			dam.pieces[next_id] = {
				kind = KINDS[random.randi_range(0, KINDS.size() - 1)],
				layer = layer, column = column, columns = columns,
				flow_gain = float(LAYERS - layer), is_key = false,
				jammed_by = -1, above = above,
			}
			ids.append(next_id)
			next_id += 1
		layers.append(ids)

	var total := 0.0
	for piece: Dictionary in dam.pieces.values():
		total += piece.flow_gain
	for piece: Dictionary in dam.pieces.values():
		piece.flow_gain /= total

	for layer in LAYERS - 1:
		for id: int in layers[layer]:
			var piece: Dictionary = dam.pieces[id]
			for other: int in layers[layer + 1]:
				if absf(offset(dam.pieces[other]) - offset(piece)) < 0.75:
					piece.above.append(other)
			if random.randf() < tuning.jam_chance:
				var higher: Array = layers[random.randi_range(layer + 1, LAYERS - 1)]
				piece.jammed_by = higher[random.randi_range(0, higher.size() - 1)]

	var low: Array = layers[0] + layers[1]
	for i in tuning.key_pieces:
		var pick: int = low.pop_at(random.randi_range(0, low.size() - 1))
		dam.pieces[pick].is_key = true
	return dam


## Horizontal position of a piece in column widths from the middle.
static func offset(piece: Dictionary) -> float:
	return piece.column - (piece.columns - 1) / 2.0
