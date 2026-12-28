extends GutTest

const Rider = preload("res://entities/rider/rider.gd")
const TUNNEL_COINS := 2  # One on the approach and one inside the tube.

var _rider: CharacterBody3D
var _trial: Node3D


func before_each() -> void:
	_trial = preload("res://levels/ride_trial/ride_trial.tscn").instantiate() as Node3D
	add_child_autofree(_trial)
	_rider = _trial.get_node("Rider") as CharacterBody3D
	await wait_physics_frames(5)


func _set_physical_key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.shift_pressed = code == KEY_SHIFT and pressed
	Input.parse_input_event(event)


func _tunnel_jump(frames: int) -> void:
	_rider.position = Vector3(0, 1.3, -23)
	await wait_physics_frames(3)
	_rider.position = Vector3(0, 0.01, -38.0)
	await wait_physics_frames(5)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(64 - frames)
	_set_physical_key(KEY_SPACE, true)
	await wait_physics_frames(frames)
	_set_physical_key(KEY_SPACE, false)


func test_tunnel_floor_supports_the_wheel_and_allows_driving() -> void:
	var tunnel: StaticBody3D = _trial._tubes[1]
	assert_gt(tunnel.length, _trial._tubes[0].length)
	assert_gt(tunnel.opening_radius, _trial._tubes[0].opening_radius)
	for zone: String in ["TopRimGrabZone", "BottomRimGrabZone", "HeadBonkZone", "EarProximityZone"]:
		assert_true(tunnel.get_node(zone) is Area3D)
	_rider.position = Vector3(0, 1.3, -23)
	await wait_physics_frames(3)
	_rider.position = tunnel.position + Vector3(0, -1.25, 1)
	await wait_physics_frames(28)
	assert_true(_rider.is_on_floor())
	assert_eq(_rider.state, Rider.State.IDLE)
	var start: float = _rider.position.z
	Input.action_press(&"ride_forward")
	await wait_physics_frames(28)
	Input.action_release(&"ride_forward")
	assert_lt(_rider.position.z, start - 0.6)
	assert_true(_rider.is_on_floor())
	assert_false(_rider.is_crashing())


func test_ear_clearance_releases_after_the_exit() -> void:
	await _tunnel_jump(25)
	await wait_physics_frames(22)
	var mouse: Node3D = _rider.get_node("Mouse")
	assert_eq(_rider.state, Rider.State.EAR_DUCK)
	assert_gt(mouse._skin.get_blend_shape_value(0), 0.9)
	assert_gt(mouse._skin.get_blend_shape_value(1), 0.9)
	assert_gt(mouse._arms.influence, 0.9)
	await wait_physics_frames(48)
	Input.action_release(&"ride_forward")
	assert_eq(_rider.state, Rider.State.RIDE)
	assert_eq(mouse._skin.get_blend_shape_value(0), 0.0)
	assert_false(_rider.is_crashing())


func test_bonk_then_stop_flattens_once_and_recovers_in_tunnel() -> void:
	await _tunnel_jump(30)
	await wait_physics_frames(25)
	assert_eq(_rider.state, Rider.State.HEAD_BONK_STAGGER)
	assert_null(_rider.hang)
	Input.action_release(&"ride_forward")
	await wait_physics_frames(9)
	assert_eq(_rider.state, Rider.State.UNSTABLE_RIDE)
	await wait_physics_frames(40)
	assert_eq(_rider.state, Rider.State.ONE_LEG_BALANCE)
	assert_eq(_trial.points, TUNNEL_COINS)
	var wheel: Node3D = _rider.get_node("Wheel")
	var mouse: Node3D = _rider.get_node("Mouse")
	assert_gt(absf(wheel.basis.x.y), 0.88)
	var foot: Marker3D = mouse.get_node("RightStep" if wheel.position.x > 0 else "LeftStep")
	assert_almost_eq((mouse.transform * foot.position).y, wheel.position.y * 2 + 0.077, 0.02)
	await wait_physics_frames(65)
	assert_eq(_rider.state, Rider.State.DONUT_FLATTEN_SIT)
	assert_eq(_trial.points, TUNNEL_COINS - _rider.unstable_flatten_penalty)
	assert_lt(_rider.get_node("Wheel").position.y, 0.15)
	await wait_physics_frames(76)
	assert_eq(_trial.points, TUNNEL_COINS - _rider.unstable_flatten_penalty)
	assert_eq(_rider.state, Rider.State.IDLE)
	assert_true(_rider.is_on_floor())
	assert_almost_eq(_rider.get_node("Wheel").position.y, 0.52, 0.01)


func test_bonk_then_forward_jump_falls_short() -> void:
	await _tunnel_jump(30)
	await wait_physics_frames(34)
	assert_eq(_rider.state, Rider.State.UNSTABLE_RIDE)
	_set_physical_key(KEY_SPACE, true)
	await wait_physics_frames(4)
	_set_physical_key(KEY_SPACE, false)
	await wait_physics_frames(2)
	Input.action_release(&"ride_forward")
	assert_eq(_rider.state, Rider.State.WEAK_JUMP_FAIL)
	assert_lt(_rider.velocity.y, _rider.hop_speed)
	await wait_physics_frames(75)
	assert_lt(_rider.position.y, -0.5)
	assert_eq(_trial.points, TUNNEL_COINS)


func test_unstable_ride_lasts_through_exit_and_damps_out() -> void:
	await _tunnel_jump(30)
	await wait_physics_frames(45)
	assert_eq(_rider.state, Rider.State.UNSTABLE_RIDE)
	assert_lt(_rider.position.z, -48.15)
	assert_null(_rider.hang)
	await wait_physics_frames(46)
	Input.action_release(&"ride_forward")
	assert_eq(_rider.state, Rider.State.RIDE)
	assert_eq(_trial.points, TUNNEL_COINS)


func test_manual_reset_clears_hang_and_restores_camera_and_rig() -> void:
	var spawn: Vector3 = _rider.position
	var camera: Camera3D = _rider.get_node("FollowCamera")
	var home: Transform3D = camera.transform
	await _tunnel_jump(42)
	await wait_physics_frames(36)
	Input.action_release(&"ride_forward")
	assert_eq(_rider.state, Rider.State.RIM_HANG_TOP)
	var mouse: Node3D = _rider.get_node("Mouse")
	assert_gt(mouse._arms.influence, 0.9)
	_set_physical_key(KEY_R, true)
	await wait_physics_frames(8)
	_set_physical_key(KEY_R, false)
	assert_null(_rider.hang)
	assert_almost_eq(_rider.position, spawn, Vector3.ONE * 0.01)
	assert_eq(mouse._arms.influence, 0.0)
	assert_eq(_rider.get_node("Wheel").transform, Transform3D(Basis.IDENTITY, Vector3.UP * 0.52))
	assert_true(camera.transform.is_equal_approx(home))
	assert_eq(_trial.points, 0)


func test_idle_breathes_without_moving_the_rider_and_blends_out() -> void:
	var mouse: Node3D = _rider.get_node("Mouse")
	var spawn: Vector3 = _rider.position
	await wait_physics_frames(16)
	var pose: Transform3D = mouse.get_node("Mousey").transform
	await wait_physics_frames(16)
	assert_eq(_rider.state, Rider.State.IDLE)
	assert_false(pose.is_equal_approx(mouse.get_node("Mousey").transform))
	assert_almost_eq(_rider.position, spawn, Vector3.ONE * 0.01)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(20)
	Input.action_release(&"ride_forward")
	assert_eq(_rider.state, Rider.State.RIDE)
	assert_eq(mouse._idle, 0.0)


func test_one_leg_recovery_avoids_the_penalty() -> void:
	watch_signals(_rider)
	await _tunnel_jump(30)
	await wait_physics_frames(25)
	Input.action_release(&"ride_forward")
	await wait_physics_frames(45)
	assert_eq(_rider.state, Rider.State.ONE_LEG_BALANCE)
	assert_signal_emit_count(_rider, "one_leg_balance_started", 1)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(22)
	Input.action_release(&"ride_forward")
	assert_eq(_rider.state, Rider.State.RIDE)
	assert_signal_not_emitted(_rider, "penalty")
	assert_lt(_rider.velocity.z, 0.0)
