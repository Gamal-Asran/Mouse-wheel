extends "res://levels/courses/course_track.gd"

const TURN_START := 45.0
const TURN_RADIUS := 11.0
const CHUTE_X := TURN_START + TURN_RADIUS
const CHUTE_START := TURN_RADIUS
const BRIDGE_START := 38.0
const BRIDGE_END := 56.0
const LOWER_FLOOR := -1.55
const PAD_START := 61.6
const GAP_START := 64.0
const GAP_END := 69.0
const TUBE_START := 77.0
const TUBE_END := 101.0
const TUBE_RADIUS := 3.65
const TUBE_ARC := 132.0
const HOLE_ARC := 21.0
const FROST_START := 119.0
const FROST_END := 139.0
const FERRY_START := 145.0
const FERRY_END := 162.0
const FERRY_LENGTH := 4.2
const FERRY_WIDTH := 3.55
const FERRY_GRADE := 0.29
const SUMMIT := LOWER_FLOOR + FERRY_GRADE * (FERRY_END - FERRY_START)
const FERRY_PAUSE := 0.8
const FERRY_TRAVEL := 3.2
const FAN_STATIONS: Array[float] = [42.0, 47.0, 52.0]
const RAIL := Color("1688ad")
const DEEP_ICE := Color("37628d")
const LIP := Color("54d5e8")

var _snow: StandardMaterial3D
var _time: float = 0.0
var _bounce_lock: float = 0.0
var _incoming: Vector3 = Vector3.ZERO
var _fans: Array[Node3D] = []
var _gusts: Array[CPUParticles3D] = []
var _pad_fired: bool = false
var _ferry: AnimatableBody3D
var _ferry_gate: CollisionShape3D
var _ferry_gate_mesh: MeshInstance3D
var _ferry_time: float = -1.0


func build(_wood: Material) -> void:
	_snow = StandardMaterial3D.new()
	_snow.albedo_texture = preload("res://texture/platform/snow_02_diff_1k.jpg")
	_snow.albedo_color = Color("b8e5fc")
	_snow.uv1_triplanar = true
	_snow.uv1_scale = Vector3.ONE * 0.34
	_snow.roughness = 0.34
	_runway()
	_half_pipe()
	_drift_turn()
	_slalom()
	_wind_bridge()
	_jump_gap()
	_broken_tube()
	_frost_bridge()
	_ice_ferry()


func reset_run() -> void:
	super.reset_run()
	_time = 0.0
	_bounce_lock = 0.0
	_incoming = Vector3.ZERO
	_pad_fired = false
	_ferry_time = -1.0
	_place_ferry()
	for gust: CPUParticles3D in _gusts:
		gust.restart()


func tick(rider: Rider, delta: float) -> void:
	super.tick(rider, delta)
	if rider.state == Rider.State.BARREL_FLIGHT:
		return
	_time += delta
	_bounce_lock = maxf(0.0, _bounce_lock - delta)
	_bounce_off_pillars(rider)
	var pos: Vector3 = to_local(rider.global_position)
	_update_ferry(pos, rider.is_on_floor(), delta)
	for i: int in FAN_STATIONS.size():
		var wave: float = _gust_strength(i)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_fans[i].rotate_x((5.0 + 10.0 * wave) * delta * side)
		_gusts[i].speed_scale = 0.6 + wave * 1.2
		var reach: float = 1.0 - smoothstep(0.8, 2.6, absf(pos.z - FAN_STATIONS[i]))
		if reach > 0.0 and absf(pos.x - CHUTE_X) < 3.6 and pos.y < LOWER_FLOOR + 2.6:
			rider.velocity += global_basis.x * (-side * wave * reach * 20.0 * delta)
	if pos.z < PAD_START - 0.6:
		_pad_fired = false
	if (
		not _pad_fired
		and rider.is_on_floor()
		and not rider.is_crashing()
		and pos.z >= PAD_START
		and pos.z < GAP_START
		and absf(pos.x - CHUTE_X) < 2.95
		and rider.velocity.dot(global_basis.z) > 0.35
	):
		_pad_fired = true
		var local_velocity: Vector3 = global_basis.inverse() * rider.velocity
		var forward: float = maxf(8.7, local_velocity.z)
		var lateral: float = clampf(local_velocity.x, -1.9, 1.9)
		rider.velocity = global_basis * Vector3(lateral, 5.7, forward)
		rider.drive.speed = forward
		rider.jump_released.emit(0.7)
	_incoming = rider.velocity


func hint(pos: Vector3) -> String:
	if pos.x < 24.0:
		return "Ice runway   ·   Coast through the curve   ·   S counter-brakes"
	if pos.x < TURN_START:
		if pos.x >= 26 and pos.x < 37:
			return "Frost wheel   ·   Countersteer against the arrows"
		return "Half-pipe   ·   Ride the middle or bank up the sides"
	if pos.z < CHUTE_START:
		return "Banked turn   ·   Steer right around the bumpers"
	if pos.z < BRIDGE_START:
		return "Downhill slalom   ·   Follow the openings between the walls"
	return "Fan bridge   ·   Steer into each gust" if pos.z < BRIDGE_END else _finish_hint(pos.z)


func _finish_hint(z: float) -> String:
	if z < TUBE_START:
		return "Bounce gap   ·   Ride straight onto the spring pad"
	if z < TUBE_END:
		return "Broken tube   ·   Follow the coins up a curved side"
	if z < 113.5:
		return "Precision ring   ·   Center up and tap Space at the gold line"
	if z < FROST_END:
		return "Frost bridge   ·   Follow the coins through the narrow curves"
	if z < FERRY_END:
		return "Ice ferry   ·   Keep rolling uphill until the gate opens"
	return "Finish   ·   Ride across the checks"


func _runway() -> void:
	_road(_runway_point, -8.0, 24.0, 24, 8, true)
	for x: float in [1.0, 5.0, 9.0, 13.0, 17.0, 21.0]:
		coins.append(_runway_point.call(x, 0.0) + Vector3.UP * 0.5)


func _runway_point(x: float, across: float) -> Vector3:
	var phase: float = TAU * smoothstep(-3.5, 24.0, x)
	return Vector3(x, 0.0, 1.8 * sin(phase) + across * 4.8)


func _half_pipe() -> void:
	_road(_half_pipe_point, 24.0, 30.0, 6, 20, true)
	add_spinner(30, 37, 0, -0.48, Color("78ffff"))
	spinner.add_to_group(&"ice")
	clad_spinner(7, Color("4d93c8"), Color("ceffff"), true)
	_road(_half_pipe_point, 37.0, TURN_START, 8, 20, true)
	for x: float in [26.0, 29.0, 33.0, 37.0, 41.0, 44.0]:
		var across: float = 0.34 * sin((x - 25.0) * 0.26)
		if x >= 30 and x <= 37:
			coins.append(Vector3(x, 0.5, 0))
		else:
			coins.append(_half_pipe_point.call(x, across) + Vector3.UP * 0.5)


func _half_pipe_point(x: float, across: float) -> Vector3:
	var shell: float = smoothstep(24.0, 30.0, x) * (1.0 - smoothstep(39.0, TURN_START, x))
	var rise: float = 2.5 * pow(absf(across), 2.8) * shell
	return Vector3(x, rise, across * lerpf(4.8, 5.5, smoothstep(24.0, TURN_START, x)))


func _drift_turn() -> void:
	_road(_turn_point, 0.0, 1.0, 24, 10, true)
	for i: int in 4:
		var at: Vector3 = _turn_point.call((i + 1) * 0.18, 0.56 if i % 2 == 0 else 0.8)
		var body: StaticBody3D = disc(at + Vector3.UP * 1.16, 0.64, RED, 0.0, 1.45)
		body.add_to_group(&"ice_bumper")
		disc(at + Vector3.UP * 1.22, 0.66, GOLD, 0.0, 0.15).collision_layer = 0
		disc(at + Vector3.UP * 1.26, 0.29, CREAM, 0.0, 0.055).collision_layer = 0
	for arc: float in [0.12, 0.28, 0.45, 0.62, 0.79, 0.95]:
		coins.append(_turn_point.call(arc, -0.12) + Vector3.UP * 0.5)


func _turn_point(t: float, across: float) -> Vector3:
	var angle: float = t * PI / 2.0
	var radial: Vector3 = Vector3(sin(angle), 0.0, -cos(angle))
	var bank: float = -0.95 * across * sin(t * PI)
	return Vector3(TURN_START, bank, TURN_RADIUS) + radial * (TURN_RADIUS - 5.5 * across)


func _bounce_off_pillars(rider: Rider) -> void:
	if _bounce_lock > 0.0 or rider.is_crashing():
		return
	for i: int in rider.get_slide_collision_count():
		var contact: KinematicCollision3D = rider.get_slide_collision(i)
		var obstacle: Node = contact.get_collider() as Node
		if obstacle == null or not obstacle.is_in_group(&"ice_bumper"):
			continue
		var normal: Vector3 = contact.get_normal()
		normal.y = 0.0
		normal = normal.normalized()
		if normal.is_zero_approx():
			continue
		var inbound: Vector3 = Vector3(_incoming.x, 0.0, _incoming.z)
		var push: Vector3 = inbound.slide(normal) * 0.75
		push += normal * clampf(-inbound.dot(normal) * 0.85, 3.3, 8.2)
		rider.velocity = push + Vector3.UP * 1.35
		_bounce_lock = 0.24
		return


func _slalom() -> void:
	_road(_chute_point, CHUTE_START, BRIDGE_START, 18, 8, true)
	for i: int in 3:
		var z: float = 17.6 + 6.55 * i
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var center: Vector3 = _chute_point.call(z, side * 0.43)
		var wall: StaticBody3D = solid(center + Vector3.UP * 0.55)
		var width: float = _chute_point.call(z, 1.0).x - CHUTE_X
		block(wall, Vector3.ZERO, Vector3(width * 1.14, 1.4, 0.5), DEEP_ICE)
		mark(wall, Vector3.UP * 0.7, Vector3(width * 1.17, 0.13, 0.56), LIP)
		mark(wall, Vector3(-side * width * 0.56, 0, -0.26), Vector3(0.17, 1.13, 0.04), GOLD)
		coins.append(_chute_point.call(z - 1.6, -side * 0.38) + Vector3.UP * 0.5)
		coins.append(_chute_point.call(z + 0.6, -side * 0.38) + Vector3.UP * 0.5)


func _chute_point(z: float, across: float) -> Vector3:
	var y: float = LOWER_FLOOR * smoothstep(CHUTE_START, BRIDGE_START, z)
	var width: float = lerpf(5.5, 2.9, smoothstep(33.0, BRIDGE_START, z))
	return Vector3(CHUTE_X + width * across, y, z)


func _wind_bridge() -> void:
	_road(_bridge_point, BRIDGE_START, BRIDGE_END, 8, 4)
	for i: int in FAN_STATIONS.size():
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var at: Vector3 = Vector3(CHUTE_X + side * 3.55, LOWER_FLOOR + 1.7, FAN_STATIONS[i])
		_fan(at, side)
		coins.append(Vector3(CHUTE_X, LOWER_FLOOR + 0.5, FAN_STATIONS[i] + 1.0))
	for z: float in [40.0, 45.0, 50.0, 55.0]:
		mark(self, Vector3(CHUTE_X, LOWER_FLOOR + 0.023, z), Vector3(0.14, 0.028, 0.9), CREAM)


func _bridge_point(z: float, across: float) -> Vector3:
	return Vector3(CHUTE_X + across * 2.9, LOWER_FLOOR, z)


func _fan(at: Vector3, side: float) -> void:
	var frame: Node3D = Node3D.new()
	frame.position = at
	add_child(frame)
	mark(frame, Vector3(0.0, -1.62, 0.0), Vector3(1.8, 0.26, 3.1), NAVY)
	mark(frame, Vector3(0.0, -0.92, 0.0), Vector3(0.48, 1.55, 0.65), DEEP_ICE)
	for i: int in 2:
		var cage: TorusMesh = TorusMesh.new()
		cage.inner_radius = 1.17
		cage.outer_radius = 1.37
		cage.material = paint(LIP if i == 1 else NAVY)
		var hoop: MeshInstance3D = MeshInstance3D.new()
		hoop.mesh = cage
		hoop.rotation.z = PI / 2.0
		hoop.position.x = -side * i * 0.46
		frame.add_child(hoop)
	var blades: Node3D = Node3D.new()
	blades.position.x = -0.23 * side
	frame.add_child(blades)
	_fans.append(blades)
	for i: int in 5:
		var angle: float = i * TAU / 5.0
		var blade: Vector3 = Vector3.UP.rotated(Vector3.RIGHT, angle) * 0.64
		mark(blades, blade, Vector3(0.12, 0.92, 0.3), ICE).rotation.x = angle + 0.22
	mark(blades, Vector3.ZERO, Vector3(0.28, 0.37, 0.37), GOLD)
	var gust: CPUParticles3D = CPUParticles3D.new()
	gust.amount = 18
	gust.lifetime = 0.7
	gust.position = at + Vector3(-side * 0.5, -0.48, 0.0)
	gust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	gust.emission_box_extents = Vector3(0.0, 0.53, 0.97)
	gust.gravity = Vector3.ZERO
	gust.direction = Vector3(-side, 0.0, 0.0)
	gust.spread = 4.0
	gust.initial_velocity_min = 6.0
	gust.initial_velocity_max = 8.0
	var streak: BoxMesh = BoxMesh.new()
	streak.size = Vector3(0.76, 0.032, 0.032)
	streak.material = paint(ICE)
	gust.mesh = streak
	add_child(gust)
	_gusts.append(gust)


func _gust_strength(i: int) -> float:
	return lerpf(0.24, 1.0, smoothstep(-0.4, 0.75, sin(_time * 2.5 - i * 1.6)))


func _jump_gap() -> void:
	_road(_launch_point, BRIDGE_END, GAP_START, 8, 4, true)
	_road(_landing_point, GAP_END, TUBE_START, 8, 6, true)
	var pad: Vector3 = Vector3(CHUTE_X, LOWER_FLOOR + 0.026, (PAD_START + GAP_START) * 0.5)
	mark(self, pad, Vector3(5.8, 0.04, GAP_START - PAD_START), DEEP_ICE)
	for i: int in 2:
		var arrow: Vector3 = pad + Vector3(0.0, 0.04, i * 0.92 - 0.47)
		for side: float in [-1.0, 1.0]:
			var arm: Vector3 = arrow + Vector3(side * 0.6, 0.0, 0.0)
			mark(self, arm, Vector3(1.35, 0.035, 0.15), GOLD).rotation.y = side * 0.47
	for z: float in [58.5, 71.0, 74.0]:
		coins.append(Vector3(CHUTE_X, LOWER_FLOOR + 0.5, z))


func _launch_point(z: float, across: float) -> Vector3:
	var width: float = lerpf(2.9, 4.05, smoothstep(BRIDGE_END, PAD_START, z))
	return Vector3(CHUTE_X + across * width, LOWER_FLOOR, z)


func _landing_point(z: float, across: float) -> Vector3:
	return Vector3(CHUTE_X + across * 4.85, SUMMIT if z >= FERRY_END else LOWER_FLOOR, z)


func _broken_tube() -> void:
	_tube_skin(TUBE_START, 83.0, -TUBE_ARC, TUBE_ARC)
	_tube_skin(89.0, 91.0, -TUBE_ARC, TUBE_ARC)
	_tube_skin(97.0, TUBE_END, -TUBE_ARC, TUBE_ARC)
	for start: float in [83.0, 91.0]:
		_tube_skin(start, start + 6.0, -TUBE_ARC, -HOLE_ARC)
		_tube_skin(start, start + 6.0, HOLE_ARC, TUBE_ARC)
		for side: float in [-1.0, 1.0]:
			_trim(
				_tube_point.call(start, side * (HOLE_ARC + 1.0)),
				_tube_point.call(start + 6.0, side * (HOLE_ARC + 1.0)),
				0.18,
				GOLD
			)
	for z: float in [TUBE_START, 83.0, 89.0, 91.0, 97.0, TUBE_END - 0.22]:
		for i: int in 24:
			var a: float = lerpf(-TUBE_ARC, TUBE_ARC, i / 24.0)
			var b: float = lerpf(-TUBE_ARC, TUBE_ARC, (i + 1) / 24.0)
			_trim(_tube_point.call(z, a), _tube_point.call(z, b), 0.16, LIP)
	for side: float in [-1.0, 1.0]:
		for z: float in [80.5, 84.5, 88.1, 92.5, 96.1, 99.0]:
			coins.append(_tube_point.call(z, side * 35.0) + Vector3.UP * 0.5)
	_road(_precision_approach, TUBE_END, 110.5, 9, 6, true)
	add_precision_ring(Vector3(CHUTE_X, LOWER_FLOOR, 112), true)
	_road(_frost_bridge_point, 113.5, FROST_START, 6, 6, true)


func _precision_approach(z: float, across: float) -> Vector3:
	var width := lerpf(4.85, 2.0, smoothstep(TUBE_END, 110.5, z))
	return Vector3(CHUTE_X + width * across, LOWER_FLOOR, z)


func _frost_bridge() -> void:
	_road(_frost_bridge_point, FROST_START, FROST_END, 24, 6)
	for z: float in [121.5, 125.0, 129.0, 133.0, 136.5]:
		coins.append(_frost_bridge_point(z, 0.0) + Vector3.UP * 0.5)
		for side: float in [-1.0, 1.0]:
			var foot: Vector3 = _frost_bridge_point(z, side)
			mark(self, foot + Vector3.UP * 0.13, Vector3(0.18, 0.35, 0.18), DEEP_ICE)
			mark(self, foot + Vector3.UP * 0.33, Vector3(0.21, 0.10, 0.21), CREAM)


func _frost_bridge_point(z: float, across: float) -> Vector3:
	var t: float = smoothstep(FROST_START, FROST_END, z)
	var rise: float = 0.52 * sin(PI * t)
	var turn: float = 1.75 * sin(TAU * t)
	var width: float = lerpf(4.85, 1.65, smoothstep(113.5, FROST_START, z))
	return Vector3(CHUTE_X + turn + across * width, LOWER_FLOOR + rise, z)


func _ice_ferry() -> void:
	_road(_ferry_dock_point, FROST_END, FERRY_START, 5, 6, true)
	_road(_landing_point, FERRY_END, 174.0, 6, 6, true)
	for z: float in [142.5, 165.0, 168.0]:
		coins.append(_landing_point(z, 0) + Vector3.UP * 0.5)
	for z: float in [FERRY_START - 0.32, FERRY_END + 0.32]:
		var y := _landing_point(z, 0).y
		mark(self, Vector3(CHUTE_X, y + 0.024, z), Vector3(FERRY_WIDTH, 0.027, 0.21), GOLD)
		for x: float in [-2.15, 2.15]:
			var at: Vector3 = Vector3(CHUTE_X + x, y + 0.65, z)
			mark(self, at, Vector3(0.32, 1.35, 0.32), NAVY)
			mark(self, at + Vector3.UP * 0.65, Vector3(0.4, 0.13, 0.4), GOLD)
	_ferry = solid(Vector3(CHUTE_X, LOWER_FLOOR, FERRY_START + FERRY_LENGTH * 0.5), true)
	_ferry.add_to_group(&"ice")
	var length := FERRY_LENGTH / cos(atan(FERRY_GRADE))
	block(_ferry, Vector3.DOWN * 0.21, Vector3(FERRY_WIDTH, 0.42, length), DEEP_ICE)
	var bed: MeshInstance3D = mark(
		_ferry, Vector3.UP * 0.012, Vector3(FERRY_WIDTH - 0.09, 0.02, length - 0.06), ICE
	)
	bed.material_override = _snow
	for side: float in [-1.0, 1.0]:
		block(
			_ferry,
			Vector3(side * (FERRY_WIDTH / 2 - 0.07), 0.24, 0.0),
			Vector3(0.13, 0.52, length),
			RAIL
		)
		mark(
			_ferry,
			Vector3(side * (FERRY_WIDTH / 2 - 0.07), 0.53, 0.0),
			Vector3(0.18, 0.14, length),
			LIP
		)
	_ferry_gate = CollisionShape3D.new()
	var barrier: BoxShape3D = BoxShape3D.new()
	barrier.size = Vector3(FERRY_WIDTH - 0.29, 0.78, 0.21)
	_ferry_gate.shape = barrier
	_ferry.add_child(_ferry_gate)
	_ferry_gate.position.z = length * 0.5 - 0.15
	_ferry_gate_mesh = mark(_ferry, _ferry_gate.position, barrier.size, DEEP_ICE)
	mark(_ferry_gate_mesh, Vector3.UP * 0.34, Vector3(FERRY_WIDTH - 0.25, 0.12, 0.27), GOLD)
	_place_ferry()
	finish = Vector3(CHUTE_X, SUMMIT, 169.0)


func _ferry_dock_point(z: float, across: float) -> Vector3:
	var width: float = lerpf(1.65, 4.85, smoothstep(FROST_END, FERRY_START - 1.5, z))
	return Vector3(CHUTE_X + across * width, LOWER_FLOOR, z)


func _update_ferry(pos: Vector3, grounded: bool, delta: float) -> void:
	var aboard: bool = (
		grounded
		and pos.z >= FERRY_START + 0.65
		and pos.z <= FERRY_START + FERRY_LENGTH
		and absf(pos.x - CHUTE_X) < FERRY_WIDTH / 2 - 0.1
	)
	if _ferry_time < FERRY_PAUSE and not aboard:
		_ferry_time = -1.0
		return
	if _ferry_time < 0.0:
		_ferry_time = 0.0
	_ferry_time = minf(_ferry_time + delta, FERRY_PAUSE + FERRY_TRAVEL + 0.35)
	_place_ferry()


func _place_ferry() -> void:
	var travel: float = smoothstep(FERRY_PAUSE, FERRY_PAUSE + FERRY_TRAVEL, _ferry_time)
	var pocket: float = FERRY_LENGTH * 0.5
	var z := lerpf(FERRY_START + pocket, FERRY_END - pocket, travel)
	var y := LOWER_FLOOR + (z - FERRY_START) * FERRY_GRADE
	_ferry.transform = Transform3D(Basis(Vector3.RIGHT, -atan(FERRY_GRADE)), Vector3(CHUTE_X, y, z))
	var open: float = smoothstep(
		FERRY_PAUSE + FERRY_TRAVEL - 0.05, FERRY_PAUSE + FERRY_TRAVEL + 0.35, _ferry_time
	)
	_ferry_gate.position.y = lerpf(0.39, -0.45, open)
	_ferry_gate_mesh.position.y = _ferry_gate.position.y


func _tube_point(z: float, degrees: float, radius: float = TUBE_RADIUS) -> Vector3:
	var angle: float = deg_to_rad(degrees)
	return Vector3(
		CHUTE_X + radius * sin(angle), LOWER_FLOOR + TUBE_RADIUS - radius * cos(angle), z
	)


func _tube_skin(start: float, end: float, left: float, right: float) -> void:
	var sample: Callable = func(z: float, across: float) -> Vector3:
		return _tube_point(z, lerpf(right, left, (across + 1.0) * 0.5))
	var slices: int = roundi((right - left) / 6.0)
	_skin(sample, start, end, 1, slices)
	var outside: Callable = func(z: float, across: float) -> Vector3:
		return _tube_point(z, lerpf(left, right, (across + 1.0) * 0.5), TUBE_RADIUS + 0.19)
	var shell: MeshInstance3D = MeshInstance3D.new()
	shell.mesh = _surface_mesh(outside, start, end, 1, slices, paint(DEEP_ICE))
	add_child(shell)
	for angle: float in [left, right]:
		if absf(angle) >= TUBE_ARC:
			_trim(_tube_point.call(start, angle), _tube_point.call(end, angle), 0.13, DEEP_ICE)


func _road(
	sample: Callable, start: float, end: float, rows: int, columns: int, fenced: bool = false
) -> void:
	var forward: Vector3 = sample.call(end, 0.0) - sample.call(start, 0.0)
	var across: Vector3 = sample.call(start, 1.0) - sample.call(start, -1.0)
	var winding: float = -1.0 if forward.cross(across).y > 0 else 1.0
	var skin_sample: Callable = func(distance: float, lateral: float) -> Vector3:
		return sample.call(distance, lateral * winding)
	_skin(skin_sample, start, end, rows, columns)
	var fence: StaticBody3D = solid(Vector3.ZERO) if fenced else null
	for side: float in [-1.0, 1.0]:
		for i: int in rows:
			var a: Vector3 = sample.call(lerpf(start, end, i / float(rows)), side)
			var b: Vector3 = sample.call(lerpf(start, end, (i + 1) / float(rows)), side)
			_trim(a + Vector3.DOWN * 0.13, b + Vector3.DOWN * 0.13, 0.055, DEEP_ICE, 0.3)
			_trim(a, b, 0.13, LIP)
			if fence != null:
				_rail(fence, a, b, i % maxi(1, roundi(2.2 * rows / maxf(1.0, end - start))) == 0)


func _rail(body: StaticBody3D, a: Vector3, b: Vector3, post: bool) -> void:
	var length: float = a.distance_to(b)
	var angle: float = atan2(a.z - b.z, b.x - a.x)
	var at: Vector3 = (a + b) * 0.5
	for height: float in [0.28, 0.75]:
		_trim(a + Vector3.UP * height, b + Vector3.UP * height, 0.11, RAIL, 0.12)
	var hit: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(length + 0.09, 0.83 + absf(a.y - b.y), 0.15)
	hit.shape = shape
	hit.position = at + Vector3.UP * 0.4
	hit.rotation.y = angle
	body.add_child(hit)
	if post:
		mark(body, a + Vector3.UP * 0.44, Vector3(0.2, 0.89, 0.2), DEEP_ICE)
		mark(body, a + Vector3.UP * 0.9, Vector3(0.22, 0.07, 0.22), LIP)


func _trim(a: Vector3, b: Vector3, width: float, color: Color, height: float = 0.035) -> void:
	var direction: Vector3 = (b - a).normalized()
	var up: Vector3 = Vector3.BACK if absf(direction.y) > 0.95 else Vector3.UP
	var across: Vector3 = direction.cross(up).normalized()
	var piece: MeshInstance3D = mark(
		self,
		(a + b) * 0.5 + Vector3.UP * 0.014,
		Vector3(a.distance_to(b) + 0.025, height, width),
		color
	)
	piece.basis = Basis(direction, across.cross(direction), across)


func _skin(sample: Callable, start: float, end: float, rows: int, columns: int) -> void:
	var surface: ArrayMesh = _surface_mesh(sample, start, end, rows, columns, _snow)
	var body: StaticBody3D = solid(Vector3.ZERO)
	body.add_to_group(&"ice")
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = surface.create_trimesh_shape()
	body.add_child(collision)
	var display: MeshInstance3D = MeshInstance3D.new()
	display.mesh = surface
	body.add_child(display)


func _surface_mesh(
	sample: Callable, start: float, end: float, rows: int, columns: int, material: Material
) -> ArrayMesh:
	var mesh: SurfaceTool = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(material)
	for i: int in rows:
		var from: float = lerpf(start, end, i / float(rows))
		var to: float = lerpf(start, end, (i + 1) / float(rows))
		for j: int in columns:
			var left: float = lerpf(-1.0, 1.0, j / float(columns))
			var right: float = lerpf(-1.0, 1.0, (j + 1) / float(columns))
			var a: Vector3 = sample.call(from, left)
			var b: Vector3 = sample.call(to, left)
			var c: Vector3 = sample.call(to, right)
			var d: Vector3 = sample.call(from, right)
			for vertex: Vector3 in [a, b, c, a, c, d]:
				mesh.add_vertex(vertex)
	mesh.index()
	mesh.generate_normals()
	return mesh.commit()
