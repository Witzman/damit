extends "res://tests/case.gd"

const Generator := preload("res://logic/dam_generator.gd")


func test_generated_dams_follow_the_rules() -> void:
	for dam_seed in 500:
		var dam := Generator.generate(dam_seed)
		var count: int = dam.pieces.size()
		check(count >= 20 and count <= 30, "seed %d: %d pieces" % [dam_seed, count])
		var keys := 0
		var gain := 0.0
		for id: int in dam.pieces:
			var p: Dictionary = dam.pieces[id]
			gain += p.flow_gain
			check(p.kind in [&"branch", &"leaves", &"mud"], "unknown kind")
			if p.is_key:
				keys += 1
				check(p.layer <= 1, "seed %d: key too high" % dam_seed)
			if p.jammed_by != -1:
				check(dam.pieces[p.jammed_by].layer > p.layer, "seed %d: blocker not higher" % dam_seed)
		check(keys == 3, "seed %d: %d keys" % [dam_seed, keys])
		check(is_equal_approx(gain, 1.0), "seed %d: gain %f" % [dam_seed, gain])


func test_lower_pieces_gain_more() -> void:
	var dam := Generator.generate(1)
	for a: Dictionary in dam.pieces.values():
		for b: Dictionary in dam.pieces.values():
			if a.layer < b.layer:
				check(a.flow_gain > b.flow_gain, "lower layer must give more")


func test_there_are_never_dead_ends() -> void:
	for dam_seed in 500:
		var dam := Generator.generate(dam_seed)
		for step in dam.pieces.size():
			var pullable: Array = dam.pieces.keys().filter(
				func(id: int) -> bool: return dam.state(id) in [&"free", &"loaded"])
			check(not pullable.is_empty(), "seed %d: dead end" % dam_seed)
			if pullable.is_empty():
				return
			dam.remove(pullable[(dam_seed + step) % pullable.size()])
		check(dam.pieces.keys().all(func(id: int) -> bool: return dam.state(id) == &"gone"), "pieces left")
		check(dam.breakthrough() and is_equal_approx(dam.opening(), 1.0), "not open at the end")


func test_jammed_piece_cannot_be_removed() -> void:
	var dam := Generator.generate(3)
	var jammed: Array = dam.pieces.keys().filter(func(id: int) -> bool: return dam.state(id) == &"jammed")
	check(not jammed.is_empty(), "seed 3 has no jammed piece")
	var id: int = jammed[0]
	check(dam.remove(id).is_empty() and dam.state(id) == &"jammed" and dam.opening() == 0.0, "was removed")
	check(dam.blocker(id) == dam.pieces[id].jammed_by, "wrong blocker")
	dam.remove(dam.blocker(id))
	check(dam.state(id) in [&"free", &"loaded"] and dam.blocker(id) == -1, "still jammed")


func test_same_seed_same_dam() -> void:
	check(Generator.generate(42).pieces == Generator.generate(42).pieces, "differs")
