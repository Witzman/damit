extends Node3D
## Water surfaces on both sides of the road, the pull into the inlet (what the
## player sees) and the gush out of the far end.

const WaterModel := preload("res://logic/water_model.gd")
const NORMAL_Y := 0.15
const FLOOD_Y := 1.4
## Lowest surface a partly opened dam reaches: still over the road.
const HELD_Y := 1.04
const HELD_LEVEL := 0.4

var _upstream: MeshInstance3D
var flow: MeshInstance3D
## How hard it is running: 0 closed, about 1 broken through.
var strength := 0.0
var _gush: MeshInstance3D
var _gush_material: ShaderMaterial


func _init() -> void:
	# upstream covers the road, which is how it gets flooded
	_upstream = _plane(Vector2(80, 42), Vector3(0, FLOOD_Y, 19), _material(0.15, 0.0, 0.55))
	_plane(Vector2(80, 38), Vector3(0, NORMAL_Y - 0.3, -21), _material(0.15, 0.0, 0.8))
	_gush_material = _material(1.0, 0.8, 0.8)
	_gush = _plane(Vector2(1.0, 2.6), Vector3(0, 0.0, -3.3), _gush_material)
	flow = _plane(Vector2(0.8, 1.4), Vector3(0, FLOOD_Y, 2.8), _gush_material)


func show_water(water: WaterModel, opening: float) -> void:
	if water.level >= HELD_LEVEL:
		_upstream.position.y = remap(water.level, HELD_LEVEL, 1.0, HELD_Y, FLOOD_Y)
	else:
		_upstream.position.y = remap(water.level, 0.0, HELD_LEVEL, NORMAL_Y, HELD_Y)
	var flowing := water.level - water.target > 0.001
	flow.position.y = _upstream.position.y + 0.01
	# grows with every piece, full once the dam breaks
	strength = opening * (1.0 if flowing else 0.4)
	if flowing:
		strength = 1.0 if water.target <= 0.0 else 0.15 + opening
	_gush.visible = strength > 0.0
	flow.visible = _gush.visible
	_gush.scale.x = clampf(0.25 + strength, 0.25, 1.1)
	flow.scale.x = _gush.scale.x
	_gush_material.set_shader_parameter("flow", 0.3 + strength)


func surface_height() -> float:
	return _upstream.position.y


func _material(flow: float, foam: float, alpha: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/water.gdshader")
	material.set_shader_parameter("flow", flow)
	material.set_shader_parameter("foam", foam)
	material.set_shader_parameter("color", Color(0.11, 0.085, 0.045, alpha))
	return material


func _plane(size: Vector2, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	add_child(instance)
	return instance
