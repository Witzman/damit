extends RefCounted
## Builds a dam from a seed, layer by layer, each one shifted half a piece.

const DamModel := preload("res://logic/dam_model.gd")
const LAYERS := 7
const COLUMNS := DamModel.COLUMNS
static var tuning := preload("res://tuning.tres")
const KINDS: Array[StringName] = [&"branch", &"branch", &"leaves", &"mud"]


static func generate(dam_seed: int) -> DamModel:
	var random := RandomNumberGenerator.new()
	random.seed = dam_seed
	var dam := DamModel.new()
	for layer in LAYERS:
		for column in COLUMNS:
			var above: Array[int] = []
			dam.pieces[layer * COLUMNS + column] = {
				kind = KINDS[random.randi_range(0, KINDS.size() - 1)],
				layer = layer, column = column, columns = COLUMNS,
				above = above, hooked_by = -1, wash = 0.0,
			}

	var bottom: Array = range(COLUMNS)
	for i in random.randi_range(2, 3):
		dam.pieces[bottom.pop_at(random.randi_range(0, bottom.size() - 1))].kind = &"log"

	for id: int in (LAYERS - 1) * COLUMNS:
		var piece: Dictionary = dam.pieces[id]
		for column in COLUMNS:
			var other: int = (piece.layer + 1) * COLUMNS + column
			if absf(offset(dam.pieces[other]) - offset(piece)) < 0.75:
				piece.above.append(other)
		if random.randf() < tuning.hook_chance:
			var higher: int = random.randi_range(piece.layer + 1, LAYERS - 1)
			piece.hooked_by = higher * COLUMNS + random.randi_range(0, COLUMNS - 1)
	return dam


## Horizontal position of a piece in column widths from the middle.
static func offset(piece: Dictionary) -> float:
	return piece.column - (piece.columns - 1) / 2.0 + (0.25 if piece.layer % 2 else -0.25)
