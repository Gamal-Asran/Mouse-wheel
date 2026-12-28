extends "res://levels/courses/course_track.gd"

const Speeder = preload("res://levels/ride_trial/speeder.gd")
const RADIUS := 1.88
const TRIGGER_RADIUS := RADIUS + 0.32
const SHORTCUT_LIFT := 2.0
const ROAD := Color("33567e")
const EDGE := Color("51e7d2")
const SPEED := Color("13adaf")
const TILE_START := 80.0
const TILE_LENGTH := 2.5
const DROP := 3.5

var rings: Array[Area3D] = []
var _high: Area3D
var _tiles: Array[AnimatableBody3D] = []
var _stepped: Array[float] = []
var _sweeper: AnimatableBody3D
var _shuttle: AnimatableBody3D
var _time: float
var _started: bool
var _kick: float
var _launched: bool


func build(_wood: Material) -> void:
	finish = Vector3(234, -DROP, 0)
	deck(-8, 10, 9, ROAD)
	var pad := Speeder.new()
	pad.position = Vector3(2.5, 0, 0)
	pad.rotation.y = -PI / 2
	add_child(pad)
	_ring(1, Vector3(8, 1.45, 0))
	for side: int in [-1, 1]:
		var post := solid(Vector3(8, 2.1, side * 3.2))
		block(post, Vector3.ZERO, Vector3(0.65, 4.2, 0.65), NAVY)
		for y: float in [-1.4, -0.6, 0.2, 1.0]:
			mark(post, Vector3(0, y, 0), Vector3(0.68, 0.26, 0.68), EDGE)
	mark(self, Vector3(8, 4.3, 0), Vector3(0.65, 0.22, 7), GOLD)
	_bends()
	_ring(2, Vector3(28, 1.4, 2.25))
	_ring(3, Vector3(48, 1.4, -2.25))
	_ramp(60, 65, 0, 1.2, 8, 0, SPEED)
	_ring(4, Vector3(68, 3.45, 0))
	tube(71, 80, 5.0, "open")
	for i: int in 5:
		var start := TILE_START + i * TILE_LENGTH
		var tile := deck(start, start + TILE_LENGTH - 0.03, 8, ROAD if i % 2 else BLUE, 0, true)
		tile.add_to_group(&"clock_tile")
		_tiles.append(tile)
		_stepped.append(-1)
	_ring(5, Vector3(88, 1.4, 0))
	_split()
	_chain()
	_hourglass()
	_sway_bridge()
	_ramp(201, 214, 0, -DROP, 10, 0, ROAD)
	_ring(11, Vector3(208, 1.45 - DROP * 7 / 13, 0))
	deck(214, 221, 10, ROAD, -DROP)
	deck(221, 225.5, 4, ROAD, -DROP).position.z = 2.25
	add_precision_ring(Vector3(227, -DROP, 2.25))
	deck(228.5, 243, 10, ROAD, -DROP)
	_sweeper = solid(Vector3(217, 0.43 - DROP, -1.6), true)
	block(_sweeper, Vector3.ZERO, Vector3(6.6, 0.32, 0.35), RED)
	for side: int in [-1, 1]:
		mark(_sweeper, Vector3(side * 2.95, 0, 0), Vector3(0.28, 0.36, 0.39), CREAM)
	mark(_sweeper, Vector3.ZERO, Vector3(0.72, 0.72, 0.72), GOLD)
	for ring: Area3D in rings:
		coins.append(ring.position - Vector3.UP * 0.9)
	for x: int in [4, 14, 38, 57, 76, 82, 90, 120, 138, 162, 174, 182, 195, 202, 220]:
		var y := -DROP * clampf((x - 201.0) / 13, 0, 1)
		coins.append(Vector3(x, y + 0.5, 0))


func _ramp(
	a: float, b: float, low: float, high: float, width: float, z: float, color: Color
) -> void:
	var length := Vector2(b - a, high - low).length()
	var ramp := deck(-length / 2, length / 2, width, color)
	ramp.position = Vector3((a + b) / 2, (low + high) / 2, z)
	ramp.rotation.z = atan2(high - low, b - a)


func _bends() -> void:
	# Share edge vertices across the banked ribbon so the wheel never meets a step.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edges: Array[Vector3] = []
	for i: int in 51:
		var x := 10.0 + i
		var curve := sin((x - 18) * PI / 20) * smoothstep(10, 27, x) * (1 - smoothstep(48, 60, x))
		var center := Vector3(x, 0, 1.85 * curve)
		var side := Vector3(0, -0.09 * curve, 1) * 4.6
		var pair: Array[Vector3] = [center - side, center + side]
		if i > 0:
			for v: Vector3 in [edges[0], pair[0], edges[1], edges[1], pair[0], pair[1]]:
				surface.add_vertex(v)
			for j: int in 2:
				var diff := pair[j] - edges[j]
				var rail := mark(
					self,
					(pair[j] + edges[j]) * 0.5,
					Vector3(diff.length() + 0.02, 0.07, 0.16),
					EDGE
				)
				rail.rotation.y = -atan2(diff.z, diff.x)
		edges = pair
	surface.generate_normals()
	surface.set_material(paint(ROAD))
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	add_child(mesh)
	mesh.create_trimesh_collision()


func _split() -> void:
	deck(92.5, 101, 11, ROAD)
	var low := deck(101, 116, 6.4, ROAD)
	low.position.z = 2.3
	_ramp(101, 107, 0, 2.1, 2.8, -2.4, VIOLET)
	var beam := deck(107, 111, 2.8, VIOLET, 2.1)
	beam.position.z = -2.4
	_ramp(111, 117, 2.1, 0, 2.8, -2.4, VIOLET)
	var merge := deck(116, 117, 6.4, ROAD)
	merge.position.z = 2.3
	deck(117, 129, 11, ROAD)
	_ring(6, Vector3(108, 1.4, 2.25))
	_high = _ring(6, Vector3(108, 3.5, -2.4), true)
	for x: int in [102, 105, 111, 114]:
		coins.append(Vector3(x, 0.5, 2.25))


func _chain() -> void:
	_ring(7, Vector3(128, 1.7, 0))
	deck(135, 139, 10, SPEED)
	add_spinner(139, 145, 0, 0.54, Color("ffdf58"))
	clad_spinner(6, Color("24406a"), Color("ed9c32"), false)
	deck(145, 149, 10, SPEED)
	_ring(8, Vector3(148, 1.7, 0))
	deck(157, 161, 10, ROAD)
	for x: int in [64, 127, 147]:
		var y := 1.02 if x == 64 else 0.04
		for side: int in [-1, 1]:
			var arrow := mark(self, Vector3(x, y, side * 0.58), Vector3(0.24, 0.045, 1.45), GOLD)
			arrow.rotation.y = -side * 0.56


func _hourglass() -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: int in [161, 168]:
		var start := 5.0 if x == 161 else 1.48
		var end := 1.48 if x == 161 else 5.0
		for side: int in [-1, 1]:
			var a := Vector3(x, 0, start * side)
			var b := Vector3(x + 7, 0, end * side)
			var edge := mark(self, (a + b) / 2, Vector3(a.distance_to(b), 0.055, 0.19), GOLD)
			edge.rotation.y = atan2(a.z - b.z, 7)
		var near := Vector3(x, 0, -start)
		var far := Vector3(x + 7, 0, -end)
		var near_right := Vector3(x, 0, start)
		var far_right := Vector3(x + 7, 0, end)
		for v: Vector3 in [near, far, near_right, near_right, far, far_right]:
			mesh.add_vertex(v)
	mesh.generate_normals()
	mesh.set_material(paint(VIOLET))
	var road := MeshInstance3D.new()
	road.mesh = mesh.commit()
	add_child(road)
	road.create_trimesh_collision()
	_ring(9, Vector3(168, 1.4, 0))


func _sway_bridge() -> void:
	deck(175, 181, 10, ROAD)
	_shuttle = deck(181, 195, 5.4, SPEED, 0, true)
	_shuttle.add_to_group(&"clock_bridge")
	for x: int in [-6, -3, 0, 3, 6]:
		mark(_shuttle, Vector3(x, 0.018, 0), Vector3(0.12, 0.03, 5.1), EDGE)
	_ring(10, Vector3(188, 1.4, 0))
	deck(195, 201, 10, ROAD)


func _ring(index: int, at: Vector3, alternate: bool = false) -> Area3D:
	var gate := Area3D.new()
	gate.name = "Ring%d%s" % [index, "High" if alternate else ""]
	gate.collision_layer = 0
	gate.position = at
	var hit := CollisionShape3D.new()
	var bounds := CylinderShape3D.new()
	bounds.radius = TRIGGER_RADIUS
	bounds.height = 0.42
	hit.shape = bounds
	hit.rotation.z = PI / 2
	gate.add_child(hit)
	var loop := TorusMesh.new()
	loop.inner_radius = RADIUS
	loop.outer_radius = RADIUS + 0.2
	var boost := index in [7, 8] or alternate
	var material := paint(EDGE if boost else GOLD)
	material.emission_enabled = true
	material.emission = Color("138b87") if boost else Color("cd6d04")
	loop.material = material
	var rim := MeshInstance3D.new()
	rim.mesh = loop
	rim.rotation.z = PI / 2
	gate.add_child(rim)
	add_child(gate)
	if not alternate:
		rings.append(gate)
	return gate


func reset_run() -> void:
	super.reset_run()
	_time = 0
	_kick = 0
	_started = false
	_launched = false
	for ring: Area3D in rings:
		ring.show()
	_high.show()
	_high.position.z = -2.4
	_shuttle.position.z = 0
	_sweeper.rotation.y = 0
	_stepped.fill(-1)
	for tile: AnimatableBody3D in _tiles:
		tile.position.y = 0


func _passed(gate: Area3D, prev: Vector3, pos: Vector3) -> bool:
	var x := gate.position.x
	if not gate.visible or prev.x >= x or pos.x < x:
		return false
	# Sweep the rider's center through the trigger plane, even on a long physics step.
	var center := prev.lerp(pos, inverse_lerp(prev.x, pos.x, x)) + Vector3.UP
	return center.distance_squared_to(gate.position) <= TRIGGER_RADIUS * TRIGGER_RADIUS


func crossings(prev: Vector3, pos: Vector3) -> int:
	var gained := 0
	for i: int in rings.size():
		if i > 0 and not _started:
			break
		var high := i == 5 and _passed(_high, prev, pos)
		if not high and not _passed(rings[i], prev, pos):
			continue
		_started = true
		rings[i].hide()
		if i == 5:
			_high.hide()
		if high:
			_kick = SHORTCUT_LIFT
		elif i == 6 or i == 7:
			_kick = 4.35 if i == 6 else 5.05
		gained += 1
	return gained


func tick(rider: Rider, delta: float) -> void:
	super.tick(rider, delta)
	if rider.state == Rider.State.BARREL_FLIGHT:
		return
	_time += delta
	_high.position.z = -2.4 + 0.9 * sin(_time * 2.8)
	_shuttle.position.z = 1.85 * sin(_time * 1.65)
	_sweeper.rotation.y = _time * 2.2
	var pos := to_local(rider.global_position)
	for i: int in _tiles.size():
		var tile := _tiles[i]
		if (
			_stepped[i] < 0
			and absf(pos.x - tile.position.x) < TILE_LENGTH / 2
			and rider.is_on_floor()
		):
			_stepped[i] = _time
		if _stepped[i] >= 0:
			tile.position.y = -minf(14, 14 * pow(maxf(0, _time - _stepped[i] - 0.39), 2))
	if rider.is_crashing():
		return
	if (
		not _launched
		and pos.x >= 64.5
		and pos.x < 65.3
		and rider.is_on_floor()
		and rider.drive.speed > 2
	):
		_launched = true
		_kick = 4.2
	if _kick > 0:
		var forward := clampf(rider.drive.speed + 1.6, 9.6, 11.0)
		if _kick == SHORTCUT_LIFT:
			forward = 11.0
		rider.drive.speed = forward
		rider.velocity = (
			global_basis * Vector3(forward, _kick, -pos.z if _kick == SHORTCUT_LIFT else 0.0)
		)
		rider.jump_released.emit(_kick / 7)
		_kick = 0
	for i: int in rider.get_slide_collision_count():
		if rider.get_slide_collision(i).get_collider() == _sweeper:
			rider.crash()
			return


func _final_hint(x: float) -> String:
	if x >= 134 and x < 145:
		return "Clockwork wheel   ·   Countersteer against the arrows"
	if x < 160:
		return "Mint rings launch you across the gaps"
	if x < 175:
		return "Hourglass   ·   Aim for the narrow middle"
	if x < 201:
		return "Sway bridge   ·   Steer against the motion"
	if x < 219:
		return "Stay right or jump the sweeper"
	return "Precision ring   ·   Tap Space at the stripe" if x < 228 else "Sprint to the finish"


func hint(pos: Vector3) -> String:
	if not _started:
		return (
			"Missed the start gate   ·   R retry"
			if pos.x > 8
			else "Time Rings   ·   Cross the gate to start   ·   +3 s per ring"
		)
	if pos.x < 53:
		return "Follow the banked turns"
	if pos.x < 77:
		return "Stay centered   ·   The ramp launches you"
	if pos.x < 91:
		return "Keep moving   ·   Falling tiles"
	if pos.x < 116:
		return "Left for the high shortcut   ·   Right for the wide path"
	return _final_hint(pos.x)
