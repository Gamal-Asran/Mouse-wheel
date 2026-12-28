extends CharacterBody3D

signal jump_released(charge_ratio: float)
signal landed(impact_speed: float)
signal boost_triggered(speed: float)
signal salute_fall_started
signal one_leg_balance_started
signal penalty(points: int)
signal knocked_off
signal ride_resumed
signal hazard_hit(contact: KinematicCollision3D)
signal manual_restart
signal barrel_launched
signal ride_reset
signal jump_charge_changed(fraction: float)

enum FallPose { SHRUG, SALUTE }

enum State {
	RIDE,
	IDLE,
	EAR_DUCK,
	RIM_HANG_TOP,
	RIM_HANG_BOTTOM,
	HEAD_BONK_STAGGER,
	UNSTABLE_RIDE,
	WEAK_JUMP_FAIL,
	ONE_LEG_BALANCE,
	SALUTE_FALL,
	DONUT_FLATTEN_SIT,
	BARREL_FLIGHT
}

const TimeoutDive = preload("res://entities/rider/timeout_dive.gd")
const Drive = preload("res://entities/rider/drive.gd")
const SugarBurst = preload("res://entities/rider/sugar_burst.gd")
const RimHang = preload("res://entities/rider/rim_hang.gd")
const WheelChase = preload("res://entities/rider/wheel_chase.gd")
const Balance = preload("res://entities/rider/balance.gd")
const Doughnut = preload("res://entities/rider/doughnut.gd")
const RidingSteps = preload("res://entities/rider/riding_steps.gd")

@export_range(0.05, 5.0) var wheel_radius: float = 0.52
@export var rescue_height: float = -8.0

@export_group("Jump")
@export_range(0.1, 2.0, 0.05) var jump_charge_time: float = 0.65
@export_range(1.0, 8.0, 0.1) var hop_speed: float = 3.2
@export_range(3.0, 14.0, 0.1) var charged_jump_speed: float = 7.0

@export_group("Balance and clearance")
@export_range(0, 0.1) var idle_body_wiggle: float = 0.024
@export_range(0, 10) var idle_step_speed: float = 3.2
@export_range(0, 0.25) var idle_balance_sway: float = 0.068
@export_range(0, 0.5) var ear_duck_trigger_margin: float = 0.12
@export_group("Rim hang")
@export_range(0.5, 6) var rim_hang_duration: float = 2.35
@export_range(0, 3) var detached_donut_slowdown_factor: float = 0.78
@export_group("Unstable ride")
@export_range(0, 3) var wobble_sensitivity: float = 1.0
@export_range(0, 0.85) var unstable_wobble_amplitude: float = 0.43
@export_range(0.1, 5) var unstable_recovery_duration: float = 0.85
@export_range(0.05, 0.8) var weak_jump_multiplier: float = 0.24
@export var donut_flatten_scale: Vector3 = Vector3(1.26, 0.63, 1.26)
@export_range(0.2, 3) var donut_flatten_duration: float = 0.72
@export_range(0, 1000) var unstable_flatten_penalty: int = 10

@export_group("Footwork and falls")
@export_range(0.12, 0.6, 0.01) var step_speed_per_wheel_rad: float = 0.24
@export_range(45, 85, 1, "degrees") var tilt_near_flat_angle: float = 73.0
@export_range(0.3, 2.0) var one_leg_balance_duration: float = 0.82
@export var fall_pose: FallPose = FallPose.SHRUG
@export_range(1.0, 7.0) var salute_fall_speed: float = 3.4

@export_group("Sugar")
@export_range(0, 100) var sugar_min_jump_count: int = 1
@export_range(0, 100) var sugar_max_jump_count: int = 10
@export_range(0, 100) var sugar_min_land_count: int = 1
@export_range(0, 100) var sugar_max_land_count: int = 12
@export_range(1.0, 20.0) var sugar_impact_velocity_max: float = 8.0

var sugar: SugarBurst = SugarBurst.new()
var retry_action: Callable
var controls_enabled: bool = true
var state: State = State.RIDE
var state_time: float = 0.0
var hang: RimHang
var chase: WheelChase
var balance: Balance = Balance.new()
var crosswind: float = 0.0
var timeout: TimeoutDive
var _launch_yaw: float
var _launch_wheel: Transform3D
var _flight_heading: Vector3
var _launch_speed: float
var _duck_left: float = 0.0
var _recovery: float = 0.0
var _bonked: StaticBody3D
var _weak_airborne: bool = false
var _tipping: float = 0.0
var _tilt_start: float = 0.0
var _saving: bool = false
var _fall_side: float = 0.0
var _wheel_speed: float = 0.0
var _crash_time: float = 0.0
var _cheer: float = 0.0
var _finished: bool = false
var _spawn_transform: Transform3D
var _charging_jump: bool = false
var _jump_queued: bool = false
var _jump_charge: float = 0.0

@onready var drive: Drive = $Drive
@onready var _body: CollisionShape3D = $CollisionShape3D
@onready var _upright: CapsuleShape3D = _body.shape
@onready var _crouched: CapsuleShape3D = _upright.duplicate()
@onready var _wheel: Doughnut = $Wheel
@onready var _mouse: RidingSteps = $Mouse


func _ready() -> void:
	sugar.name = "Sugar"
	add_child(sugar)
	jump_released.connect(_jump_crumbs)
	landed.connect(_land_crumbs)
	_crouched.height = 1.82
	_spawn_transform = global_transform
	_wheel.reset(wheel_radius)


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity += get_gravity() * delta
		move_and_slide()
		_enter(State.IDLE)
		_animate_ride(delta, true)
		return
	drive.tick(delta)
	if Input.is_action_just_pressed(&"ride_reset"):
		reset_at(_spawn_transform)
		manual_restart.emit()
		return
	if global_position.y < rescue_height:
		_reset_ride()
		return

	if _finished:
		if timeout and timeout.advance(delta, _mouse, _wheel, wheel_radius):
			_reset_ride()
		return
	state_time += delta
	if state == State.BARREL_FLIGHT:
		_glide(delta)
		return
	if hang != null:
		_update_hang(delta)
		return
	if state == State.ONE_LEG_BALANCE:
		_update_one_leg(delta)
	elif state == State.DONUT_FLATTEN_SIT:
		_update_flatten(delta)
	elif _crash_time > 0.0:
		_update_crash(delta)
	else:
		_ride(delta)


func _ride(delta: float) -> void:
	var grounded: bool = is_on_floor()
	_update_state(delta, grounded)
	if state == State.ONE_LEG_BALANCE:
		return
	var steering: float = Input.get_axis(&"ride_left", &"ride_right")
	if unstable():
		steering *= 0.4
	if state == State.WEAK_JUMP_FAIL:
		steering = 0.0
		if not grounded:
			_weak_airborne = true
		if (
			_weak_airborne
			and grounded
			and not _on_bonked_floor()
			and get_slide_collision_count() > 0
		):
			_enter(State.RIDE)
	if grounded and state != State.WEAK_JUMP_FAIL:
		drive.advance(self, balance, steering, crosswind, delta)
	else:
		balance.advance(steering, 0.0, 0.0, false, delta)
	if grounded and absf(balance.bank) >= 1.0:
		crash(signf(balance.bank))
		return

	velocity += get_gravity() * delta
	if state != State.WEAK_JUMP_FAIL:
		_update_jump(delta, grounded)
	var impact: float = -velocity.y
	move_and_slide()
	for index: int in get_slide_collision_count():
		var obstacle: Object = get_slide_collision(index).get_collider()
		if obstacle is Node and obstacle.is_in_group(&"gym_hazard"):
			hazard_hit.emit(get_slide_collision(index))
		if obstacle is Node and obstacle.is_in_group(&"rubber") and impact > 1 and not grounded:
			velocity.y = maxf(3.7, impact * 0.85)
		if obstacle is Node and obstacle.is_in_group(&"tube_rim") and not unstable():
			crash()
			return

	if not grounded and is_on_floor() and impact > 1.0:
		landed.emit(impact)
	_update_salute()
	_animate_ride(delta, grounded)


func _animate_ride(delta: float, grounded: bool) -> void:
	var gliding: bool = drive.sliding and is_on_floor()
	var braking: bool = drive.brake_direction != 0 and is_on_floor()
	if braking:
		_wheel_speed = drive.brake_direction * drive.reverse_speed / wheel_radius
	elif gliding:
		_wheel_speed = 0.0
	elif grounded and is_on_floor():
		_wheel_speed = get_position_delta().dot(-global_basis.z) / (wheel_radius * delta)
	var turn: float = _wheel_speed * delta
	var pressure: float = _jump_charge if is_on_floor() else 0.0
	var bank: float = balance.bank if state != State.SALUTE_FALL else 0.0
	if state == State.WEAK_JUMP_FAIL:
		_recovery = maxf(0.0, _recovery - delta)
	if unstable() or state == State.WEAK_JUMP_FAIL:
		var amplitude: float = unstable_wobble_amplitude * wobble_sensitivity
		bank += sin(_recovery * 18.0) * amplitude * smoothstep(0.0, 0.3, _recovery)
	_wheel.position = _wheel.roll(turn, pressure, wheel_radius, delta, bank * Balance.FALL_ANGLE)
	var lean: float = drive.speed / drive.top_speed
	if braking:
		lean = drive.brake_direction * 0.6
	elif gliding:
		var slide: Vector3 = global_basis.inverse() * velocity
		# The mouse leans into the slide without tipping the wheel or affecting balance.
		bank = -0.17 * clampf(slide.x, -1.0, 1.0)
		lean = -0.62 * clampf(slide.z / 3.0, -1.0, 1.0)
	_mouse.counterbalance(bank, _wheel.position * 2.0, delta)
	_mouse.update_steps(
		turn if is_on_floor() else 0.0, wheel_radius, delta, step_speed_per_wheel_rad
	)
	_mouse.ride_pose(
		state == State.IDLE and not gliding,
		state == State.EAR_DUCK,
		lean,
		idle_body_wiggle,
		idle_step_speed,
		idle_balance_sway,
		delta
	)
	_mouse.balance(_jump_charge, is_on_floor(), delta)
	_mouse.fall_pose(state == State.SALUTE_FALL, fall_pose == FallPose.SHRUG, velocity.y, delta)
	if _cheer > 0:
		_cheer = maxf(0, _cheer - delta)
		if state == State.RIDE and not _charging_jump:
			_mouse.cheer(sin(PI * _cheer / 0.44))
	if is_on_floor() and absf(bank) > 0.32 and not _charging_jump:
		_mouse.one_leg(signf(bank), 0.95 * smoothstep(0.32, 0.67, absf(bank)), _wheel.position)
	if state == State.HEAD_BONK_STAGGER:
		_mouse.recoil(state_time / 0.16)
	elif state == State.WEAK_JUMP_FAIL:
		_mouse.stumble(state_time)


func is_crashing() -> bool:
	return (
		_crash_time > 0.0
		or hang != null
		or state in [State.ONE_LEG_BALANCE, State.DONUT_FLATTEN_SIT, State.BARREL_FLIGHT]
	)


func _enter(next: State) -> void:
	if state != next:
		var low: bool = next in [State.EAR_DUCK, State.HEAD_BONK_STAGGER, State.UNSTABLE_RIDE]
		var capsule: CapsuleShape3D = _crouched if low else _upright
		if _body.shape != capsule:
			_body.shape = capsule
			_body.position.y = capsule.height * 0.5
		state = next
		state_time = 0.0


func unstable() -> bool:
	return state in [State.HEAD_BONK_STAGGER, State.UNSTABLE_RIDE]


func _can_react() -> bool:
	return (
		not _finished
		and not is_crashing()
		and state in [State.RIDE, State.IDLE, State.EAR_DUCK, State.SALUTE_FALL]
	)


func duck_ears() -> void:
	if _can_react():
		_duck_left = 0.08
		_enter(State.EAR_DUCK)


func bonk(obstacle: StaticBody3D, length: float, drivable: bool) -> void:
	if not _can_react():
		return
	_clear_jump_charge()
	_bonked = obstacle
	_enter(State.HEAD_BONK_STAGGER)
	if drivable:
		velocity *= 0.68
		drive.speed *= 0.68
		velocity.y = -4.0
	else:
		velocity.y = -0.35
	var crossing: float = length / maxf(1.0, Vector2(velocity.x, velocity.z).length())
	_recovery = maxf(unstable_recovery_duration, crossing + 0.20)


func grab_rim(high: bool, lip: Vector3, frame: Basis, depth: float, radius: float) -> void:
	if not _can_react():
		return
	hang = RimHang.new(self, high, lip, frame, depth, radius)
	_enter(State.RIM_HANG_TOP if high else State.RIM_HANG_BOTTOM)
	_mouse.begin_tumble()
	_clear_jump_charge()
	velocity = Vector3.ZERO
	drive.speed = 0.0
	knocked_off.emit()


func _update_hang(delta: float) -> void:
	hang.advance(_wheel, wheel_radius, detached_donut_slowdown_factor, -get_gravity().y, delta)
	_mouse.hang_from(hang.anchor, hang.facing, state_time, rim_hang_duration, -get_gravity().y)
	if state_time > rim_hang_duration + 1.05:
		_reset_ride()


func _update_state(delta: float, grounded: bool) -> void:
	if state == State.HEAD_BONK_STAGGER and state_time >= 0.16:
		_enter(State.UNSTABLE_RIDE)
	if state == State.UNSTABLE_RIDE:
		var stopping: bool = drive.throttle() <= 0.0
		if stopping:
			velocity = velocity.move_toward(Vector3.UP * velocity.y, drive.braking * delta)
			drive.speed = move_toward(drive.speed, 0.0, drive.braking * delta)
			if grounded and absf(drive.speed) < 0.5:
				_enter(State.ONE_LEG_BALANCE)
				velocity = Vector3.ZERO
				drive.speed = 0
				_tilt_start = -asin(clampf(_wheel.basis.x.y, -1, 1))
				_tipping = _tilt_start
				_fall_side = -1.0 if _tilt_start < 0.0 else 1.0
				_saving = false
				_clear_jump_charge()
				one_leg_balance_started.emit()
				return
		elif _recovery <= 0.0:
			_enter(State.RIDE)
		_recovery = maxf(0.0, _recovery - delta)
	if state == State.EAR_DUCK:
		_duck_left -= delta
		if _duck_left <= 0.0:
			_enter(State.RIDE)
	if state in [State.IDLE, State.RIDE]:
		var resting: bool = grounded and absf(drive.speed) < 0.1 and not _charging_jump
		resting = (
			resting
			and is_zero_approx(drive.throttle())
			and is_zero_approx(Input.get_axis(&"ride_left", &"ride_right"))
		)
		_enter(State.IDLE if resting else State.RIDE)


func _update_one_leg(delta: float) -> void:
	var progress: float = state_time / one_leg_balance_duration
	var steer: float = Input.get_axis(&"ride_left", &"ride_right")
	var driving: bool = drive.throttle() > 0.0
	if progress < 1 and (steer * _fall_side < 0 or driving):
		_saving = true
	if _saving:
		_tipping = move_toward(_tipping, 0.0, delta * 4.8)
	else:
		var wobble: float = 0.064 * sin(state_time * 22.0) * sin(PI * minf(progress, 1))
		var target: float = _fall_side * (deg_to_rad(tilt_near_flat_angle) + wobble)
		_tipping = lerpf(_tilt_start, target, smoothstep(0, 0.54, progress))
	_wheel.position = _wheel.roll(0, 0, wheel_radius, delta, _tipping)
	var effort: float = smoothstep(0, 1.15, absf(_tipping))
	_mouse.counterbalance(_fall_side * effort, _wheel.position * 2, delta)
	_mouse.update_steps(0, wheel_radius, delta, step_speed_per_wheel_rad)
	_mouse.ride_pose(false, false, 0, 0, 0, 0, delta)
	_mouse.balance(0, true, delta)
	_mouse.one_leg(_fall_side, effort, _wheel.position)
	if _saving and is_zero_approx(_tipping):
		_restore_riding()
		ride_resumed.emit()
	elif not _saving and progress >= 1:
		_enter(State.DONUT_FLATTEN_SIT)
		_mouse.begin_tumble()
		penalty.emit(unstable_flatten_penalty)


func _update_salute() -> void:
	if is_on_floor():
		if state == State.SALUTE_FALL:
			_enter(State.RIDE)
	elif state == State.RIDE and velocity.y < -salute_fall_speed:
		# A routine descending jump still has a landing beneath or ahead of the rider.
		var point: Vector3 = global_position + velocity.slide(Vector3.UP) * 0.22
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			point + Vector3.UP * 0.1, point + Vector3.DOWN * 6, collision_mask, [get_rid()]
		)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			_enter(State.SALUTE_FALL)
			salute_fall_started.emit()


func _jump_crumbs(charge: float) -> void:
	var count: int = roundi(lerpf(sugar_min_jump_count, sugar_max_jump_count, charge))
	sugar.scatter(_wheel.position, wheel_radius, count, charge, false)


func _land_crumbs(impact: float) -> void:
	var force: float = clampf(impact / sugar_impact_velocity_max, 0, 1)
	var count: int = roundi(lerpf(sugar_min_land_count, sugar_max_land_count, force * force))
	sugar.scatter(_wheel.position, wheel_radius, count, force, true)


func boost(direction: Vector3, airborne: bool = false) -> bool:
	if not controls_enabled or (not airborne and not is_on_floor()) or state != State.RIDE:
		return false
	if velocity.dot(direction) < 0.25 or -global_basis.z.dot(direction) < 0.65:
		return false
	if not drive.try_boost():
		return false
	var lift: float = velocity.y if airborne else 0.0
	var forward: Vector3 = direction.normalized() if airborne else -global_basis.z
	velocity = forward * drive.speed + Vector3.UP * lift
	boost_triggered.emit(drive.speed)
	return true


func _update_flatten(delta: float) -> void:
	var progress: float = state_time / donut_flatten_duration
	var amount: float = smoothstep(0, 1, progress) * (1.0 - smoothstep(2.0, 2.65, progress))
	_wheel.flatten(amount, donut_flatten_scale, wheel_radius, delta, _tipping, progress > 2.0)
	_mouse.slump(progress, _wheel.position, amount)
	if progress >= 2.7:
		_restore_riding()
		ride_resumed.emit()


func tip_time() -> float:
	return _crash_time


func _update_crash(delta: float) -> void:
	_crash_time += delta
	if is_zero_approx(_fall_side):
		_mouse.tumble(_crash_time)
		_wheel.roll(delta * 9.0, 0.0, wheel_radius, delta, balance.bank * Balance.FALL_ANGLE)
		_wheel.position += Vector3(-1.2, -9.8 * _crash_time, 0.4) * delta
		if _crash_time >= 1.05:
			_reset_ride()
		return
	if _crash_time <= WheelChase.STAND:
		chase.skid(self, delta)
	var tip: float = smoothstep(0.0, 0.36, _crash_time)
	var angle: float = lerpf(Balance.FALL_ANGLE, PI / 2, tip)
	var pressure: float = 0.0
	var spring: float = smoothstep(1.77, 2.07, _crash_time)
	if not chase.over_edge:
		var recoil: float = sin(PI * smoothstep(2.07, 2.30, _crash_time))
		angle = angle * (1.0 - spring) - 0.14 * recoil
		pressure = 0.62 * smoothstep(1.51, 1.70, _crash_time) * (1.0 - spring)
		pressure += 0.54 * sin(PI * smoothstep(2.29, 2.51, _crash_time))
	_wheel.position = _wheel.roll(
		_wheel_speed * delta * (1.0 - tip), pressure, wheel_radius, delta, angle * _fall_side
	)
	_wheel.position += chase.slip * (1.0 if chase.over_edge else 1.0 - spring)
	if _crash_time <= WheelChase.STAND:
		_mouse.sit_in_wheel(_crash_time, _wheel.position)
	elif chase.over_edge:
		_wheel.position = chase.wheel_center(_crash_time, _wheel.position)
		_mouse.follow_wheel(_crash_time, chase)
		if _crash_time >= WheelChase.END:
			_reset_ride()
	else:
		_mouse.remount(_crash_time, chase.seat, _wheel.position)
		if _crash_time >= 2.72:
			_restore_riding()
			ride_resumed.emit()


func capsule_radius() -> float:
	return _upright.radius


func launch_from_barrel(outward: Vector3, forward: Vector3) -> void:
	_enter(State.BARREL_FLIGHT)
	barrel_launched.emit()
	_clear_jump_charge()
	_launch_yaw = rotation.y
	_launch_wheel = _wheel.transform
	var momentum := outward * 24.0 + forward * clampf(drive.speed, 0, 11)
	_launch_speed = momentum.length()
	_flight_heading = momentum.normalized()
	velocity = momentum + Vector3.UP * 24.0


func _glide(delta: float) -> void:
	# The initial ballistic throw eases into level flight without a second
	# impact from the rotating shell. Only reset returns control to Drive.
	var t := state_time
	var cruise := smoothstep(1.2, 3.6, t)
	var rise := (24.0 + get_gravity().y * t) * (1.0 - cruise)
	var next := _flight_heading * lerpf(_launch_speed, 10, cruise)
	next.y = rise + cruise * 0.45 * sin(t * 2.0)
	global_position += (velocity + next) * (delta * 0.5)
	velocity = next
	var yaw := atan2(-_flight_heading.x, -_flight_heading.z)
	rotation.y = lerp_angle(_launch_yaw, yaw, smoothstep(0, 0.88, t))
	var settle := smoothstep(0.04, 0.78, t)
	var pitch := 0.24 * (1.0 - cruise) + sin(t * 2.0) * 0.045
	var deck := Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, 0.085 * sin(t * 1.6))
	var center := Vector3.UP * (wheel_radius + 0.09 * sin(PI * settle))
	var flat := Transform3D(deck * Basis(Vector3.BACK, PI / 2), center)
	_wheel.transform = _launch_wheel.interpolate_with(flat, settle)
	_mouse.glide(t, deck, center, delta)


func ring_cheer() -> void:
	_cheer = 0.44


func crash(side: float = 0.0) -> void:
	_fall_side = side
	if not is_zero_approx(side):
		chase = WheelChase.new()
		chase.plan(self, side, Doughnut.CENTER * wheel_radius / 0.52)
	_mouse.begin_tumble()
	timeout = null
	_cheer = 0
	_crash_time = 0.001
	velocity = Vector3.ZERO
	_clear_jump_charge()
	knocked_off.emit()


func time_up() -> void:
	finish()
	chase = null
	hang = null
	timeout = TimeoutDive.new(self)


func finish() -> void:
	_finished = true
	velocity = Vector3.ZERO
	_clear_jump_charge()
	balance.reset()
	_wheel_speed = 0.0
	_wheel.reset(wheel_radius)
	_mouse.reset_steps()


func _update_jump(delta: float, grounded: bool) -> void:
	if Input.is_action_just_pressed(&"ride_jump"):
		_charging_jump = true
		_jump_queued = false
	if _charging_jump:
		if Input.is_action_pressed(&"ride_jump"):
			var next_charge: float = minf(_jump_charge + delta / jump_charge_time, 1.0)
			if next_charge > _jump_charge:
				_jump_charge = next_charge
				jump_charge_changed.emit(_jump_charge)
		else:
			_charging_jump = false
			_jump_queued = true

	if grounded and _jump_queued:
		velocity.y = lerpf(hop_speed, maxf(charged_jump_speed, hop_speed), _jump_charge)
		if unstable() and drive.throttle() > 0 and _on_bonked_floor():
			_weak_airborne = false
			_enter(State.WEAK_JUMP_FAIL)
			velocity.y *= weak_jump_multiplier
			velocity.x *= 0.32
			velocity.z *= 0.32
			drive.speed *= 0.32
		jump_released.emit(_jump_charge)
		_clear_jump_charge()


func _on_bonked_floor() -> bool:
	for i: int in get_slide_collision_count():
		if get_slide_collision(i).get_collider() == _bonked:
			return true
	return false


func _clear_jump_charge() -> void:
	if _charging_jump or _jump_queued:
		_charging_jump = false
		_jump_queued = false
		_jump_charge = 0.0
		jump_charge_changed.emit(0.0)


func _restore_riding() -> void:
	_enter(State.RIDE)
	state_time = 0.0
	drive.reset()
	hang = null
	_bonked = null
	_weak_airborne = false
	_duck_left = 0.0
	_recovery = 0.0
	_tipping = 0.0
	_saving = false
	_fall_side = 0.0
	timeout = null
	_cheer = 0
	_crash_time = 0.0
	chase = null
	balance.reset()
	_wheel_speed = 0.0
	_mouse.reset_steps()
	velocity = Vector3.ZERO
	_clear_jump_charge()


func _reset_ride() -> void:
	if retry_action.is_valid():
		retry_action.call()
	else:
		reset_at(_spawn_transform)


func reset_at(spawn: Transform3D) -> void:
	sugar.clear()
	_finished = false
	global_transform = spawn
	crosswind = 0.0
	_wheel.reset(wheel_radius)
	_restore_riding()
	reset_physics_interpolation()
	ride_reset.emit()
