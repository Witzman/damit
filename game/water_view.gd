extends Node3D
## Water surfaces on both sides of the road, the pull into the inlet (what the
## player sees) and the gush out of the far end.

const WaterModel := preload("res://logic/water_model.gd")
const NORMAL_Y := WaterModel.NORMAL_Y
const FLOOD_Y := WaterModel.FLOOD_Y
## Flow in m3/s that looks and sounds like all there is.
const FULL_FLOW := 2.6

var _upstream: MeshInstance3D
var flow: MeshInstance3D
## How hard it is running: 0 closed, about 1 with everything open.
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


func show_water(water: WaterModel) -> void:
	_upstream.position.y = water.surface
	var flowing := water.flow()
	strength = clampf(flowing / FULL_FLOW, 0.0, 1.0)
	_gush.visible = flowing > 0.005
	flow.visible = _gush.visible
	var most := 0
	for column in water.flows.size():
		if water.flows[column] > water.flows[most]:
			most = column
	flow.position = Vector3((most - 2.5) * WaterModel.COLUMN_WIDTH, water.surface + 0.01, 2.8)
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
