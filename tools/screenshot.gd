extends SceneTree
## Renders a few game states to build/shots/ (needs a display, e.g. xvfb-run).

const OUT := "res://build/shots"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.new_round(5)
	await _shot("1-start")

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_aim(main, &"free")
	await _shot("2-aim-free")
	_aim(main, &"wedged")
	await _shot("3-aim-wedged")

	_dig(main, 3)
	main.advance_round(60.0)
	main.player.rotation = Vector3.ZERO
	main.player.camera.rotation.x = deg_to_rad(-32)
	await _shot("4-half-open")

	# right after a pull: mud, bubbles, ripples
	_aim(main, &"free")
	var view: Node = main.dam_view
	for i in 3:
		await process_frame
	view.grab(view.aimed)
	view.drag(5000)
	for i in 4:
		await _shot("4-stirred-%d" % i)
	main.player.rotation = Vector3.ZERO
	main.player.camera.rotation.x = deg_to_rad(-32)

	_dig(main, 0)
	main.advance_round(30.0)
	await _shot("5-draining")
	main.advance_round(1200.0)
	await create_timer(1.5).timeout
	await _shot("6-cleared")

	load("res://game/notes.gd").dir = OUT + "/notes"
	main.notes.open()
	main.notes.text.text = "Screenshot run"
	await _shot("7-note")
	main.notes.save()
	quit()


## Takes off everything above a layer.
func _dig(main: Node, layer: int) -> void:
	var view: Node = main.dam_view
	var gone: Array[int] = []
	for id: int in view.nodes:
		if view.model.pieces[id].layer > layer:
			view.model._gone[id] = true
			gone.append(id)
	view.drift_away(gone)


func _aim(main: Node, state: StringName) -> void:
	var view: Node = main.dam_view
	for id: int in view.nodes:
		if view.model.state(id, main.water.surface) == state:
			main.player.rotation = Vector3.ZERO
			main.player.camera.look_at(view.nodes[id].global_position)
			return


func _shot(name: String) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])
	print("shot ", name)
