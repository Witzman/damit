extends "res://tests/case.gd"

const Models := preload("res://game/models.gd")
const Main := preload("res://game/main.tscn")


func test_fitted_mesh_is_centred_and_sized() -> void:
	var want := Vector3(0.62, 0.17, 0.17)
	var box := Models.fitted("log", want, PI / 2).get_aabb()
	check(box.get_center().is_zero_approx(), "centre %s" % box.get_center())
	check(box.size.is_equal_approx(want), "size %s" % box.size)


func test_dam_pieces_use_models_and_stay_small_enough_to_tell_apart() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	main.new_round(5)
	for id: int in main.dam_view.nodes:
		var node: MeshInstance3D = main.dam_view.nodes[id]
		var box := node.mesh.get_aabb()
		check(node.mesh is ArrayMesh, "still a primitive")
		check(box.size.x <= 0.65 and box.size.y <= 0.36 and box.get_center().length() < 0.01, "bad box %s" % box)
		if main.dam_view.model.pieces[id].is_key:
			check(node.material_override.albedo_color == main.dam_view.KEY_COLOR, "key not marked")
	main.free()


func test_trees_are_batched() -> void:
	var main := Main.instantiate()
	tree.root.add_child(main)
	var batches := main.find_children("*", "MultiMeshInstance3D", true, false)
	var count := 0
	for batch: MultiMeshInstance3D in batches:
		count += batch.multimesh.instance_count
	check(batches.size() >= 5 and batches.size() <= 20 and count > 150, "%d batches, %d" % [batches.size(), count])
	main.free()


func test_asset_license_is_in_the_repository() -> void:
	check(FileAccess.get_file_as_string("res://assets/kenney_nature/License.txt").contains("CC0"), "missing")
