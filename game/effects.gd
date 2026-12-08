extends Node3D
## What the work stirs up: mud, bubbles and bits that the current takes along.
## A fixed set of emitters, so the cost never grows.

const BURSTS := 3


class Burst extends Node3D:
	var mud: CPUParticles3D
	var bubbles: CPUParticles3D
	var bits: CPUParticles3D

	func emitting() -> bool:
		return mud.emitting or bits.emitting

	func start(surface: float, strength: float) -> void:
		# fast enough to reach the surface, never through it
		var depth := maxf(surface - position.y, 0.05)
		bubbles.initial_velocity_max = depth / bubbles.lifetime
		bubbles.initial_velocity_min = bubbles.initial_velocity_max * 0.5
		for particles: CPUParticles3D in [mud, bubbles, bits]:
			particles.scale_amount_max = 0.5 + strength * 0.5
			particles.scale_amount_min = particles.scale_amount_max * 0.5
			particles.restart()
			# above the water there is no mud to cloud and no bubble to rise
			particles.emitting = particles == bits or position.y < surface

	## Gone at once, including what is already flying.
	func stop() -> void:
		for particles: CPUParticles3D in [mud, bubbles, bits]:
			particles.restart()
			particles.emitting = false


var bursts: Array[Burst] = []
## Bits on the surface, on their way into the pipe.
var drifting: CPUParticles3D
var _next := 0


func _init() -> void:
	for i in BURSTS:
		var burst := Burst.new()
		burst.mud = _particles(burst, 18, 2.2, 0.34, Color(0.3, 0.2, 0.1, 0.55))
		burst.mud.spread = 180.0
		burst.mud.initial_velocity_max = 0.25
		burst.mud.gravity = Vector3(0, -0.03, -0.12)
		burst.bubbles = _particles(burst, 20, 1.6, 0.045, Color(0.9, 0.95, 0.9, 0.8))
		burst.bubbles.direction = Vector3.UP
		burst.bubbles.spread = 12.0
		burst.bubbles.gravity = Vector3.ZERO
		burst.bits = _particles(burst, 14, 2.5, 0.05, Color(0.45, 0.34, 0.16, 0.95))
		burst.bits.direction = Vector3(0, 0.2, -1)
		burst.bits.spread = 40.0
		burst.bits.initial_velocity_max = 0.5
		burst.bits.gravity = Vector3(0, -0.02, -0.15)
		add_child(burst)
		bursts.append(burst)
	drifting = _particles(self, 40, 4.0, 0.034, Color(0.52, 0.42, 0.22, 0.9))
	drifting.one_shot = false
	drifting.explosiveness = 0.0
	drifting.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drifting.emission_box_extents = Vector3(0.7, 0.0, 0.5)
	drifting.direction = Vector3(0, 0, -1)
	drifting.spread = 6.0
	drifting.gravity = Vector3.ZERO


## Something was moved at this spot. strength: 0 a touch, 1 a piece torn out.
func stir(at: Vector3, surface: float, strength: float) -> void:
	var burst := bursts[_next]
	_next = (_next + 1) % BURSTS
	burst.position = at
	burst.start(surface, strength)


## notch: where the water runs over. strength: 0 still, 1 with everything open.
func current(notch: Vector3, strength: float) -> void:
	drifting.position = notch + Vector3(0, 0.02, 0.9)
	drifting.emitting = strength > 0.0
	# slow enough that they end about where the water goes into the pipe
	drifting.initial_velocity_min = 0.12 + strength * 0.18
	drifting.initial_velocity_max = drifting.initial_velocity_min * 1.4


func clear() -> void:
	for burst in bursts:
		burst.stop()
	drifting.emitting = false
	drifting.restart()
	drifting.emitting = false


func _particles(parent: Node3D, amount: int, lifetime: float, size: float, color: Color) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.8
	particles.emitting = false
	particles.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.albedo_color = color
	material.albedo_texture = _soft_dot()
	# drawn over the water, which would otherwise swallow them
	material.render_priority = 1
	quad.material = material
	particles.mesh = quad
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.7, Color.WHITE)
	particles.color_ramp = fade
	material.vertex_color_use_as_albedo = true
	parent.add_child(particles)
	return particles


static var _dot: GradientTexture2D


static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.55, Color(1, 1, 1, 0.85))
		_dot = GradientTexture2D.new()
		_dot.gradient = gradient
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
	return _dot
