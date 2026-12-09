extends SceneTree
## Renders a few game states to build/shots/ (needs a display, e.g. xvfb-run).

const OUT := "res://build/shots"
const DamGrid := preload("res://logic/dam_grid.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	main.new_round(5)
	await _shot("1-start")

	# a notch, dug with the shovel
	for turn in 10:
		for z in range(0, DamGrid.NZ, 2):
			main.dig(Vector2(20, z), 0.2)
	main.advance_round(1.0)
	await _shot("2-notch")

	# the water finds the notch
	main.advance_round(25.0)
	await _shot("3-flow")
	main.yaw = 1.2
	main.pitch = 0.6
	main._look()
	await _shot("4-side")

	main.grid._lowest = 0.0
	main.advance_round(0.0)
	await _shot("5-cleared")

	load("res://game/notes.gd").dir = OUT + "/notes"
	main.notes.open()
	main.notes.text.text = "Screenshot run"
	await _shot("6-note")
	main.notes.save()
	print("fps ", Engine.get_frames_per_second(), " ", RenderingServer.get_video_adapter_name())
	quit()


func _shot(name: String) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])
	print("shot ", name)
