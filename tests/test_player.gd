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
