extends Node3D
## Shows a DamModel and turns mouse input into pulls. Animations never change rules.

signal piece_removed(id: int)
signal piece_grabbed(id: int)
## A heavy piece gave way by one step.
signal piece_jerked(id: int)
## Something moved here. strength: 0 a touch, 1 a piece torn out.
signal stirred(at: Vector3, strength: float)

const DamModel := preload("res://logic/dam_model.gd")
const Generator := preload("res://logic/dam_generator.gd")
const WaterModel := preload("res://logic/water_model.gd")
const Pull := preload("res://logic/pull.gd")
const Player := preload("res://game/player.gd")
const Materials := preload("res://game/materials.gd")
const Shapes := preload("res://game/shapes.gd")

static var tuning := preload("res://tuning.tres")
const SPACING := 0.34
const PICK_RADIUS := 0.22
const PULL_LENGTH := 0.45
const PULL_LIFT := 0.05
const SLIDE := Vector3(0, -0.09, 0.04)
const COLORS := {&"branch": Color(0.5, 0.42, 0.36), &"leaves": Color(1.0, 1.0, 1.0), &"mud": Color(0.4, 0.32, 0.25),
	&"log": Color(0.36, 0.28, 0.22)}

var player: Player
var model: DamModel
var nodes := {}
var aimed := -1
var held := -1
var pull_scale := 1.0
## Height of the pond, which presses on the pieces.
var surface := WaterModel.FLOOD_Y
var _tweens := {}
var _pulls := {}
var _home := {}
var _highlights := {}


func build(dam: DamModel) -> void:
	model = dam
	var random := RandomNumberGenerator.new()
	random.seed = dam.pieces.size()
	for id: int in dam.pieces:
		var piece: Dictionary = dam.pieces[id]
		var node := _make_piece(piece, dam.pieces.size() * 100 + id)
		# higher layers sit further back, so every piece is visible from the ledge
		node.position = Vector3(Generator.offset(piece) * SPACING,
			DamModel.height(piece.layer), 2.95 - piece.layer * 0.1)
		node.rotation += Vector3(0, random.randf_range(-0.35, 0.35), random.randf_range(-0.3, 0.3))
		add_child(node)
		nodes[id] = node
		_home[id] = node.position


## What to tell the player about the piece in the crosshair.
func hint(id: int) -> String:
	if not model.pieces.has(id):
		return ""
	match model.state(id, surface):
		&"wedged":
			return model.reason(id, surface)
		&"heavy":
			return "Heavy: hold and keep pulling toward you"
		&"free":
			return "Hold and pull toward you"
	return ""


func grab(id: int) -> bool:
	if not nodes.has(id) or not model.state(id, surface) in [&"free", &"heavy"]:
		return false
	var required: float = tuning.heavy_factor if model.state(id, surface) == &"heavy" else 1.0
	if not _pulls.has(id):
		_pulls[id] = Pull.new(required)
	_pulls[id].change_required(required)
	if _tweens.has(id):
		_tweens[id].kill()
	nodes[id].position = _spot(id)
	held = id
	player.look_locked = true
	piece_grabbed.emit(id)
	stirred.emit(nodes[id].position, 0.3)
	return true


func drag(pixels_toward_player: float) -> void:
	if held == -1:
		return
	if not model.state(held, surface) in [&"free", &"heavy"]:
		cancel_pull()
		return
	var pull: Pull = _pulls[held]
	var shown := pull.shown_progress()
	pull.drag(pixels_toward_player)
	nodes[held].position = _spot(held)
	if pull.required > 1.0 and pull.shown_progress() > shown and not pull.done():
		piece_jerked.emit(held)
		stirred.emit(nodes[held].position, 0.6)
	if pull.done():
		_remove(held)


## Where a piece belongs, including how far it has been pulled out.
func _spot(id: int) -> Vector3:
	var out: float = _pulls[id].shown_progress() if _pulls.has(id) else 0.0
	return _home[id] + Vector3(0, PULL_LIFT, PULL_LENGTH) * out


## Lets go. The piece stays where it is and keeps its progress.
func cancel_pull() -> void:
	held = -1
	if player != null:
		player.look_locked = false


## The current takes these pieces into the pipe.
func drift_away(ids: Array[int]) -> void:
	for id in ids:
		if not nodes.has(id):
			continue
		if held == id:
			_end_pull()
		var node := _forget(id)
		stirred.emit(node.position, 0.4)
		var tween := node.create_tween()
		tween.tween_property(node, "position", Vector3(0, 0.1, 2.0), randf_range(0.8, 1.6)).set_ease(Tween.EASE_IN)
		tween.tween_callback(node.queue_free)


## Takes a piece out of the books; the node stays for its last animation.
func _forget(id: int) -> MeshInstance3D:
	var node: MeshInstance3D = nodes[id]
	nodes.erase(id)
	_pulls.erase(id)
	_home.erase(id)
	if _tweens.has(id):
		_tweens[id].kill()
		_tweens.erase(id)
	node.material_overlay = null
	return node


## A pull that ends by itself keeps the view still while the button is down,
## otherwise the rest of the mouse movement swings the camera.
func _end_pull() -> void:
	held = -1
	if player != null:
		player.look_locked = player.look_locked and Input.is_action_pressed("grab")


func _remove(id: int) -> void:
	_end_pull()
	var slid := model.remove(id, surface)
	var node := _forget(id)
	stirred.emit(node.position, 1.0)
	var tween := node.create_tween()
	tween.tween_property(node, "position", node.position + Vector3(randf_range(-1.2, 1.2), 0.7, 1.1), 0.35)
	tween.tween_property(node, "position:y", -1.2, 0.35).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)
	for other: int in slid:
		if nodes.has(other):
			_home[other] += SLIDE
			_tweens[other] = nodes[other].create_tween()
			_tweens[other].tween_property(nodes[other], "position", _spot(other), 0.45) \
				.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	piece_removed.emit(id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_pull()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_released("grab"):
		cancel_pull()
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	elif event.is_action_pressed("grab"):
		grab(aimed)
	elif event is InputEventMouseMotion:
		drag(event.screen_relative.y * pull_scale)


func _process(_delta: float) -> void:
	if player == null or model == null:
		return
	aimed = held if held != -1 else _pick(player.camera.global_position, -player.camera.global_basis.z)
	var shown := {}
	if nodes.has(aimed):
		match model.state(aimed, surface):
			&"wedged":
				shown[aimed] = Color(1.0, 0.45, 0.05)
			&"heavy":
				shown[aimed] = Color(1.0, 0.85, 0.4)
			_:
				shown[aimed] = Color.WHITE
	for id: int in nodes:
		nodes[id].material_overlay = _highlight(shown[id]) if shown.has(id) else null


func _pick(from: Vector3, direction: Vector3) -> int:
	var best := -1
	var best_miss := PICK_RADIUS
	for id: int in nodes:
		var to: Vector3 = nodes[id].global_position - from
		var along := to.dot(direction)
		var miss := (to - direction * along).length()
		if along > 0.0 and miss < best_miss:
			best = id
			best_miss = miss
	return best


## A see-through glow over the piece. Works on any model, thin leaves included.
func _highlight(color: Color) -> StandardMaterial3D:
	if not _highlights.has(color):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_color = Color(color, 0.5)
		# drawn after the water, so it stays readable below the surface
		material.render_priority = 1
		_highlights[color] = material
	return _highlights[color]


## One grabbable tangle. Everything in it comes out together.
func _make_piece(piece: Dictionary, look_seed: int) -> MeshInstance3D:
	var random := RandomNumberGenerator.new()
	random.seed = look_seed
	var tool := Shapes.start()
	var spread := func(x: float, y: float, z: float) -> Vector3:
		return Vector3(random.randf_range(-x, x), random.randf_range(-y, y), random.randf_range(-z, z))
	var material: StandardMaterial3D
	match piece.kind:
		&"branch":
			material = Materials.textured("bark", Color.WHITE, 3.0)
			var a: Vector3 = Vector3(-0.31, 0, 0) + spread.call(0.01, 0.04, 0.04)
			var b: Vector3 = Vector3(0.31, 0, 0) + spread.call(0.01, 0.04, 0.04)
			Shapes.stick(tool, random, a, b, random.randf_range(0.04, 0.055), Color.WHITE, 8)
			for i in 9:
				var from: Vector3 = a.lerp(b, random.randf()) + spread.call(0.02, 0.03, 0.03)
				var way: Vector3 = spread.call(0.2, 0.14, 0.1)
				Shapes.stick(tool, random, from, from + way, random.randf_range(0.008, 0.022))
		&"log":
			material = Materials.textured("bark", Color.WHITE, 3.0)
			Shapes.stick(tool, random, Vector3(-0.27, 0, 0), Vector3(0.27, 0, 0), 0.11, Color.WHITE, 10)
		&"leaves":
			material = Materials.foliage().duplicate()
			for i in 7:
				var from: Vector3 = spread.call(0.12, 0.08, 0.08)
				Shapes.stick(tool, random, from, from + spread.call(0.22, 0.14, 0.1), 0.01, Color(0.3, 0.2, 0.12))
			for i in 150:
				var color := Color(0.2, 0.32, 0.07).lerp(Color(0.66, 0.43, 0.1), random.randf() * random.randf())
				Shapes.leaf(tool, random, spread.call(0.2, 0.12, 0.12), random.randf_range(0.025, 0.045), color)
		_:
			material = Materials.textured("mud", Color.WHITE, 3.0)
			for i in 5:
				Shapes.lump(tool, random, spread.call(0.11, 0.05, 0.05), Vector3(0.26, 0.17, 0.2))
			for i in 8:
				var from: Vector3 = spread.call(0.12, 0.07, 0.07)
				Shapes.stick(tool, random, from, from + spread.call(0.25, 0.14, 0.12), 0.012)
	var twig := Color(0.28, 0.2, 0.13) if piece.kind == &"leaves" else Color.WHITE
	for i in 4:
		var middle: Vector3 = spread.call(0.08, 0.1, 0.08)
		var reach: Vector3 = Vector3(random.randf_range(0.16, 0.3), random.randf_range(-0.16, 0.16), random.randf_range(-0.07, 0.07))
		Shapes.stick(tool, random, middle - reach, middle + reach, random.randf_range(0.009, 0.019), twig)
	var node := MeshInstance3D.new()
	node.mesh = Shapes.finish_within(tool, Vector3(0.65, 0.34, 0.4))
	material.albedo_color = COLORS[piece.kind]
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	return node
