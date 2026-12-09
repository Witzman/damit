extends SceneTree
## Plays rounds with nothing but input events, as a player would: aim the mouse at
## the dam, hold the left button and dig a channel from the pond to the pipe, turn
## and zoom the view. Exit 1 if the pond is not drained. Needs a display:
##   xvfb-run -a godot --path . --fixed-fps 30 --script tools/bot.gd

const OUT := "res://build/shots"
const DamGrid := preload("res://logic/dam_grid.gd")
const SEEDS := [5, 12]
## The bot digs one stretch of channel after another, from the pond side to the pipe.
const COLUMN := 24
const MAX_FRAMES_PER_SPOT := 400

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
	if not await _view():
		return false
	var grid: DamGrid = main.grid
	var pictured := false
	for z in range(DamGrid.NZ - 2, -1, -3):
		var spot := Vector2(COLUMN, z)
		if not await _dig_spot(spot):
			printerr("BOT: cannot dig at ", spot)
			return false
		if not pictured and z < DamGrid.NZ / 2:
			pictured = true
			await _picture("bot-working")
	for second in 120:
		if main.hud.finished.visible:
			return true
		await _frames(30)
	printerr("BOT: pond stuck at ", grid.surface, " after the channel was dug")
	return false


## Turning and zooming with the mouse, the way the player does.
func _view() -> bool:
	var yaw: float = main.yaw
	var distance: float = main.distance
	_motion(Vector2(40, 0), MOUSE_BUTTON_MASK_RIGHT)
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await _frames(2)
	if is_equal_approx(main.yaw, yaw) or is_equal_approx(main.distance, distance):
		printerr("BOT: turning or zooming does nothing")
		return false
	return true


## Holds the left button over a cell until the ground there is down to the creek bed.
## As the ground sinks the pointer follows it, as a player's hand would.
func _dig_spot(spot: Vector2) -> bool:
	var grid: DamGrid = main.grid
	var i := int(spot.y) * DamGrid.NX + int(spot.x)
	var height: float = grid.ground[i]
	var at := await _aim(spot)
	var aimed: Vector2 = main.aimed()
	if aimed.distance_to(spot) > 3.0:
		printerr("BOT: aimed at ", aimed, " instead of ", spot)
		return false
	_button(MOUSE_BUTTON_LEFT, true, at)
	for frame in MAX_FRAMES_PER_SPOT:
		if grid.ground[i] <= DamGrid.FLOOR + 0.1:
			break
		if frame % 4 == 3:
			at = await _aim(spot)
		else:
			await _frames(1)
	_button(MOUSE_BUTTON_LEFT, false, at)
	await _frames(2)
	if grid.ground[i] > DamGrid.FLOOR + 0.1:
		printerr("BOT: ground %f at %s (was %f), aimed %s" % [grid.ground[i], spot, height, main.aimed()])
	return grid.ground[i] <= DamGrid.FLOOR + 0.1


## Moves the pointer to a cell, a real pointer move so the window sees it like the
## player's mouse. Returns the screen point.
func _aim(spot: Vector2) -> Vector2:
	var grid: DamGrid = main.grid
	var height: float = grid.ground[int(spot.y) * DamGrid.NX + int(spot.x)]
	var point: Vector2 = main.camera.unproject_position(main.grid_view.world(spot, height))
	main.get_viewport().warp_mouse(point)
	await _frames(3)
	return point


func _motion(by: Vector2, mask: int, at := Vector2(-1, -1)) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = by
	event.screen_relative = by
	event.button_mask = mask
	event.position = at if at.x >= 0.0 else root.get_visible_rect().size / 2.0
	event.global_position = event.position
	Input.parse_input_event(event)


func _button(index: MouseButton, down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = down
	event.position = at
	event.global_position = at
	Input.parse_input_event(event)


func _wheel(index: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = true
	event.position = root.get_visible_rect().size / 2.0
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
