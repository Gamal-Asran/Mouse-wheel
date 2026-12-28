extends RefCounted

var anchor: Vector3
var facing: Basis
var _top: bool
var _speed: float
var _floor: float
var _end: float
var _vy: float = 0.0
var _travel: float = 0.0
var _start: Vector3
var _touchdown: float


func _init(
	rider: CharacterBody3D, high: bool, lip: Vector3, frame: Basis, depth: float, radius: float
) -> void:
	var inverse: Basis = rider.global_basis.inverse()
	anchor = rider.to_local(lip)
	facing = inverse * frame
	_top = high
	_speed = maxf(4.0, -rider.velocity.dot(frame.z))
	_floor = anchor.y - radius * 2.0
	_end = depth + anchor.dot(-facing.z)
	if high:
		# Leave room for the wheel to touch down and roll before the far lip.
		_touchdown = maxf(0.12, _end - depth * 0.55)
		_speed = minf(_speed * 0.8, maxf(2.1, _touchdown / 0.38))


func advance(wheel: Node3D, radius: float, drag: float, gravity: float, delta: float) -> void:
	if _travel == 0.0:
		_start = wheel.position
	if _top:
		_speed = maxf(2.0, _speed * exp(-drag * delta))
	_travel += _speed * delta
	_vy -= gravity * delta
	var height: float = wheel.position.y + _vy * delta
	if _top and _travel <= _end:
		var descent: float = minf(1.0, _travel / _touchdown)
		height = lerpf(_start.y, _floor + radius, descent * descent)
		if descent >= 1.0:
			height += (
				0.055
				* absf(sin((_travel - _touchdown) * 12.0))
				* exp(-(_travel - _touchdown) * 6.0)
			)
		_vy = 0.0
	elif not _top:
		# Deflect the wheel below the lip on the way out.
		height = minf(
			height, lerpf(_start.y, anchor.y - radius - 0.26, smoothstep(0, 0.65, _travel))
		)
	wheel.position = _start - facing.z * _travel
	wheel.position.y = height
	wheel.roll(_speed * delta / radius, 0.0, radius, delta, 0.0)
