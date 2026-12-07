extends "res://tests/case.gd"

const Player := preload("res://game/player.gd")
const AREA := AABB(Vector3(-4, 0, -4), Vector3(8, 3, 8))


func test_point_outside_is_put_on_the_edge() -> void:
	check(Player.clamp_to_area(Vector3(9, 1, -9), AREA) == Vector3(4, 1, -4), "not clamped")


func test_point_inside_stays() -> void:
	check(Player.clamp_to_area(Vector3(1, 1, 2), AREA) == Vector3(1, 1, 2), "moved")


func test_walking_for_long_stays_on_the_ledge() -> void:
	var player := Player.new()
	player.position = Player.START
	tree.root.add_child(player)
	Input.action_press("move_forward")
	for i in 100:
		player._physics_process(0.1)
	Input.action_release("move_forward")
	check(Player.AREA.grow(0.001).has_point(player.position), "left the area: %s" % player.position)
	player.free()


func test_look_up_and_down_can_be_inverted() -> void:
	var player := Player.new()
	var start: float = player.camera.rotation.x
	player.look(Vector2(0, -100))
	check(player.camera.rotation.x > start, "mouse forward must look up by default")
	player.camera.rotation.x = start
	player.invert_y = true
	player.look(Vector2(0, -100))
	check(player.camera.rotation.x < start, "inverted: mouse forward must look down")
	player.look(Vector2(100, 0))
	check(player.rotation.y < 0.0, "left/right must not be inverted")
	player.free()


func test_sensitivity_scales_the_look() -> void:
	var player := Player.new()
	player.sensitivity = 2.0
	player.look(Vector2(100, 0))
	check(is_equal_approx(player.rotation.y, -200 * Player.LOOK_SPEED), "%f" % player.rotation.y)
	player.free()
