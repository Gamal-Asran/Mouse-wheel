@tool
extends "res://levels/ride_trial/gym/track.gd"

const Rider = preload("res://entities/rider/rider.gd")
const TRIALS: Array[String] = [
	"Hoop Shot   ·   Ride the belt into the ring",
	"Kitchen Gauntlet   ·   Lean into the wind",
	"Spin Cycle   ·   Counter the barrel",
	"Panic Run   ·   Jump the sweeper",
	"Broken Pipe   ·   Bank before the cutout",
	"Orbit   ·   Time the ramp",
	"Iris   ·   Wait for the shutters",
	"Baffles   ·   Weave through the gaps",
	"Seesaw   ·   Cross the pivot",
	"Spring Run   ·   Stay on the rail",
	"Stepping Stones   ·   Tap to hop",
	"Friction   ·   Ice, honey, rubber",
	"Lift   ·   Ride across and up",
	"Pistons   ·   Watch the wave",
	"Pinball   ·   Dodge the bumpers",
	"Uphill   ·   Avoid the rollers",
	"Rope Bridge   ·   Follow the swing",
	"Corkscrew   ·   Bank into the curve",
]

var index: int
var rider: Rider
var elapsed: float = 0
var complete: bool = false
var _goal: Area3D
var _wind: Area3D
var _plank: RigidBody3D
var _impact_lock: float = 0


func setup(which: int, player: Rider) -> void:
	index = which
	rider = player
	deck(0, 8, 6)
	stripe(6.8, 5.7)
	match index:
		0:
			_hoop_shot()
		1:
			_kitchen()
		2:
			_spin_cycle()
		3:
			_panic()
		4:
			_broken_pipe()
		5:
			_orbit()
		6:
			_iris()
		7:
			_baffles()
		8:
			_seesaw()
		9:
			_spring()
		10:
			_stones()
		11:
			_friction()
		12:
			_lift()
		13:
			_pistons()
		14:
			_pinball()
		15:
			_rollers()
		16:
			_rope_bridge()
		17:
			_spiral()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	elapsed += delta
	_impact_lock = maxf(0, _impact_lock - delta)
	for motion: Callable in motions:
		motion.call(elapsed)
	if complete or not rider.controls_enabled or rider.is_crashing():
		return
	if elapsed > 0.12 and _goal.overlaps_body(rider) and rider.is_on_floor():
		complete = true
		rider.finish()
		return
	var pos := to_local(rider.global_position)
	if index == 2 and pos.x > 8 and pos.x < 24 and absf(pos.z) > 2.25:
		rider.crash(signf(pos.z))
		return
	if _wind and _wind.overlaps_body(rider):
		rider.velocity += global_basis.z * delta * 16.2
	if _plank:
		var offset: float = pos.x - 14
		var weight: float = -offset * 16 if absf(offset) < 6 and rider.is_on_floor() else 0
		_plank.apply_torque(global_basis.z * (weight - 90 * _plank.rotation.z))
	if index == 17 and (pos.x > 7 or pos.z < -1) and rider.is_on_floor():
		var outward := Vector3(pos.x - 8, 0, pos.z + 10).normalized()
		rider.velocity += global_basis * outward * delta * rider.velocity.length_squared() / 10
	if index == 0 and pos.x > 20 and pos.x < 38 and rider.is_on_floor():
		var downhill: float = maxf(0, -rider.get_real_velocity().y)
		rider.drive.speed = minf(
			rider.drive.boost_max_speed, rider.drive.speed + downhill * delta * 6
		)


func _finish(x: float, height: float = 0) -> void:
	deck(x, x + 11, 7, MINT, height)
	for i: int in 12:
		mark(
			self,
			Vector3(x + 3, height + 0.02, (i - 5.5) * 0.56),
			Vector3(0.62, 0.03, 0.56),
			CREAM if i % 2 else NAVY
		)
	_goal = zone(Vector3(x + 6.5, height + 0.17, 0), Vector3(7, 0.42, 7))


func _launch(body: Node3D, up: float, forward: float) -> void:
	if (
		body != rider
		or rider.is_crashing()
		or rider.velocity.dot(global_basis.x) < 0.5
		or elapsed < 0.04
	):
		return
	rider.velocity = global_basis * Vector3(forward, up, 0)
	rider.drive.speed = forward
	rider.jump_released.emit(clampf(up / 7, 0, 1))


func _ramp() -> void:
	var slope := deck(12, 16.125, 5, GOLD, 0.5)
	slope.position.x = 14
	slope.rotation.z = atan(0.25)
	zone(Vector3(15.8, 1.15, 0), Vector3(0.45, 0.5, 5)).body_entered.connect(_launch.bind(3.6, 9.5))


func _hoop_shot() -> void:
	var belt := deck(8, 12, 5, NAVY)
	belt.constant_linear_velocity = global_basis.x * 2.5
	arrows(belt, 3)
	_ramp()
	tube(19, 19.5, 2.05, "hoop", 2.85)
	zone(Vector3(19.25, 2.85, 0), Vector3(0.4, 2.6, 2.65)).body_entered.connect(_boost)
	tube(21, 39, 4, "open")
	_bumper(Vector3(32, 0.2, -0.35), 0.62)
	_finish(39)


func _boost(body: Node3D) -> void:
	if body == rider:
		rider.boost(global_basis.x, true)


func _kitchen() -> void:
	deck(8, 32, 3.3, MINT)
	_wind = zone(Vector3(17, 1.6, 0), Vector3(10, 4, 4))
	var fan := solid(Vector3(16, 1.6, -3))
	block(fan, Vector3.ZERO, Vector3(3, 3, 0.6), NAVY)
	var blades := Node3D.new()
	fan.add_child(blades)
	for i: int in 3:
		mark(blades, Vector3(0, 0, 0.38), Vector3(2.8, 0.24, 0.1), ICE).rotation.z = i * PI / 3
	motions.append(func(t: float) -> void: blades.rotation.z = t * 7)
	var air := CPUParticles3D.new()
	air.amount = 46
	air.position = Vector3(16, 1.55, -2.5)
	air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	air.emission_box_extents = Vector3(1.4, 1.25, 0)
	air.gravity = Vector3.ZERO
	air.direction = Vector3.BACK
	air.spread = 6
	air.initial_velocity_min = 5
	air.initial_velocity_max = 7
	var streak := BoxMesh.new()
	streak.size = Vector3(0.035, 0.035, 0.59)
	streak.material = paint(ICE)
	air.mesh = streak
	add_child(air)
	var pivot := solid(Vector3(22, 5.5, 0), true)
	block(pivot, Vector3.DOWN * 2, Vector3(0.18, 4, 0.18), NAVY)
	block(pivot, Vector3.DOWN * 4.6, Vector3(1.35, 1.55, 1.65), RED)
	mark(self, Vector3(22, 5.6, 0), Vector3(0.4, 0.36, 9), GOLD)
	motions.append(func(t: float) -> void: pivot.rotation.x = sin(t * 2.3) * 0.97)
	_hazard(pivot)
	_finish(32)


func _spin_cycle() -> void:
	tube(8, 24, 3.5, "barrel")
	for i: int in 3:
		disc(
			Vector3(27.65 + 7.3 * i, 0, 0), 3.7, BLUE if i % 2 else VIOLET, 0.72 if i % 2 else -0.72
		)
	_finish(46)


func _panic() -> void:
	for i: int in 7:
		_tile(8 + i * 2.5, i)
	disc(Vector3(31, 0, 0), 5.6, VIOLET)
	var bar := solid(Vector3(31, 0.46, 0), true)
	block(bar, Vector3.ZERO, Vector3(10.9, 0.34, 0.36), RED)
	motions.append(func(t: float) -> void: bar.rotation.y = 1.65 * t + 0.85)
	_hazard(bar)
	_finish(36.5)


func _tile(x: float, i: int) -> void:
	var tile := deck(x, x + 2.46, 4, GOLD if i % 2 else BLUE, 0, true)
	var trigger := zone(Vector3(x + 1.2, 0.06, 0), Vector3(2.35, 0.15, 4))
	trigger.body_entered.connect(
		func(body: Node3D) -> void:
			if body != rider or tile.has_meta("drop") or elapsed < 0.04:
				return
			tile.set_meta("drop", elapsed)
			var start := elapsed
			motions.append(
				func(t: float) -> void:
					var age := t - start
					var drop: float = minf(14, 12 * pow(maxf(0, age - 0.68), 2))
					tile.position = Vector3(x + 1.23, -drop, sin(age * 49) * 0.055)
			)
	)


func _broken_pipe() -> void:
	tube(8, 18, 4, "plain")
	tube(18, 32, 4, "broken")
	tube(32, 39, 4, "plain")
	_finish(39)


func _orbit() -> void:
	deck(8, 12, 5)
	_ramp()
	for i: int in 3:
		var x: float = 18 + i * 3.1
		var hoop := tube(x, x + 0.36, 2.12, "hoop", 2.6 if i < 2 else 1.72)
		var phase: float = i * 0.54
		motions.append(func(t: float) -> void: hoop.position.z = 1.35 * sin(t * 1.75 + phase))
	deck(23, 32, 5)
	_finish(32)


func _iris() -> void:
	deck(8, 27, 5)
	tube(16.7, 17.3, 2.72, "hoop", 2.65)
	for side: float in [-1, 1]:
		var shutter := solid(Vector3(17, 2.4, side * 3.5), true)
		block(shutter, Vector3.ZERO, Vector3(0.45, 5.2, 2.8), RED)
		mark(shutter, Vector3(0, 0, -side * 1.4), Vector3(0.49, 5.2, 0.12), GOLD)
		motions.append(
			func(t: float) -> void:
				shutter.position.z = side * (1.4 + 2.55 * smoothstep(-0.3, 0.5, cos(t * 1.8)))
		)
		_hazard(shutter)
	_finish(27)


func _baffles() -> void:
	tube(8, 44, 4.8, "plain")
	for i: int in 3:
		var side: float = 1 if i % 2 else -1
		var wall := solid(Vector3(15 + i * 10, 1.6, side * 1.74))
		block(wall, Vector3.ZERO, Vector3(0.58, 3.2, 4.1), RED)
		mark(wall, Vector3(0, 0, -side * 2.05), Vector3(0.63, 3.22, 0.15), GOLD)
		motions.append(
			func(_t: float) -> void:
				wall.visible = to_local(rider.global_position).x < wall.position.x + 0.5
		)
	_finish(44)


func _seesaw() -> void:
	_plank = RigidBody3D.new()
	_plank.mass = 1.5
	_plank.angular_damp = 2.6
	_plank.can_sleep = false
	_plank.position = Vector3(14, -0.2, 0)
	add_child(_plank)
	block(_plank, Vector3.ZERO, Vector3(12, 0.4, 3.2), GOLD)
	mark(_plank, Vector3(0, 0.22, 0), Vector3(0.4, 0.04, 3.2), NAVY)
	var pivot := HingeJoint3D.new()
	pivot.position = _plank.position
	add_child(pivot)
	pivot.node_a = pivot.get_path_to(_plank)
	pivot.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
	pivot.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -0.16)
	pivot.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, 0.16)
	mark(self, Vector3(14, -1.25, 0), Vector3(0.8, 1.7, 3.6), NAVY)
	_finish(20, -0.95)


func _spring() -> void:
	var pad := deck(8, 11, 4, VIOLET)
	arrows(pad, 2)
	zone(Vector3(9.6, 0.1, 0), Vector3(2.7, 0.25, 4)).body_entered.connect(_launch.bind(7.4, 9))
	tube(15, 15.4, 2.12, "hoop", 3.85)
	deck(20, 27, 5)
	deck(27, 39, 1.15, GOLD)
	_finish(39)


func _stones() -> void:
	for i: int in 5:
		disc(Vector3(12 + i * 7.3, 0, 0.85 if i % 2 else -0.85), 2.3, MINT if i % 2 else GOLD)
	_finish(44)


func _friction() -> void:
	var ice := deck(8, 18, 5, ICE)
	var honey := deck(18, 25, 5, GOLD)
	var rubber := deck(25, 33, 5, VIOLET)
	for surface: StaticBody3D in [ice, honey, rubber]:
		surface.physics_material_override = PhysicsMaterial.new()
	ice.physics_material_override.friction = 0.02
	ice.add_to_group(&"butter")
	honey.physics_material_override.friction = 1
	honey.add_to_group(&"honey")
	rubber.physics_material_override.bounce = 0.85
	rubber.add_to_group(&"rubber")
	arrows(rubber, 4)
	zone(Vector3(25.8, 0.06, 0), Vector3(1.4, 0.18, 5)).body_entered.connect(_launch.bind(3.8, 5))
	_finish(33)


func _lift() -> void:
	var path := Path3D.new()
	path.curve = Curve3D.new()
	path.curve.add_point(Vector3(11, 0, 0))
	path.curve.add_point(Vector3(18, 2.6, 0))
	path.curve.add_point(Vector3(23, 2.6, 0))
	add_child(path)
	var lift := deck(8, 14, 5, GOLD, 0, true)
	motions.append(
		func(t: float) -> void:
			var phase: float = smoothstep(-0.65, 0.65, -cos((t - 1.0) * TAU / 7))
			lift.position = path.curve.sample_baked(phase * path.curve.get_baked_length())
	)
	_finish(26, 2.6)


func _pistons() -> void:
	deck(8, 39, 5.6)
	for i: int in 2:
		var side: float = 1 if i else -1
		var x: float = 12 + i * 6
		var piston := solid(Vector3(x, 1, side * 4.6), true)
		block(piston, Vector3.ZERO, Vector3(2, 2, 3.6), RED)
		mark(self, Vector3(x, 1.2, side * 5.7), Vector3(4, 2.8, 0.5), NAVY)
		motions.append(
			func(t: float) -> void:
				piston.position.z = side * (4.6 - 3.7 * smoothstep(0, 0.8, side * sin(t * 2.6)))
		)
		_hazard(piston)
	for i: int in 4:
		var gate := solid(Vector3(23 + 4 * i, -1, 1.13 if i % 2 else -1.13), true)
		block(gate, Vector3.ZERO, Vector3(0.9, 2, 3.3), RED)
		mark(gate, Vector3(0, 1, 0), Vector3(0.94, 0.09, 3.3), GOLD)
		var phase: float = i * 1.32
		motions.append(
			func(t: float) -> void:
				gate.position.y = -1.08 + 2 * smoothstep(-0.45, 0.5, sin(t * 2.8 - phase))
		)
	_finish(39)


func _pinball() -> void:
	var slope := deck(8, 34, 8, VIOLET, -1.3)
	slope.rotation.z = -atan(0.1)
	for i: int in 6:
		var x: float = 12 + i * 3.65
		_bumper(Vector3(x, (8 - x) * 0.1, 1.5 * sin(i * 2.4)), 0.84)
	_finish(34, -2.6)


func _bumper(at: Vector3, radius: float) -> void:
	var bumper := disc(at + Vector3.UP * 1.48, radius, RED, 0, 1.55)
	bumper.physics_material_override = PhysicsMaterial.new()
	bumper.physics_material_override.bounce = 1
	disc(at + Vector3.UP * 1.58, radius + 0.06, GOLD, 0, 0.12).collision_layer = 0
	_hazard(bumper)


func _rollers() -> void:
	var slope := deck(8, 36, 7, MINT, 2)
	slope.rotation.z = atan(4.0 / 28)
	for i: int in 3:
		var ball := solid(Vector3(35, 5, 0), true)
		var shape := SphereShape3D.new()
		shape.radius = 0.96
		var hit := CollisionShape3D.new()
		hit.shape = shape
		ball.add_child(hit)
		var mesh := SphereMesh.new()
		mesh.radius = 0.96
		mesh.height = 1.92
		mesh.material = paint(RED)
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		ball.add_child(visual)
		mark(ball, Vector3.ZERO, Vector3(1.97, 0.19, 0.26), GOLD)
		var phase: float = i * 1.75
		motions.append(
			func(t: float) -> void:
				var age := fposmod(t + phase, 5.25)
				var x: float = 36 - age * 6.2
				ball.collision_layer = 1 if age > 0.1 and x > 7.1 else 0
				var center := Vector3(
					x, 0.96 + (x - 8) / 7 - maxf(0, 8 - x) * 2, (phase / 1.75 - 1) * 2.15
				)
				ball.transform = Transform3D(Basis(Vector3.BACK, age * 6.45), center)
		)
		_hazard(ball)
	_finish(36, 4)


func _rope_bridge() -> void:
	var bridge := deck(8, 27, 2.7, GOLD, 0, true)
	for i: int in 16:
		mark(bridge, Vector3(i * 1.2 - 9, 0.012, 0), Vector3(0.08, 0.024, 2.65), NAVY)
	for x: float in [-8.8, 8.8]:
		mark(self, Vector3(17.5 + x, 5, 0), Vector3(0.22, 0.22, 4), NAVY)
		for z: float in [-1.3, 1.3]:
			var rope := mark(self, Vector3(17.5 + x, 2.5, z), Vector3(0.09, 5, 0.09), CREAM)
			motions.append(
				func(t: float) -> void:
					var angle: float = 0.23 * sin(t * 1.65)
					rope.rotation.x = angle
					rope.position.z = z - 2.5 * sin(angle)
					rope.position.y = 5 - 2.5 * cos(angle)
			)
	motions.append(
		func(t: float) -> void:
			var angle: float = 0.23 * sin(t * 1.65)
			var center := Vector3(17.5, 5 - 5 * cos(angle), -5 * sin(angle))
			bridge.transform = Transform3D(Basis(Vector3.RIGHT, angle * 0.55), center)
	)
	_finish(27)


func _spiral() -> void:
	var count: int = 50
	var step: float = TAU / 60
	for i: int in count:
		var angle: float = (i + 0.5) * step
		var center := Vector3(8 + 10 * sin(angle), -0.1 * (i + 0.5), 10 * cos(angle) - 10)
		var part := solid(center)
		part.basis = (
			Basis(Vector3.UP, angle) * Basis(Vector3.BACK, -0.095) * Basis(Vector3.RIGHT, -0.19)
		)
		block(part, Vector3.DOWN * 0.24, Vector3(1.36, 0.46, 5.6), BLUE if i % 6 else VIOLET)
		for side: float in [-1, 1]:
			mark(part, Vector3(0, 0.01, side * 2.7), Vector3(1.36, 0.026, 0.16), GOLD)
	var end_angle: float = count * step
	var end := disc(Vector3(8 + 10 * sin(end_angle), -5.3, 10 * cos(end_angle) - 10), 3.4, MINT)
	_goal = zone(end.position + Vector3.UP * 0.18, Vector3(4, 0.44, 4))


func _hazard(body: StaticBody3D) -> void:
	body.add_to_group(&"gym_hazard")


func knock(contact: KinematicCollision3D) -> void:
	if _impact_lock > 0 or rider.is_crashing():
		return
	_impact_lock = 0.42
	var normal := contact.get_normal().slide(Vector3.UP).normalized()
	var kick := normal * 8.5 + contact.get_collider_velocity().limit_length(4)
	if index == 1:
		kick = global_basis.z * signf(contact.get_collider_velocity().dot(global_basis.z)) * 7.0
	rider.velocity = kick + Vector3.UP * 3.1
	rider.drive.speed *= 0.4
