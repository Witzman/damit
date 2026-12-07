extends Node3D
## First-person view on the gravel ledge in front of the culvert inlet.

const AREA := AABB(Vector3(-2.2, 0.6, 4.1), Vector3(4.4, 0.0, 1.5))
const START := Vector3(0, 0.6, 4.7)
const EYE_HEIGHT := 1.6
static var tuning := preload("res://tuning.tres")
const LOOK_SPEED := 0.0025

var look_locked := false
var invert_y := false
var sensitivity := 1.0
var camera: Camera3D


static func clamp_to_area(p: Vector3, area: AABB) -> Vector3:
	return p.clamp(area.position, area.end)


func _init() -> void:
	camera = Camera3D.new()
	camera.position.y = EYE_HEIGHT
	camera.rotation.x = deg_to_rad(-32)
	camera.far = 90.0
	add_child(camera)


func _physics_process(delta: float) -> void:
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var step := Vector3(move.x, 0, move.y).rotated(Vector3.UP, rotation.y) * tuning.walk_speed * delta
	position = clamp_to_area(position + step, AREA)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and not look_locked \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.screen_relative)


func look(relative: Vector2) -> void:
	rotation.y -= relative.x * LOOK_SPEED * sensitivity
	var up_down := -relative.y if invert_y else relative.y
	camera.rotation.x = clampf(camera.rotation.x - up_down * LOOK_SPEED * sensitivity, -1.3, 0.6)
