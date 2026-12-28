extends StaticBody3D

const Rider = preload("res://entities/rider/rider.gd")
const Sign = preload("res://levels/ride_trial/gym/spin_sign.gd")
const RADIUS := 2.5
const THICKNESS := 0.36

var rotor := Node3D.new()
var arrows := Sign.new()
var speed: float:
	set(value):
		speed = value
		constant_angular_velocity = global_basis.x * speed
		arrows.point(speed)
var _fresh: bool


func build(start: float, end: float, floor_y: float, rate: float, tint: Color) -> void:
	position = Vector3((start + end) / 2, floor_y + RADIUS, 0)
	rotor.name = "Rotor"
	add_child(rotor)
	rotor.add_child(arrows)
	arrows.build(RADIUS, end - start, tint)
	speed = rate
	_shell(RADIUS, end - start, THICKNESS)
	reset()


func reset() -> void:
	rotor.rotation.x = 0
	# Ignore the previous run's slide contacts until move_and_slide runs again.
	_fresh = true


func advance(rider: Rider, delta: float) -> void:
	rotor.rotate_x(speed * delta)
	if _fresh:
		_fresh = false
		return
	if rider.is_crashing():
		return
	for i: int in rider.get_slide_collision_count():
		var contact := rider.get_slide_collision(i)
		if contact.get_collider() != self:
			continue
		# Shallow floor contacts under a landing are safe.
		var normal := global_basis.inverse() * contact.get_normal()
		var rim := absf(normal.x) > 0.5 and normal.y < 0.66
		var wall := normal.y < 0.6 and absf(normal.z) > 0.65
		if rim or wall:
			launch(rider)
			return


func launch(rider: Rider) -> void:
	var side := signf(to_local(rider.global_position).z)
	if side == 0:
		side = 1 if rider.velocity.dot(global_basis.z) >= 0 else -1
	rider.launch_from_barrel(global_basis.z * side, global_basis.x)


# A single collider keeps rotating seams from catching the rider on landing.
func _shell(radius: float, length: float, thickness: float) -> void:
	var faces := PackedVector3Array()
	var offset := Vector3.RIGHT * length / 2
	for i: int in 64:
		var a := Vector3.DOWN.rotated(Vector3.RIGHT, i * TAU / 64)
		var b := Vector3.DOWN.rotated(Vector3.RIGHT, (i + 1) * TAU / 64)
		var near := a * radius - offset
		var far := b * radius - offset
		var end_a := a * radius + offset
		var end_b := b * radius + offset
		faces.append_array([near, far, end_a, far, end_b, end_a])
		var outer_a := near + a * thickness
		var outer_b := far + b * thickness
		faces.append_array([near, outer_a, far, far, outer_a, outer_b])
		var exit_a := end_a + a * thickness
		var exit_b := end_b + b * thickness
		faces.append_array([end_a, end_b, exit_a, end_b, exit_b, exit_a])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
