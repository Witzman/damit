extends "res://tests/case.gd"

const Generator := preload("res://logic/dam_generator.gd")
const DamView := preload("res://game/dam_view.gd")
const Player := preload("res://game/player.gd")


func _view(dam_seed := 3) -> DamView:
	var player := Player.new()
	tree.root.add_child(player)
	var view := DamView.new()
	view.player = player
	tree.root.add_child(view)
	view.build(Generator.generate(dam_seed))
	return view


func _free(view: DamView) -> void:
	view.player.free()
	view.free()


func _first(view: DamView, state: StringName) -> int:
	for id: int in view.model.pieces:
		if view.model.state(id, view.surface) == state:
			return id
	return -1


func test_one_node_per_piece() -> void:
	var view := _view()
	check(view.nodes.size() == view.model.pieces.size() and view.get_child_count() == view.nodes.size(), "count")
	_free(view)


func test_cancel_and_focus_loss_unlock_the_camera() -> void:
	var view := _view()
	var id := _first(view, &"free")
	check(view.grab(id) and view.player.look_locked, "grab did not lock")
	view.cancel_pull()
	check(not view.player.look_locked, "cancel left it locked")
	view.grab(id)
	view.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not view.player.look_locked, "focus loss left it locked")
	_free(view)


func test_pulling_far_enough_removes_the_piece() -> void:
	var view := _view()
	var removed: Array[int] = []
	view.piece_removed.connect(func(id: int) -> void: removed.append(id))
	var id := _first(view, &"free")
	view.grab(id)
	view.drag(300)
	view.cancel_pull()
	check(removed.is_empty() and view.model.state(id, view.surface) == &"free", "removed too early")
	view.grab(id)
	view.drag(300)
	check(removed == [id] and view.model.state(id, view.surface) == &"gone", "progress was not kept")
	check(not view.player.look_locked, "still locked")
	_free(view)


func test_wedged_piece_cannot_be_grabbed() -> void:
	var view := _view()
	var id := _first(view, &"wedged")
	check(not view.grab(id) and not view.player.look_locked, "grabbed a wedged piece")
	check(view.hint(id) == view.model.reason(id, view.surface) and view.hint(id) != "", "no reason: " + view.hint(id))
	_free(view)


func _release_button(view: DamView) -> void:
	Input.action_release("grab")
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = false
	view._unhandled_input(event)


func test_camera_stays_locked_until_the_button_is_released() -> void:
	var view := _view()
	Input.action_press("grab")
	view.grab(_first(view, &"free"))
	view.drag(5000)
	check(view.held == -1 and view.player.look_locked, "unlocked while the button is still down")
	_release_button(view)
	check(not view.player.look_locked, "release left it locked")
	_free(view)


func test_held_piece_that_drifts_unlocks_the_camera() -> void:
	var view := _view()
	var id := _first(view, &"free")
	view.grab(id)
	view.drift_away([id] as Array[int])
	check(view.held == -1 and not view.nodes.has(id) and not view.player.look_locked, "still holding")
	view.drag(5000)
	_free(view)


func test_half_pulled_piece_stays_out_when_it_slides() -> void:
	var view := _view()
	view.surface = 0.15
	for id: int in view.model.pieces:
		if view.model.pieces[id].layer > 2:
			view.model._gone[id] = true
	var lower := -1
	for id: int in view.model.pieces:
		if view.model.pieces[id].layer == 1 and view.model.pieces[id].above.size() == 2:
			lower = id
			break
	view.model.pieces[lower].merge({kind = &"branch", hooked_by = -1, wash = 1.0}, true)
	var upper: int = view.model.pieces[lower].above[0]
	view.model.pieces[upper].merge({kind = &"branch", hooked_by = -1, wash = 1.0}, true)
	var rest: Vector3 = view.nodes[upper].position
	view.grab(upper)
	var half: float = view.tuning.pull_distance * 0.5
	view.drag(half)
	var pulled_out: float = view.nodes[upper].position.z - rest.z
	view.cancel_pull()
	view.grab(lower)
	view.drag(5000)
	await tree.create_timer(0.6).timeout
	var expected: Vector3 = rest + view.SLIDE + Vector3(0, view.PULL_LIFT, view.PULL_LENGTH) * 0.5
	check(pulled_out > 0.1 and view.nodes[upper].position.is_equal_approx(expected),
		"snapped to %s, expected %s" % [view.nodes[upper].position, expected])
	_free(view)


func test_piece_that_wedges_while_held_is_let_go() -> void:
	var view := _view()
	var id := _first(view, &"free")
	view.grab(id)
	view.model.pieces[id].kind = &"log"
	view.drag(5000)
	check(view.held == -1 and view.nodes.has(id) and view.model.state(id, view.surface) == &"wedged",
		"the piece lost its node")
	check(not view.player.look_locked, "camera locked")
	_free(view)
