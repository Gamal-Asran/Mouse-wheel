extends "res://levels/ride_trial/gym/track.gd"

const Rider = preload("res://entities/rider/rider.gd")

const PrecisionRing = preload("res://levels/ride_trial/precision_tube.gd")
const Spinner = preload("res://levels/courses/rolling_tube.gd")

var spinner: Spinner
var precision_ring: PrecisionRing
var finish: Vector3
var coins: Array[Vector3] = []


func build(_wood: Material) -> void:
	pass


func add_precision_ring(at: Vector3, facing_z: bool = false) -> void:
	precision_ring = preload("res://levels/ride_trial/ring.tscn").instantiate()
	precision_ring.rotation.y = PI if facing_z else -PI / 2
	precision_ring.position = at + Vector3.UP * 1.86
	add_child(precision_ring)
	var line := at + precision_ring.basis.z * 2.65 + Vector3.UP * 0.018
	mark(self, line, Vector3(4, 0.036, 0.25), GOLD).basis = precision_ring.basis
	coins.append(at + Vector3.UP * 1.06)


func add_spinner(start: float, end: float, floor_y: float, speed: float, tint: Color) -> void:
	spinner = Spinner.new()
	add_child(spinner)
	spinner.build(start, end, floor_y, speed, tint)


func clad_spinner(length: float, base: Color, trim: Color, frost: bool) -> void:
	var rotor := spinner.rotor
	for i: int in 36:
		var angle := i * TAU / 36
		var radial := Vector3.UP.rotated(Vector3.RIGHT, angle)
		var tint := base.lightened(0.22) if i % 3 == 0 else base
		var size := Vector3(length, Spinner.THICKNESS, 0.50)
		mark(rotor, radial * 2.68, size, tint).rotation.x = angle
		if i % 3 != 0:
			continue
		var stripe := mark(rotor, radial * 2.49, Vector3(length, 0.035, 0.075), trim)
		stripe.rotation.x = angle
		# Leave a clear gap between the teeth and the chevrons on both faces.
		var tooth_angle := angle + PI / 12
		var rim := Vector3.UP.rotated(Vector3.RIGHT, tooth_angle) * 3.12
		for side: float in [-1, 1]:
			var at := rim + Vector3.RIGHT * side * (length / 2 - 0.2)
			var tooth := mark(rotor, at, Vector3(0.48, 0.48, 0.41), trim)
			tooth.rotation.x = tooth_angle + (PI / 4 if frost else 0)
			if not frost:
				var pin := at + Vector3.RIGHT * side * 0.25
				mark(rotor, pin, Vector3(0.08, 0.18, 0.18), NAVY).rotation.x = tooth_angle


func reset_run() -> void:
	spinner.reset()
	precision_ring.show()
	precision_ring.collision_layer = 1


func tick(rider: Rider, delta: float) -> void:
	spinner.advance(rider, delta)
	if precision_ring.visible and not rider.is_crashing():
		var pos := precision_ring.to_local(rider.global_position)
		if pos.z <= 0 and pos.z >= -0.5 and absf(pos.x) > precision_ring.opening_radius:
			rider.crash()
		elif pos.z < -precision_ring.length / 2 - 0.55:
			precision_ring.hide()
			precision_ring.collision_layer = 0


func hint(_pos: Vector3) -> String:
	return ""
