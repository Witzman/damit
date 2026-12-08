extends Node3D
## Water surfaces on both sides of the road, a jet over every open column (what
## the player sees) and the gush out of the far end.

const WaterModel := preload("res://logic/water_model.gd")
const NORMAL_Y := WaterModel.NORMAL_Y
const FLOOD_Y := WaterModel.FLOOD_Y
## Flow in m3/s that looks and sounds like all there is.
const FULL_FLOW := 2.6

var _upstream: MeshInstance3D
## The jet of the column that carries the most.
var flow: MeshInstance3D
var jets: Array[MeshInstance3D] = []
var _surface_material: ShaderMaterial
var _ripple_age := 100.0
## How hard it is running: 0 closed, about 1 with everything open.
var strength := 0.0
var _gush: MeshInstance3D
var _gush_material: ShaderMaterial


func _init() -> void:
	# upstream covers the road, which is how it gets flooded
	_surface_material = _material(0.15, 0.0, 0.66)
	_upstream = _plane(Vector2(80, 42), Vector3(0, FLOOD_Y, 19), _surface_material)
	_plane(Vector2(80, 38), Vector3(0, NORMAL_Y - 0.3, -21), _material(0.15, 0.0, 0.8))
	_gush_material = _material(1.0, 0.8, 0.8)
	_gush = _plane(Vector2(1.0, 2.6), Vector3(0, 0.0, -3.3), _gush_material)
	var jet_material := _material(1.0, 0.75, 0.8)
	jet_material.set_shader_parameter("dip", 0.28)
	for column in 6:
		var jet := _plane(Vector2(0.34, 1.2), Vector3(_column_x(column), FLOOD_Y, 2.55), jet_material)
		(jet.mesh as PlaneMesh).subdivide_depth = 10
		jet.visible = false
		jets.append(jet)
	flow = jets[0]


func show_water(water: WaterModel) -> void:
	_upstream.position.y = water.surface
	var flowing := water.flow()
	strength = clampf(flowing / FULL_FLOW, 0.0, 1.0)
	_gush.visible = flowing > 0.005
	var most := 0
	for column in jets.size():
		var jet := jets[column]
		jet.visible = water.flows[column] > 0.005
		jet.position.y = water.surface + 0.012
		jet.scale.x = clampf(water.flows[column] / 0.35, 0.35, 1.0)
		if water.flows[column] > water.flows[most]:
			most = column
	flow = jets[most]
	_gush.scale.x = clampf(0.25 + strength, 0.25, 1.1)
	# the main jet also tells how much is running in all
	flow.scale.x = _gush.scale.x
	_gush_material.set_shader_parameter("flow", 0.3 + strength)
	_surface_material.set_shader_parameter("flow", 0.15 + strength)
	_surface_material.set_shader_parameter("notch", Vector2(flow.position.x, 2.4))
	_surface_material.set_shader_parameter("suction", strength if flow.visible else 0.0)


func calm() -> void:
	_ripple_age = 100.0
	_surface_material.set_shader_parameter("ripple_age", _ripple_age)


## Rings spreading from where something was moved.
func ripple(at: Vector3) -> void:
	_ripple_age = 0.0
	_surface_material.set_shader_parameter("ripple_at", Vector2(at.x, at.z))
	_surface_material.set_shader_parameter("ripple_age", 0.0)


func ripple_age() -> float:
	return _ripple_age


func _process(delta: float) -> void:
	_ripple_age += delta
	_surface_material.set_shader_parameter("ripple_age", _ripple_age)


static func _column_x(column: int) -> float:
	return (column - 2.5) * WaterModel.COLUMN_WIDTH


func surface_height() -> float:
	return _upstream.position.y


func _material(flow: float, foam: float, alpha: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/water.gdshader")
	material.set_shader_parameter("flow", flow)
	material.set_shader_parameter("foam", foam)
	material.set_shader_parameter("color", Color(0.13, 0.115, 0.06, alpha))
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
