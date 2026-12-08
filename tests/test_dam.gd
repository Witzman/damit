extends "res://tests/case.gd"

const Generator := preload("res://logic/dam_generator.gd")
const DamModel := preload("res://logic/dam_model.gd")

const FULL := 1.4


func _ids(dam: DamModel, filter: Callable) -> Array:
	return dam.pieces.keys().filter(func(id: int) -> bool: return filter.call(dam.pieces[id]))


func _strip_above(dam: DamModel, layer: int) -> void:
	for id: int in _ids(dam, func(p: Dictionary) -> bool: return p.layer > layer):
		dam._gone[id] = true


func test_generated_dams_are_built_up() -> void:
	for dam_seed in 500:
		var dam := Generator.generate(dam_seed)
		check(dam.pieces.size() == 42, "seed %d: %d pieces" % [dam_seed, dam.pieces.size()])
		for layer in 7:
			check(_ids(dam, func(p: Dictionary) -> bool: return p.layer == layer).size() == 6, "layer %d" % layer)
		var logs := _ids(dam, func(p: Dictionary) -> bool: return p.kind == &"log")
		check(logs.size() >= 2 and logs.size() <= 3, "seed %d: %d logs" % [dam_seed, logs.size()])
		for id: int in dam.pieces:
			var p: Dictionary = dam.pieces[id]
			check(p.kind in [&"branch", &"leaves", &"mud", &"log"], "unknown kind")
			check(p.kind != &"log" or p.layer == 0, "seed %d: log up high" % dam_seed)
			check(p.layer == 6 or not p.above.is_empty(), "seed %d: nothing on piece %d" % [dam_seed, id])
			if p.hooked_by != -1:
				check(dam.pieces[p.hooked_by].layer > p.layer, "seed %d: hook not from above" % dam_seed)


func test_at_full_pond_only_the_top_gives_way() -> void:
	for dam_seed in 500:
		var dam := Generator.generate(dam_seed)
		var top := _ids(dam, func(p: Dictionary) -> bool: return p.layer == 6)
		var loose := top.filter(func(id: int) -> bool: return dam.state(id, FULL) != &"wedged")
		check(loose.size() >= 3, "seed %d: top is stuck (%d)" % [dam_seed, loose.size()])
		for id: int in _ids(dam, func(p: Dictionary) -> bool: return p.layer <= 2):
			check(dam.state(id, FULL) == &"wedged", "seed %d: piece %d comes out from below" % [dam_seed, id])


func test_unloaded_and_washed_pieces_loosen() -> void:
	for dam_seed in 100:
		var dam := Generator.generate(dam_seed)
		_strip_above(dam, 1)
		for id: int in _ids(dam, func(p: Dictionary) -> bool: return p.layer == 1):
			dam.pieces[id].wash = 1.0
			check(dam.state(id, 0.4) in [&"free", &"heavy"], "seed %d: %d stays stuck" % [dam_seed, id])


func test_bottom_logs_never_move_by_hand() -> void:
	var dam := Generator.generate(4)
	_strip_above(dam, 0)
	for id: int in _ids(dam, func(p: Dictionary) -> bool: return p.kind == &"log"):
		dam.pieces[id].wash = 1.0
		check(dam.state(id, 0.15) == &"wedged", "log moves")
		check(dam.reason(id, 0.15) == "Too heavy to move by hand", dam.reason(id, 0.15))
		dam.remove(id, 0.15)
		check(dam.state(id, 0.15) != &"gone", "log was removed")


func test_wedged_piece_cannot_be_removed_and_says_why() -> void:
	var dam := Generator.generate(3)
	var low: int = _ids(dam, func(p: Dictionary) -> bool: return p.layer == 1)[0]
	check(dam.remove(low, FULL).is_empty() and dam.state(low, FULL) == &"wedged", "was removed")
	check(dam.reason(low, FULL) == "Wedged under the pile", dam.reason(low, FULL))
	var top: int = _ids(dam, func(p: Dictionary) -> bool: return p.layer == 6)[0]
	check(dam.reason(-1, FULL) == "" and dam.state(top, FULL) != &"gone", "top missing")


func test_removing_a_piece_reports_what_slides() -> void:
	var dam := Generator.generate(3)
	_strip_above(dam, 2)
	var id: int = _ids(dam, func(p: Dictionary) -> bool: return p.layer == 1 and p.above.size() == 2)[0]
	dam.pieces[id].kind = &"branch"
	dam.pieces[id].hooked_by = -1
	dam.pieces[id].wash = 1.0
	var resting: Array[int] = dam.pieces[id].above.duplicate()
	check(dam.remove(id, 0.15) == resting, "wrong slide list")
	check(dam.state(id, 0.15) == &"gone" and dam.remove(id, 0.15).is_empty(), "still there")


func test_crest_follows_the_highest_piece() -> void:
	var dam := Generator.generate(1)
	for crest: float in dam.crests():
		check(is_equal_approx(crest, FULL), "full dam: %f" % crest)
	_strip_above(dam, 3)
	for crest: float in dam.crests():
		check(is_equal_approx(crest, 0.15 + 3 * 1.25 / 6.0), "3 layers: %f" % crest)
	_strip_above(dam, -1)
	check(dam.crests().size() == 6 and is_equal_approx(dam.crests()[0], 0.15), "empty column")


func test_only_exposed_pieces_wash() -> void:
	var dam := Generator.generate(1)
	var flows := PackedFloat32Array([1, 1, 1, 1, 1, 1])
	dam.wash(flows, 10.0)
	for id: int in dam.pieces:
		var p: Dictionary = dam.pieces[id]
		check((p.wash > 0.0) == (p.layer == 6), "layer %d wash %f" % [p.layer, p.wash])
	dam.wash(flows, 100000.0)
	check(_ids(dam, func(p: Dictionary) -> bool: return p.wash > 1.0).is_empty(), "washed past 1")


func test_loose_leaves_drift_only_in_strong_flow() -> void:
	var dam := Generator.generate(1)
	var top := _ids(dam, func(p: Dictionary) -> bool: return p.layer == 6)
	for id: int in top:
		dam.pieces[id].kind = &"leaves"
	check(dam.drift(PackedFloat32Array([0, 0, 0, 0, 0, 0])).is_empty(), "drifts in still water")
	var gone := dam.drift(PackedFloat32Array([0, 0, 1, 0, 0, 0]))
	check(gone.size() == 1 and dam.pieces[gone[0]].column == 2 and dam.state(gone[0], FULL) == &"gone",
		"drifted %s" % [gone])


func test_same_seed_same_dam() -> void:
	check(Generator.generate(42).pieces == Generator.generate(42).pieces, "differs")


func test_bare_branches_on_top_come_out_lightly() -> void:
	var light := 0
	var heavy := 0
	for dam_seed in 100:
		var dam := Generator.generate(dam_seed)
		for id: int in _ids(dam, func(p: Dictionary) -> bool: return p.layer == 6):
			var piece: Dictionary = dam.pieces[id]
			if piece.kind == &"mud":
				check(dam.state(id, FULL) == &"heavy", "seed %d: mud comes out lightly" % dam_seed)
				heavy += 1
			else:
				check(dam.state(id, FULL) == &"free", "seed %d: %s on top is heavy" % [dam_seed, piece.kind])
				light += 1
	check(light > heavy and heavy > 0, "%d light, %d heavy" % [light, heavy])
