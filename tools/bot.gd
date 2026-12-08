extends SceneTree
## Plays one round with nothing but input events, as a player would: click, walk,
## look, hold and pull. Exit 1 if the road is not cleared. Needs a display (the
## game only listens while the mouse is captured):
##   xvfb-run -a godot --path . --fixed-fps 30 --script tools/bot.gd

const OUT := "res://build/shots"
const SEEDS := [5, 12]
const MAX_PULLS := 60

var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	# the pond takes minutes; the bot does not have them
	load("res://tuning.tres").time_scale = 20.0
	await _frames(5)
	for dam_seed: int in SEEDS:
		main.new_round(dam_seed)
		await _frames(3)
		if not await _clear():
			printerr("BOT FAILED seed ", dam_seed)
			quit(1)
			return
		print("BOT cleared seed ", dam_seed)
		await _picture("bot-cleared-%d" % dam_seed)
	quit(0)


func _clear() -> bool:
	await _click(true)
	await _click(false)
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		printerr("BOT: clicking does not capture the mouse")
		return false
	if not await _walk():
		return false
	var view: Node = main.dam_view
	var pictured := false
	var pulls := 0
	for turn in MAX_PULLS * 4:
		if main.water.done():
			break
		var id := _next(view.model)
		if id == -1:
			await _frames(30)
			continue
		if not await _pull(view, id):
			# something nearer is in the way of the crosshair: take that instead
			id = view.aimed
			if not (view.nodes.has(id) and view.model.state(id, main.water.surface) in [&"free", &"heavy"]) \
					or not await _pull(view, id):
				await _frames(30)
				continue
		pulls += 1
		if pulls == 8:
			await _picture("bot-working")
	for second in 60:
		if main.hud.finished.visible:
			return true
		await _frames(30)
	printerr("BOT: water level stuck at ", main.water.surface, " after ", pulls, " pulls")
	return false


## The highest piece that gives way.
func _next(model: RefCounted) -> int:
	var best := -1
	for id: int in model.pieces:
		if model.state(id, main.water.surface) in [&"free", &"heavy"] \
				and (best == -1 or model.pieces[id].layer > model.pieces[best].layer):
			best = id
	return best


## A few steps left and right, with the keys. Each key is judged on its own step,
## along the direction the player faces.
func _walk() -> bool:
	for key: Key in [KEY_A, KEY_D, KEY_D, KEY_A]:
		var before: Vector3 = main.player.position
		_key(key, true)
		await _frames(8)
		_key(key, false)
		var side: float = (main.player.position - before).dot(main.player.basis.x)
		if side * (-1.0 if key == KEY_A else 1.0) < 0.05:
			printerr("BOT: walking does nothing (", OS.get_keycode_string(key), ", ", side, ")")
			return false
	return true


func _pull(view: Node, id: int) -> bool:
	# sliding pieces are still moving: look again until the crosshair has it
	for attempt in 8:
		if not view.nodes.has(id):
			return true
		await _look_at(view.nodes[id].global_position)
		if view.aimed == id:
			break
		await _frames(5)
	if view.aimed != id:
		return false
	await _click(true)
	for step in 100:
		if view.model.state(id, main.water.surface) == &"gone":
			break
		_move(Vector2(0, 60))
		await _frames(1)
	await _click(false)
	await _frames(10)
	return view.model.state(id, main.water.surface) == &"gone"


## Turns the view with mouse movements, the way the player does.
func _look_at(point: Vector3) -> void:
	var player: Node3D = main.player
	for i in 3:
		var way: Vector3 = point - player.camera.global_position
		var turn := wrapf(atan2(-way.x, -way.z) - player.rotation.y, -PI, PI)
		var tilt: float = atan2(way.y, Vector2(way.x, way.z).length()) - player.camera.rotation.x
		var speed: float = player.LOOK_SPEED * player.sensitivity
		var up_down := -tilt / speed
		_move(Vector2(-turn / speed, -up_down if player.invert_y else up_down))
		await _frames(2)


func _move(by: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	event.screen_relative = by
	Input.parse_input_event(event)


func _click(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = root.get_visible_rect().size / 2.0
	Input.parse_input_event(event)
	await _frames(2)


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _picture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OUT, name])
