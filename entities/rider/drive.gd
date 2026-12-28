extends Node

const Balance = preload("res://entities/rider/balance.gd")

@export_range(0.1, 30.0) var top_speed: float = 8.0
@export_range(1.0, 2.0) var sprint_multiplier: float = 1.25
@export_range(0.1, 15.0) var reverse_speed: float = 3.5
@export_range(0.1, 30.0) var acceleration: float = 9.0
@export_range(0.1, 30.0) var braking: float = 22.0
@export_range(0.1, 5.0) var turn_rate: float = 1.9
@export_range(0.1, 30.0) var steering_grip: float = 14.0

@export_group("Speeder")
@export_range(0.0, 10.0) var boost_speed_add: float = 3.5
@export_range(1.0, 20.0) var boost_max_speed: float = 11.0
@export_range(0.1, 3.0) var boost_duration: float = 0.42
@export_range(0.1, 5.0) var boost_cooldown: float = 1.2

@export_group("Ice")
@export var coast_drag: float = 0.18
@export_range(0.1, 1.0) var brake_duration: float = 0.5
@export var ice_grip: float = 5.9

var sliding: bool = false
var brake_direction: float = 0.0
var speed: float = 0.0
var _brake_left: float = 0.0
var _boost_left: float = 0.0
var _boost_lock: float = 0.0


func reset() -> void:
	sliding = false
	brake_direction = 0.0
	_brake_left = 0.0
	speed = 0.0
	_boost_left = 0.0
	_boost_lock = 0.0


func tick(delta: float) -> void:
	_boost_lock = maxf(0.0, _boost_lock - delta)
	_boost_left = maxf(0.0, _boost_left - delta)


func try_boost() -> bool:
	if _boost_lock > 0:
		return false
	speed = minf(boost_max_speed, speed + boost_speed_add)
	_boost_left = boost_duration
	_boost_lock = boost_cooldown
	return true


func throttle() -> float:
	var forward: float = maxf(
		Input.get_action_strength(&"ride_forward"), Input.get_action_strength(&"ride_accelerate")
	)
	return forward - Input.get_action_strength(&"ride_reverse")


func floor_surface(body: CharacterBody3D) -> Node:
	for i: int in body.get_slide_collision_count():
		var contact := body.get_slide_collision(i)
		if contact.get_normal().dot(Vector3.UP) > 0.8:
			return contact.get_collider() as Node
	return null


func advance(
	body: CharacterBody3D, balance: Balance, steering: float, crosswind: float, delta: float
) -> void:
	var input: float = throttle()
	var sprinting: bool = input > 0 and Input.is_action_pressed(&"ride_accelerate")
	var throttle_speed: float = top_speed if input >= 0.0 else reverse_speed
	var target_speed: float = input * throttle_speed
	var speed_change: float = acceleration
	if sprinting:
		target_speed = minf(boost_max_speed, target_speed * sprint_multiplier)
		speed_change *= 1.5
	if is_zero_approx(input) or input * speed < 0:
		_boost_left = 0.0
		speed_change = braking
	elif _boost_left > 0 and input > 0:
		target_speed = minf(boost_max_speed, maxf(speed, target_speed))

	var floor_body: Node = floor_surface(body)
	var grip: float = steering_grip
	var icy: bool = floor_body != null and floor_body.is_in_group(&"ice")
	sliding = icy and is_zero_approx(input)
	if icy:
		grip = ice_grip
		speed_change = ice_grip
		if is_zero_approx(input):
			speed_change = coast_drag
	elif floor_body and floor_body.is_in_group(&"caramel"):
		target_speed = minf(target_speed, 5.0)
	elif floor_body and floor_body.is_in_group(&"glaze"):
		speed_change *= 0.5
		grip *= 0.5
	elif floor_body and floor_body.is_in_group(&"butter"):
		speed_change *= 0.12
		grip *= 0.09
	elif floor_body and floor_body.is_in_group(&"honey"):
		target_speed = clampf(target_speed, -2.5, 2.5)
		speed_change = 24
	speed = move_toward(speed, target_speed, speed_change * delta)
	# At speed, steering requires a wider turn.
	var speed_fraction: float = clampf(absf(speed) / top_speed, 0.0, 1.0)
	var steering_scale: float = lerpf(1.0, 0.55, speed_fraction)
	body.rotation.y -= turn_rate * steering * steering_scale * delta
	var drift: float = crosswind * speed_fraction * speed_fraction
	balance.advance(steering, speed_fraction, drift, true, delta)
	var forward: Vector3 = -body.global_basis.z
	var planar_velocity: Vector2 = Vector2(body.velocity.x, body.velocity.z)
	var desired_velocity: Vector2 = Vector2(forward.x, forward.z) * speed
	if icy:
		# Apply traction to the actual slide, even after turning during a coast.
		desired_velocity = Vector2(forward.x, forward.z) * target_speed
	if not icy or signf(input) != brake_direction or _brake_left <= 0:
		brake_direction = 0.0
		_brake_left = 0.0
		if icy and not sliding and desired_velocity.normalized().dot(planar_velocity) < -0.05:
			brake_direction = signf(input)
			_brake_left = brake_duration
	desired_velocity.y += drift
	if brake_direction != 0:
		# Slow the existing slide to zero before applying thrust in the new direction.
		# At low speeds, the feet keep working even when the rider has stopped.
		var deceleration := maxf(12.0, planar_velocity.length() / _brake_left)
		planar_velocity = planar_velocity.move_toward(Vector2.ZERO, deceleration * delta)
		_brake_left = maxf(0.0, _brake_left - delta)
		if _brake_left < 0.00001:
			_brake_left = 0.0
	elif sliding:
		# Resist motion across the slope, but let gravity carry the rider downhill.
		var gravity := body.get_gravity().slide(body.get_floor_normal())
		var downhill := Vector2(gravity.x, gravity.z)
		var axis := downhill.normalized()
		var along := axis * planar_velocity.dot(axis)
		var across := planar_velocity - along
		planar_velocity = across.move_toward(Vector2.ZERO, coast_drag * delta)
		planar_velocity += along * exp(-delta) + downhill * delta
	else:
		planar_velocity = planar_velocity.move_toward(
			desired_velocity, maxf(grip, speed_change) * delta
		)
	if icy:
		speed = (
			planar_velocity.length()
			* (-1 if planar_velocity.dot(Vector2(forward.x, forward.z)) < 0 else 1)
		)
	body.velocity.x = planar_velocity.x
	body.velocity.z = planar_velocity.y
