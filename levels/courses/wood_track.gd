extends "res://levels/courses/course_track.gd"

signal hammer_swept(head: Vector3, direction: float)

const BARK := Color("603a25")
const CUT_WOOD := Color("d4a474")
const HEARTWOOD := Color("ab744c")
const BRONZE := Color("95633c")
const FOREST := Color("205459")
const HAMMER_RED := Color("a64a37")

const PLANK_Y: float = -0.95
const BRIDGE_Y: float = -1.41
const BARREL_IN: float = 57.2
const BARREL_OUT: float = 69.3
const SEESAW_CENTER: float = 29.3
const SEESAW_HALF_LENGTH: float = 5.3
const JUMP_EDGE: float = 110.2
const RING_X: float = 112.18
const LANDING_X: float = 114.2
const SLALOM_IN: float = 119.7
const SLALOM_OUT: float = 147.4
const FINISH_X: float = 168.4
const HINTS: Dictionary[float, String] = {
	13.0: "Wood   ·   Steer down the ramp toward the narrow plank",
	24.0: "Narrow plank   ·   Hold the center",
	34.6: "Seesaw   ·   Roll across the pivot as the plank tips",
	BARREL_IN: "Hammer bridge   ·   Weave past the swinging heads",
	BARREL_OUT: "Rolling barrel   ·   Steer against the roll",
	87.3: "Stumps   ·   Tap and release Space at the edges",
	102.3: "Turntables   ·   Steer against each platform's spin",
	LANDING_X: "Ring jump   ·   Tap and release Space at the gold line",
	SLALOM_OUT: "Slalom tube   ·   Follow the coins around the baffles",
	160.0: "Precision ring   ·   Tap Space at the gold line",
}

var _wood: Material
var _approach: StaticBody3D
var _exit: StaticBody3D
var _seesaw: StaticBody3D
var _hammers: Array[StaticBody3D] = []
var _elapsed: float = 0.0


func build(wood: Material) -> void:
	name = "WoodTrack"
	_wood = wood
	_opening()
	_balance_plank()
	_hammer_bridge()
	_barrel()
	_stumps()
	_turntables()
	_ring_jump()
	_slalom_tube()
	_finish_runway()
	reset_run()


func reset_run() -> void:
	super.reset_run()
	_elapsed = 0.0
	_swing_hammers(0)
	_seesaw.rotation.z = 0.0
	for motion: Callable in motions:
		motion.call(_elapsed)


func tick(rider: Rider, delta: float) -> void:
	# Slide contacts survive reset_at() until the next move_and_slide().
	var fresh := is_zero_approx(_elapsed)
	super.tick(rider, delta)
	_elapsed += delta
	_swing_hammers(delta)
	for motion: Callable in motions:
		motion.call(_elapsed)

	var tilt: float = 0.0
	for index: int in rider.get_slide_collision_count():
		var contact: KinematicCollision3D = rider.get_slide_collision(index)
		var body: StaticBody3D = contact.get_collider() as StaticBody3D
		if body == _seesaw and rider.is_on_floor():
			var offset: float = to_local(rider.global_position).x - SEESAW_CENTER
			tilt = -0.08 * clampf(offset / SEESAW_HALF_LENGTH, -1.0, 1.0)
		elif not fresh and (body == _approach or body == _exit):
			_check_barrel_edge(rider, body)
		elif _hammers.has(body):
			rider.bonk(body, 1.25, false)
	_seesaw.rotation.z = move_toward(_seesaw.rotation.z, tilt, 0.16 * delta)


func _check_barrel_edge(rider: Rider, body: StaticBody3D) -> void:
	var pos := to_local(rider.global_position)
	if pos.x < BARREL_IN - 4.0 or pos.x > 72.8 or rider.is_crashing():
		return
	var half_width := 4.7 if body == _approach else 2.3
	if absf(pos.z) + rider.capsule_radius() >= half_width:
		spinner.launch(rider)


func hint(pos: Vector3) -> String:
	for end: float in HINTS:
		if pos.x < end:
			return HINTS[end]
	return "Finish straight   ·   Hold Shift to sprint under the arch"


func _opening() -> void:
	var start: StaticBody3D = _deck(-8.0, 1.0, 9.2, 0.0)
	_guardrails(start, 9.0, 9.2)

	var run: float = 12.0
	var rise: float = PLANK_Y
	var length: float = Vector2(run, rise).length()
	var slope: StaticBody3D = _deck(7.0 - length / 2, 7.0 + length / 2, 9.2, rise / 2)
	slope.rotation.z = atan2(rise, run)
	_guardrails(slope, length, 9.2)
	var plank: StaticBody3D = _deck(13.0, 24.08, 2.55, PLANK_Y)
	_edge_lines(plank, 11.08, 2.55)
	_chevrons(slope, 3)
	for x: float in [0.0, 4.0, 8.0, 12.0]:
		coins.append(Vector3(x, 0.5 + maxf(0.0, x - 1.0) * rise / run, 0))
	_coin_line([15.0, 19.0, 22.0], PLANK_Y)


func _balance_plank() -> void:
	_seesaw = _deck(24.0, 34.6, 3.35, PLANK_Y - 0.015, true, 0.28)
	_seesaw.name = "Seesaw"
	_edge_lines(_seesaw, 10.6, 3.35)
	mark(_seesaw, Vector3(0, 0.022, 0), Vector3(0.35, 0.03, 3.28), BRONZE)
	for side: float in [-1.0, 1.0]:
		mark(
			self,
			Vector3(SEESAW_CENTER, PLANK_Y - 0.45, side * 1.8),
			Vector3(0.44, 0.86, 0.31),
			FOREST
		)
		mark(
			self, Vector3(SEESAW_CENTER, PLANK_Y - 0.3, side * 1.8), Vector3(0.24, 0.24, 0.42), GOLD
		)
	mark(self, Vector3(SEESAW_CENTER, PLANK_Y - 0.87, 0), Vector3(1.18, 0.35, 3.9), BARK)
	_coin_line([26.0, 29.3, 32.0], PLANK_Y)


func _hammer_bridge() -> void:
	_approach = _deck(34.52, BARREL_IN + 0.08, 9.4, BRIDGE_Y)
	_edge_lines(_approach, BARREL_IN + 0.08 - 34.52, 9.4)
	for index: int in 3:
		var x: float = 39.0 + index * 7.0
		var side: float = -1.0 if index % 2 == 0 else 1.0
		_make_hammer(x, side)
		coins.append(Vector3(x - 2.4, BRIDGE_Y + 0.5, -side * 0.9))
		coins.append(Vector3(x, BRIDGE_Y + 0.5, -side * 2.35))
		for z: float in [-3.9, 0.0, 3.9]:
			mark(self, Vector3(x, BRIDGE_Y + 0.018, z), Vector3(0.43, 0.024, 0.87), HAMMER_RED)
	_coin_line([56.0], BRIDGE_Y)


func _make_hammer(x: float, side: float) -> void:
	var frame: StaticBody3D = solid(Vector3(x, BRIDGE_Y, 0))
	frame.name = "HammerFrame"
	for z: float in [-4.5, 4.5]:
		_timber_block(frame, Vector3(0, 2.24, z), Vector3(0.42, 4.48, 0.42))
		mark(frame, Vector3(0, 0.88, z), Vector3(0.48, 0.32, 0.48), BRONZE)
	mark(frame, Vector3(0, 4.38, 0), Vector3(0.52, 0.46, 9.45), FOREST)

	var hammer: StaticBody3D = solid(Vector3(x, BRIDGE_Y + 4.35, side * 1.44), true)
	hammer.name = "SwingingHammer"
	mark(hammer, Vector3.ZERO, Vector3(0.67, 0.68, 0.66), BRONZE)
	mark(hammer, Vector3(0, -1.7, 0), Vector3(0.23, 3.4, 0.26), BARK)
	block(hammer, Vector3(0, -3.42, 0), Vector3(1.1, 1.12, 1.48), HAMMER_RED)
	for z: float in [-0.64, 0.64]:
		mark(hammer, Vector3(0, -3.42, z), Vector3(1.17, 1.18, 0.2), GOLD)
	_hammers.append(hammer)


func _swing_hammers(delta: float) -> void:
	for index: int in _hammers.size():
		var hammer := _hammers[index]
		var phase := _elapsed * 1.96 + index * 1.75
		var previous := 0.53 * sin(phase - delta * 1.96)
		var angle := 0.53 * sin(phase)
		hammer.rotation.x = angle
		# Lead the bottom of the swing by the 190 ms attack of the whoosh.
		if absf(previous) >= 0.19 and absf(angle) < 0.19:
			hammer_swept.emit(hammer.to_global(Vector3(0, -3.42, 0)), signf(angle))


func _barrel() -> void:
	var radius := Spinner.RADIUS
	var thickness := Spinner.THICKNESS
	var length := BARREL_OUT - BARREL_IN
	add_spinner(BARREL_IN, BARREL_OUT, BRIDGE_Y, 0.48, Color("ffda43"))
	var barrel := spinner.rotor
	barrel.name = "RollingBarrel"
	var stave_width: float = 2.0 * (radius + thickness) * tan(PI / 24.0)
	for i: int in 24:
		var angle: float = i * TAU / 24
		var at: Vector3 = Vector3.DOWN.rotated(Vector3.RIGHT, angle) * (radius + thickness / 2)
		var stave: Vector3 = Vector3(length, thickness, stave_width)
		var plank := mark(barrel, at, stave, BARK)
		plank.rotation.x = angle
		plank.material_override = _wood
		var seam: Vector3 = at + Vector3.BACK.rotated(Vector3.RIGHT, angle) * stave_width * 0.41
		seam += Vector3.UP.rotated(Vector3.RIGHT, angle) * (thickness / 2 + 0.004)
		mark(barrel, seam, Vector3(length - 0.12, 0.012, 0.026), BARK).rotation.x = angle
		if i % 4 == 0:
			var inner: Vector3 = (
				at + Vector3.UP.rotated(Vector3.RIGHT, angle) * (thickness / 2 + 0.016)
			)
			for x: float in [-3.9, -1.95, 0.0, 1.95, 3.9]:
				var brace: MeshInstance3D = mark(
					barrel, inner + Vector3.RIGHT * x, Vector3(0.47, 0.022, 0.26), GOLD
				)
				brace.rotation.x = angle
	for x: float in [-length / 2 + 0.11, -length / 4, length / 4, length / 2 - 0.11]:
		_ring_trim(barrel, Vector3(x, 0, 0), radius + thickness, 0.23, BRONZE).rotation.z = PI / 2
	_coin_line([58.2, 60.55, 63.0, 65.45, 68.1], BRIDGE_Y)
	_exit = _deck(BARREL_OUT - 0.09, 72.32, 4.6, BRIDGE_Y)
	_edge_lines(_exit, 3.11, 4.6)
	stripe(71.92, 4.5, BRIDGE_Y)


func _stumps() -> void:
	for index: int in 3:
		var x: float = 74.65 + index * 4.95
		var offset: float = -0.56 if index % 2 == 0 else 0.58
		var stump: StaticBody3D = disc(Vector3(x, BRIDGE_Y, offset), 2.24, BARK, 0.0, 0.63)
		stump.name = "Stump"
		_wood_disc_face(stump, 2.18, CUT_WOOD)
		for i: int in 5:
			var radius: float = 0.28 + i * 0.35
			var tint: Color = HEARTWOOD if i % 2 == 0 else BRONZE
			_ring_trim(stump, Vector3(0.07, 0.022, 0.07), radius, 0.032, tint)
		var toe: Vector3 = Vector3(1.58, 0.026, -offset * 0.55)
		mark(stump, toe, Vector3(0.15, 0.025, 1.38), GOLD)
		coins.append(Vector3(x + 0.65, BRIDGE_Y + 0.5, offset))
	var exit: StaticBody3D = _deck(86.81, 87.42, 3.12, BRIDGE_Y)
	_edge_lines(exit, 0.61, 3.12)


func _turntables() -> void:
	for index: int in 2:
		var x: float = 91.02 + index * 7.49
		var spin: float = 0.66 if index == 0 else -0.66
		var turntable: StaticBody3D = disc(Vector3(x, BRIDGE_Y, 0), 3.72, FOREST, spin, 0.53)
		turntable.name = "Turntable"
		_wood_disc_face(turntable, 3.64, HEARTWOOD, _wood)
		_ring_trim(turntable, Vector3(0, 0.02, 0), 3.56, 0.075, GOLD)
		coins.append(Vector3(x - 1.55, BRIDGE_Y + 0.5, 0.0))
		coins.append(Vector3(x + 1.55, BRIDGE_Y + 0.5, 0.0))


func _ring_jump() -> void:
	var approach: StaticBody3D = _deck(102.15, 103.7, 6.2, BRIDGE_Y)
	_edge_lines(approach, 1.55, 6.2)
	var run: float = JUMP_EDGE - 103.7
	var rise: float = 0.27
	var length: float = Vector2(run, rise).length()
	var ramp: StaticBody3D = _deck(
		(JUMP_EDGE + 103.7 - length) / 2,
		(JUMP_EDGE + 103.7 + length) / 2,
		4.35,
		BRIDGE_Y + rise / 2
	)
	ramp.name = "RingRamp"
	ramp.rotation.z = atan2(rise, run)
	_edge_lines(ramp, length, 4.35)
	_chevrons(ramp, 2)
	mark(ramp, Vector3(length / 2 - 0.38, 0.019, 0), Vector3(0.23, 0.025, 4.12), GOLD)

	var hoop: StaticBody3D = solid(Vector3(RING_X, BRIDGE_Y + 2.25, 0))
	hoop.name = "JumpRing"
	hoop.add_to_group(&"tube_rim")
	var radius: float = 1.66
	var depth: float = 0.38
	for i: int in 28:
		var angle: float = i * TAU / 28.0
		var at: Vector3 = Vector3.DOWN.rotated(Vector3.RIGHT, angle) * (radius + 0.17)
		var width: float = 2.0 * (radius + 0.34) * tan(PI / 28.0)
		_timber_block(hoop, at, Vector3(depth, 0.34, width), angle)
	for face: float in [-1.0, 1.0]:
		_ring_trim(hoop, Vector3(face * depth / 2, 0, 0), radius + 0.09, 0.12, GOLD).rotation.z = (
			PI / 2
		)
	for z: float in [-2.1, 2.1]:
		mark(self, Vector3(RING_X, BRIDGE_Y + 1.12, z), Vector3(4.45, 0.14, 0.16), FOREST)
		for x: float in [JUMP_EDGE - 0.04, LANDING_X + 0.14]:
			mark(self, Vector3(x, BRIDGE_Y + 0.67, z), Vector3(0.24, 1, 0.25), BARK)
	var landing: StaticBody3D = _deck(LANDING_X, SLALOM_IN, 5.6, BRIDGE_Y)
	landing.name = "RingLanding"
	_edge_lines(landing, SLALOM_IN - LANDING_X, 5.6)
	coins.append(Vector3(105.2, BRIDGE_Y + 0.58, 0))
	coins.append(Vector3(108.6, BRIDGE_Y + 0.7, 0))
	coins.append(Vector3(RING_X, BRIDGE_Y + 1.47, 0))
	_coin_line([115.8, 118.4], BRIDGE_Y)


func _slalom_tube() -> void:
	var length: float = SLALOM_OUT - SLALOM_IN
	var floor: StaticBody3D = _deck(SLALOM_IN, SLALOM_OUT, 7.5, BRIDGE_Y)
	floor.name = "SlalomTube"
	# Leave the top open so the follow camera can look down into the tube.
	var radius: float = 3.52
	var stave_width: float = 2 * (radius + 0.22) * tan(PI / 36)
	for side: float in [-1, 1]:
		for i: int in range(5, 11):
			var angle: float = side * i * TAU / 36
			var at: Vector3 = Vector3.DOWN.rotated(Vector3.RIGHT, angle) * radius
			at.y += 1.53
			_timber_block(floor, at, Vector3(length, 0.28, stave_width), angle)
			if i == 10:
				mark(floor, at, Vector3(length, 0.31, 0.21), BRONZE).rotation.x = angle
	for x: float in [SLALOM_IN + 0.22, SLALOM_OUT - 0.22]:
		var frame: Node3D = Node3D.new()
		frame.position = Vector3(x, BRIDGE_Y + 1.72, 0)
		add_child(frame)
		for i: int in range(10, 27):
			var angle: float = i * TAU / 36
			var at: Vector3 = Vector3.DOWN.rotated(Vector3.RIGHT, angle) * 3.81
			mark(frame, at, Vector3(0.42, 0.25, 0.7), FOREST).rotation.x = angle

	for index: int in 3:
		var x: float = 124.3 + index * 9.0
		var side: float = -1 if index % 2 == 0 else 1
		var baffle: StaticBody3D = solid(Vector3(x, BRIDGE_Y, side * 1.47))
		baffle.name = "SlalomBaffle"
		block(baffle, Vector3(0, 1.22, 0), Vector3(0.45, 2.44, 3.75), HAMMER_RED)
		mark(baffle, Vector3(0, 2.43, 0), Vector3(0.53, 0.16, 3.79), GOLD)
		mark(baffle, Vector3(0, 1.22, -side * 1.81), Vector3(0.55, 2.47, 0.18), GOLD)
		for z: float in [-0.8, 0.25, 1.3]:
			mark(baffle, Vector3(-0.23, 0.36, z), Vector3(0.03, 0.26, 0.38), BRONZE)
		coins.append(Vector3(x - 2.6, BRIDGE_Y + 0.5, -side * 1.2))
		coins.append(Vector3(x, BRIDGE_Y + 0.5, -side * 1.63))
		coins.append(Vector3(x + 2.55, BRIDGE_Y + 0.5, -side * 0.93))
	_coin_line([146.8], BRIDGE_Y)


func _finish_runway() -> void:
	var approach := _deck(SLALOM_OUT, 156.5, 4.0, BRIDGE_Y)
	_edge_lines(approach, 156.5 - SLALOM_OUT, 4.0)
	add_precision_ring(Vector3(158, BRIDGE_Y, 0))
	var runway: StaticBody3D = _deck(159.5, FINISH_X + 8.0, 9.2, BRIDGE_Y)
	_edge_lines(runway, FINISH_X + 8.0 - 159.5, 9.2)
	for i: float in [-4.8, -2.8, -0.8]:
		for side: float in [-1.0, 1.0]:
			mark(runway, Vector3(i, 0.014, side * 0.57), Vector3(1.52, 0.018, 0.19), GOLD).rotation.y = (
				side * 0.85
			)
	finish = Vector3(FINISH_X, BRIDGE_Y, 0)
	var arch: StaticBody3D = solid(finish)
	arch.name = "FinishArch"
	for z: float in [-4.35, 4.35]:
		_timber_block(arch, Vector3(0, 2.1, z), Vector3(0.54, 4.2, 0.54))
		mark(arch, Vector3(0, 0.28, z), Vector3(0.75, 0.56, 0.75), FOREST)
		mark(arch, Vector3(0, 3.72, z), Vector3(0.61, 0.25, 0.61), BRONZE)
	mark(arch, Vector3(0, 4.03, 0), Vector3(0.46, 0.78, 9.26), FOREST)
	mark(arch, Vector3(0, 4.45, 0), Vector3(0.6, 0.11, 9.36), GOLD)
	var sign_text: Label3D = Label3D.new()
	sign_text.position = Vector3(-0.239, 4.01, 0)
	sign_text.rotation.y = -PI / 2
	sign_text.text = "FINISH"
	sign_text.font_size = 72
	sign_text.outline_size = 0
	sign_text.modulate = CREAM
	sign_text.pixel_size = 0.007
	arch.add_child(sign_text)
	_coin_line([FINISH_X - 6.7, FINISH_X - 4.0, FINISH_X - 1.4], BRIDGE_Y)


func _coin_line(positions: Array[float], height: float) -> void:
	for x: float in positions:
		coins.append(Vector3(x, height + 0.5, 0))


func _deck(
	a: float, b: float, width: float, height: float, moving: bool = false, thickness: float = 0.44
) -> StaticBody3D:
	var body: StaticBody3D = solid(Vector3((a + b) / 2, height, 0), moving)
	_timber_block(body, Vector3.DOWN * thickness / 2, Vector3(b - a, thickness, width))
	return body


func _timber_block(parent: CollisionObject3D, at: Vector3, size: Vector3, angle: float = 0) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var hit: CollisionShape3D = CollisionShape3D.new()
	hit.shape = shape
	hit.position = at
	hit.rotation.x = angle
	parent.add_child(hit)
	var visual: MeshInstance3D = mark(parent, at, size, BARK)
	visual.rotation.x = angle
	visual.material_override = _wood


func _guardrails(body: StaticBody3D, length: float, width: float) -> void:
	for side: float in [-1.0, 1.0]:
		var z: float = side * (width / 2 - 0.21)
		_timber_block(body, Vector3(0, 0.63, z), Vector3(length, 0.26, 0.35))
		mark(body, Vector3(0, 0.78, z), Vector3(length, 0.045, 0.32), GOLD)
		for x: float in [-0.38, -0.19, 0.0, 0.19, 0.38]:
			mark(body, Vector3(x * length, 0.35, z), Vector3(0.23, 0.7, 0.25), BRONZE)


func _edge_lines(body: Node3D, length: float, width: float) -> void:
	for side: float in [-1.0, 1.0]:
		mark(body, Vector3(0, 0.012, side * (width / 2 - 0.09)), Vector3(length, 0.022, 0.12), GOLD)


func _chevrons(body: Node3D, count: int) -> void:
	for i: int in count:
		for side: float in [-1.0, 1.0]:
			var center: Vector3 = Vector3((i - (count - 1) * 0.5) * 2.1, 0.012, side * 0.55)
			mark(body, center, Vector3(1.44, 0.025, 0.16), CREAM).rotation.y = side * 0.86


func _ring_trim(
	parent: Node3D, at: Vector3, radius: float, width: float, color: Color
) -> MeshInstance3D:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = radius - width / 2
	ring.outer_radius = radius + width / 2
	ring.rings = 40
	ring.ring_segments = 8
	ring.material = paint(color)
	var trim: MeshInstance3D = MeshInstance3D.new()
	trim.mesh = ring
	trim.position = at
	parent.add_child(trim)
	return trim


func _wood_disc_face(
	parent: Node3D, radius: float, color: Color, material: Material = null
) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.028
	mesh.material = material if material else paint(color)
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	parent.add_child(visual)
