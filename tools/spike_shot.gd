extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var m: Node = load("res://spike/main.tscn").instantiate()
	root.add_child(m)
	await _shot("a-start")
	for k in 10:
		for z in range(0, 20, 2):
			m.sim.dig(Vector2(20, z), 3.0, 0.07)
		for i in 45:
			m.sim.advance(1.0 / 45.0)
	await _shot("b-notch")
	for i in 45 * 25:
		m.sim.advance(1.0 / 45.0)
	for i in 60:
		await process_frame
	await _shot("c-flow")
	m.yaw = 1.2
	m.pitch = 0.6
	await _shot("d-side")
	print("fps ", Engine.get_frames_per_second(), " ", RenderingServer.get_video_adapter_name())
	quit()
func _shot(n: String) -> void:
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/shots/spike-" + n + ".png")
