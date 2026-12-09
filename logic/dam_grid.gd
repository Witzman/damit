extends RefCounted
## The dam as a height grid, and the water that runs over it, wears it away and
## breaks through it. No scene access; the same seed always gives the same dam.
## x runs across the dam, z along the creek: z = 0 is the pipe side, NZ-1 the pond side.

const NX := 48
const NZ := 20
## Metres per cell.
const CELL := 0.1
## The creek bed.
const FLOOR := 0.15
## Pond level of a full pond.
const FULL := 1.4
## Below this the creek is back in its bed.
const DONE := 0.25
## What the creek brings, in m3/s.
const INFLOW := 0.005
const STEP := 1.0 / 45.0
const CRITICAL := 0.008
const WARNING := 2.5
## Calm after a breach, so each one can be watched.
const REST := 25.0
## How much of its momentum water keeps per step.
const MOMENTUM := 0.985
static var tuning := preload("res://tuning.tres")

var ground := PackedFloat32Array()
## 0.4 packed hard ... 1.8 loose: how fast water and shovel take it.
var soft := PackedFloat32Array()
var depth := PackedFloat32Array()
## m3/s leaving each cell, and its direction.
var flow := PackedFloat32Array()
var push := PackedVector2Array()
var surface := FULL
var outflow := 0.0
## Column that is about to give way, or -1.
var cracking := -1
var breaches := 0
var _crack_time := 0.0
var _rest := 6.0
## Momentum between neighbours: left, right, to the pipe, to the pond (m3/s).
var _pipes := PackedFloat32Array()
var _left := 0.0
var _random := RandomNumberGenerator.new()


func _init(dam_seed: int) -> void:
	_random.seed = dam_seed
	var noise := FastNoiseLite.new()
	noise.seed = dam_seed
	noise.frequency = 0.11
	ground.resize(NX * NZ)
	soft.resize(NX * NZ)
	depth.resize(NX * NZ)
	flow.resize(NX * NZ)
	push.resize(NX * NZ)
	_pipes.resize(NX * NZ * 4)
	for x in NX:
		var thick := 0.62 + 0.3 * noise.get_noise_2d(x * 1.7, 50.0)
		var crest := 1.52 + 0.1 * noise.get_noise_2d(x * 2.0, 90.0)
		for z in NZ:
			var across := absf(z / float(NZ - 1) - 0.55) / thick
			var shape := clampf(1.35 - across * across * 1.6, 0.1, 1.0)
			var i := z * NX + x
			ground[i] = FLOOR + (crest - FLOOR) * shape + 0.05 * noise.get_noise_2d(x * 6.0, z * 6.0)
			soft[i] = clampf(1.0 + 1.8 * noise.get_noise_2d(x + 200.0, z), 0.4, 1.8)


## 1 = pond full, 0 = drained.
var level: float:
	get:
		return clampf((surface - DONE) / (FULL - DONE), 0.0, 1.0)
var _lowest := 1.0


func points() -> int:
	return floori((1.0 - _lowest) * tuning.water_points)


func done() -> bool:
	return _lowest <= 0.0


func advance(delta: float) -> void:
	_left += delta * tuning.time_scale
	while _left >= STEP:
		_left -= STEP
		_step()


## The shovel. at: cell coordinates.
func dig(at: Vector2, radius: float, amount: float) -> float:
	var taken := 0.0
	for z in range(maxi(0, int(at.y - radius)), mini(NZ, int(at.y + radius) + 1)):
		for x in range(maxi(0, int(at.x - radius)), mini(NX, int(at.x + radius) + 1)):
			var near := 1.0 - Vector2(x, z).distance_to(at) / radius
			if near > 0.0:
				var i := z * NX + x
				var cut := minf(amount * minf(near * 2.0, 1.0) * (0.5 + 0.5 * soft[i]), ground[i] - FLOOR)
				ground[i] -= cut
				taken += cut
	return taken


func _step() -> void:
	var change := PackedFloat32Array()
	change.resize(NX * NZ)
	var area := CELL * CELL
	var from_pond := 0.0
	var out := 0.0
	var most := 0.6 * 1.1 * sqrt(19.6 * maxf(0.0, surface - FLOOR))
	var throttle := minf(1.0, most / maxf(outflow, 0.001))
	for z in NZ:
		for x in NX:
			var i := z * NX + x
			# the pond feeds its row of cells
			if z == NZ - 1:
				var want := maxf(0.0, surface - ground[i]) - depth[i]
				change[i] += want * 0.5
				from_pond += want * 0.5 * area
			var water := depth[i]
			if water < 0.001:
				for side in 4:
					_pipes[i * 4 + side] = 0.0
				flow[i] = 0.0
				push[i] = Vector2.ZERO
				continue
			var head := ground[i] + water
			var give := [0.0, 0.0, 0.0, 0.0]
			var to := [i - 1 if x > 0 else -1, i + 1 if x < NX - 1 else -1, i - NX if z > 0 else -1, i + NX if z < NZ - 1 else -1]
			var total := 0.0
			for side in 4:
				var n: int = to[side]
				var other: float
				var sill: float
				if n >= 0:
					other = ground[n] + depth[n]
					sill = maxf(ground[i], ground[n])
				elif side == 2:
					other = FLOOR
					sill = ground[i]
				else:
					continue
				var drop := head - other
				var over := head - sill
				var most_here := 2.5 * CELL * maxf(over, 0.0) * sqrt(maxf(over, 0.0))
				var rate := clampf(_pipes[i * 4 + side] * MOMENTUM + STEP * 9.8 * CELL * drop, 0.0, most_here)
				if n < 0:
					rate = 1.7 * CELL * maxf(over, 0.0) * sqrt(maxf(over, 0.0)) * throttle
				_pipes[i * 4 + side] = rate
				var volume := rate * STEP
				give[side] = volume
				total += volume
			var have := water * area
			var scale := minf(1.0, have / maxf(total, 1e-9))
			for side in 4:
				_pipes[i * 4 + side] *= scale
				var volume: float = give[side] * scale
				if volume <= 0.0:
					continue
				change[i] -= volume / area
				if to[side] >= 0:
					change[to[side]] += volume / area
				else:
					out += volume
			flow[i] = total * scale / STEP
			push[i] = Vector2(give[1] - give[0], give[3] - give[2]) * scale / STEP
	for i in NX * NZ:
		depth[i] = maxf(0.0, depth[i] + change[i])
	outflow = lerpf(outflow, out / STEP, 0.2)
	var pond_area: float = tuning.pond_area_low + tuning.pond_area_rise * (surface - FLOOR) / (FULL - FLOOR)
	surface = clampf(surface + (INFLOW * STEP - from_pond) * tuning.pond_speed / pond_area, FLOOR, FULL)
	_lowest = minf(_lowest, level)
	_erode()
	_slump()
	_crack()


func _erode() -> void:
	for i in NX * NZ:
		var strength := flow[i] / CELL - CRITICAL
		if strength > 0.0:
			ground[i] = maxf(FLOOR, ground[i] - tuning.erosion * strength * soft[i] * STEP)


## Wet banks that stand too steep slide into the channel, so channels widen.
func _slump() -> void:
	for z in NZ:
		for x in NX - 1:
			var i := z * NX + x
			var step := ground[i] - ground[i + 1]
			var low := i + 1 if step > 0.0 else i
			var high := i if step > 0.0 else i + 1
			var holds := 0.12 if depth[low] > 0.01 else 0.35
			var extra := absf(step) - holds
			if extra > 0.0:
				var slide := extra * 0.04 * soft[high]
				ground[high] -= slide
				ground[low] += slide * 0.5


## Cells of a column that still stand against the water.
func wall(x: int) -> int:
	var count := 0
	for z in NZ:
		if ground[z * NX + x] > surface - 0.12:
			count += 1
	return count


## A stretch that got too thin gives way, after a warning.
func _crack() -> void:
	if surface < FLOOR + 0.45:
		cracking = -1
		return
	if cracking < 0:
		_rest -= STEP
		if _rest > 0.0:
			return
		for x in range(2, NX - 2):
			var thin := wall(x)
			if thin >= 1 and thin <= 3 and wall(x - 1) <= 5 and wall(x + 1) <= 5:
				cracking = x
				_crack_time = WARNING
				break
		return
	_crack_time -= STEP
	if _crack_time > 0.0:
		return
	var bottom := maxf(FLOOR, surface - _random.randf_range(0.25, 0.4))
	var half := _random.randi_range(3, 5)
	for x in range(maxi(0, cracking - half), mini(NX, cracking + half + 1)):
		var edge := absf(x - cracking) / float(half + 1)
		for z in NZ:
			var i := z * NX + x
			ground[i] = minf(ground[i], bottom + edge * edge * 0.3 + _random.randf() * 0.04)
	breaches += 1
	_rest = REST
	cracking = -1
