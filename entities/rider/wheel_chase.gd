extends RefCounted

const STAND: float = 1.02
const SLIDE: float = 1.12
const EDGE: float = 1.80
const DIVE: float = 2.56
const END: float = 3.55
const SKID_DRAG: float = 22.0

var seat: Vector3
var direction: Vector3
var slip: Vector3
var over_edge: bool = false
var _motion: Vector3
var _query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


func plan(rider: CharacterBody3D, side: float, offset: float) -> void:
	seat = Vector3.RIGHT * side * offset
	direction = seat.normalized()
	_motion = rider.velocity.slide(Vector3.UP)
	_query.exclude = [rider.get_rid()]
	_query.collision_mask = rider.collision_mask


func _supported(rider: CharacterBody3D, offset: Vector3) -> bool:
	_query.from = rider.global_position + offset + Vector3.UP * 0.18
	_query.to = _query.from - Vector3.UP * 0.38
	var hit: Dictionary = rider.get_world_3d().direct_space_state.intersect_ray(_query)
	return not hit.is_empty() and hit.normal.y > 0.8


func skid(rider: CharacterBody3D, delta: float) -> void:
	# Keep the character on the last foothold. Only the pastry can leave it.
	if over_edge:
		return
	var flat: Vector3 = rider.global_basis * seat
	if not _supported(rider, flat):
		over_edge = true
		return
	var travel: Vector3 = _motion * delta
	if travel.is_zero_approx() or rider.test_move(rider.global_transform, travel):
		_motion = Vector3.ZERO
		return
	var extra: Vector3 = rider.global_basis.inverse() * travel
	if not _supported(rider, flat + travel):
		slip += extra
		seat += extra
		over_edge = true
		direction = rider.global_basis.inverse() * _motion.normalized()
		return
	if slip.is_zero_approx() and _supported(rider, travel):
		rider.global_position += travel
	else:
		# The contact point can reach the lip before the flat wheel's center.
		slip += extra
		seat += extra
	_motion = _motion.move_toward(Vector3.ZERO, SKID_DRAG * delta)


func wheel_center(time: float, flat_center: Vector3) -> Vector3:
	var fall: float = maxf(0.0, time - SLIDE)
	var speed: float = maxf(1.6, _motion.length() * 0.5)
	return flat_center + direction * speed * fall + Vector3.DOWN * 7.0 * fall * fall


func feet(time: float) -> Vector3:
	var rise: float = smoothstep(STAND, STAND + 0.34, time)
	var hop: float = sin(PI * smoothstep(STAND + 0.08, STAND + 0.52, time))
	var dive: float = maxf(time - DIVE, 0.0)
	var step: Vector3 = seat.lerp(Vector3.ZERO, rise)
	return step + Vector3.UP * (0.45 * hop + dive * (3.1 - 9.0 * dive)) + direction * dive * 3.6
