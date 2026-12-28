extends GutTest

const Rider = preload("res://entities/rider/rider.gd")
const Balance = preload("res://entities/rider/balance.gd")

var _rider: CharacterBody3D
var _trial: Node3D


func before_each() -> void:
	_trial = preload("res://levels/ride_trial/ride_trial.tscn").instantiate() as Node3D
	add_child_autofree(_trial)
	_rider = _trial.get_node("Rider") as CharacterBody3D
	await wait_physics_frames(5)


func test_trial_spawns_the_rider_on_the_launch_deck() -> void:
	assert_eq(_trial.get_node("Platforms").get_child_count(), 5)
	assert_true(_rider.is_on_floor())
	assert_not_null(_trial.get_viewport().get_camera_3d())


func test_rider_rolls_and_brakes_on_the_launch_deck() -> void:
	var wheel: Node3D = _rider.get_node("Wheel")
	Input.action_press(&"ride_forward")
	await wait_physics_frames(46)
	Input.action_release(&"ride_forward")
	assert_lt(_rider.position.z, 2.0, "The rider advances toward the first gap.")
	assert_true(_rider.is_on_floor())
	assert_gt(absf(wheel.rotation.x), 0.01, "The wheel spins as the rider moves.")

	await wait_physics_frames(30)
	assert_almost_eq(_rider.velocity.z, 0.0, 0.001)
	assert_true(_rider.is_on_floor())


func test_shift_accelerates_alone_and_with_forward() -> void:
	_set_physical_key(KEY_SHIFT, true)
	await wait_physics_frames(24)
	assert_gt(-_rider.velocity.z, 4.5)
	_set_physical_key(KEY_W, true)
	await wait_physics_frames(25)
	assert_almost_eq(-_rider.velocity.z, 10.0, 0.01)
	_set_physical_key(KEY_SHIFT, false)
	await wait_physics_frames(14)
	assert_almost_eq(-_rider.velocity.z, 8.0, 0.01)
	_set_physical_key(KEY_W, false)


func test_holding_space_charges_a_higher_jump_on_release() -> void:
	var meter: ProgressBar = _trial.get_node("Controls/Center/Panel/Rows/JumpCharge")
	_set_physical_key(KEY_SPACE, true)
	await wait_physics_frames(3)
	assert_true(_rider.is_on_floor())
	assert_between(meter.value, 0.0, 0.2)

	_set_physical_key(KEY_SPACE, false)
	await wait_physics_frames(2)
	var hop_velocity: float = _rider.velocity.y
	assert_gt(hop_velocity, 0.0)
	assert_eq(meter.value, 0.0)

	await wait_physics_frames(55)
	assert_true(_rider.is_on_floor())
	_set_physical_key(KEY_SPACE, true)
	await wait_physics_frames(49)
	assert_true(_rider.is_on_floor(), "Holding a full charge does not take off.")
	assert_eq(meter.value, 1.0)

	_set_physical_key(KEY_SPACE, false)
	await wait_physics_frames(2)
	assert_gt(_rider.velocity.y, hop_velocity + 2.0)
	assert_eq(meter.value, 0.0)


func test_rider_steers_and_manual_reset_restores_the_spawn() -> void:
	var spawn: Vector3 = _rider.position
	Input.action_press(&"ride_forward")
	Input.action_press(&"ride_right")
	await wait_physics_frames(40)
	Input.action_release(&"ride_forward")
	Input.action_release(&"ride_right")
	assert_gt(_rider.position.x, spawn.x + 0.4)

	var reset_event: InputEventAction = InputEventAction.new()
	reset_event.action = &"ride_reset"
	reset_event.pressed = true
	Input.parse_input_event(reset_event)
	await wait_physics_frames(5)
	reset_event.pressed = false
	Input.parse_input_event(reset_event)

	assert_almost_eq(_rider.position, spawn, Vector3.ONE * 0.05)
	assert_true(_rider.is_on_floor())


func test_falling_into_the_void_restores_the_spawn() -> void:
	var spawn: Vector3 = _rider.position
	_rider.position.x = 8.0
	await wait_physics_frames(28)
	assert_lt(_rider.position.y, spawn.y - 0.4, "The cloud void has no collision floor.")

	await wait_physics_frames(70)
	assert_almost_eq(_rider.position, spawn, Vector3.ONE * 0.05)
	assert_true(_rider.is_on_floor())


func _set_physical_key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.shift_pressed = code == KEY_SHIFT and pressed
	Input.parse_input_event(event)


func test_half_charge_clears_both_tubes_but_straight_driving_fails() -> void:
	Input.action_press(&"ride_forward")
	for launch: float in [-3.35, -14.5, -30.0, -43.0]:
		var distance: float = 2.7 if launch in [-14.5, -43.0] else 0.42
		await _drive_to(launch + distance)
		_set_physical_key(KEY_SPACE, true)
		await _drive_to(launch)
		_set_physical_key(KEY_SPACE, false)
	await wait_physics_frames(75)
	assert_lt(_rider.position.z, -50.25)
	assert_true(_rider.is_on_floor())
	var label: Label = _trial.get_node("Controls/Center/Panel/Rows/Keys")
	assert_true(label.text.contains("Turn right"))
	await wait_physics_frames(78)
	Input.action_release(&"ride_forward")
	assert_lt(_rider.position.y, -0.15)


func _drive_to(z: float) -> void:
	for frame: int in 130:
		if _rider.position.z <= z:
			return
		await get_tree().physics_frame
	fail_test("Did not reach %s" % z)


func test_low_and_high_jumps_knock_mousey_off_and_restart() -> void:
	var spawn: Vector3 = _rider.position
	var visual: Node3D = _rider.get_node("Mouse")
	var wheel: Node3D = _rider.get_node("Wheel")
	for charge_frames: int in [3, 42]:
		_rider.position = Vector3(0, 0.01, -9.5)
		await wait_physics_frames(4)
		Input.action_press(&"ride_forward")
		await wait_physics_frames(64 - charge_frames)
		_set_physical_key(KEY_SPACE, true)
		await wait_physics_frames(charge_frames)
		_set_physical_key(KEY_SPACE, false)
		await wait_physics_frames(37)
		Input.action_release(&"ride_forward")
		assert_gt(visual.position.distance_to(wheel.position), 0.65)
		var expected: Rider.State = (
			Rider.State.RIM_HANG_TOP if charge_frames > 30 else Rider.State.RIM_HANG_BOTTOM
		)
		assert_eq(_rider.state, expected)
		assert_eq(visual._salute, 0.0)
		assert_lt(wheel.position.z, -0.5)
		await wait_physics_frames(55)
		assert_eq(_rider.state, expected)
		assert_gt(visual._arms.influence, 0.95)
		assert_lt(wheel.position.y, -1.0)
		await wait_physics_frames(97)
		assert_lt(visual.position.y, -0.25)
		await wait_physics_frames(50)
		assert_almost_eq(_rider.position, spawn, Vector3.ONE * 0.05)
		assert_false(_rider.is_crashing())
		assert_eq(visual.transform, Transform3D.IDENTITY)
		assert_eq(wheel.position, Vector3(0, 0.52, 0))


func test_doughnut_compresses_while_rolling_and_rebounds() -> void:
	var pastry: Node3D = _rider.get_node("Wheel")
	var foot: Node3D = _rider.get_node("Mouse/LeftStep")
	Input.action_press(&"ride_forward")
	_set_physical_key(KEY_SPACE, true)
	await wait_physics_frames(41)
	assert_lt(pastry.position.y, 0.45)
	assert_almost_eq(_rider.get_node("Mouse").position.y, 2.0 * (pastry.position.y - 0.52), 0.001)
	assert_lt(foot.position.x, -0.17)
	assert_lt(_rider.velocity.z, -3.0)
	Input.action_release(&"ride_forward")
	_set_physical_key(KEY_SPACE, false)
	await wait_physics_frames(22)
	assert_gt(pastry.position.y, 0.51)
	assert_gt(foot.position.x, -0.12)


func test_bridge_wind_pushes_a_fast_wheel_off_line() -> void:
	_rider.position = Vector3(5, 0.01, -54.75)
	_rider.rotation.y = -PI / 2
	_trial.set("_cleared", 2)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(110)
	Input.action_release(&"ride_forward")
	assert_gt(_rider.position.z, -53.6)


func test_finish_requires_stopping_on_the_deck() -> void:
	_trial.set("_cleared", 2)
	_rider.position = Vector3(4.5, 0.05, -92)
	_rider.velocity = Vector3(-5, 0, 0)
	_rider.rotation.y = PI / 2
	Input.action_press(&"ride_forward")
	await wait_physics_frames(12)
	assert_false(_trial.get("_finished"))
	Input.action_release(&"ride_forward")
	await wait_physics_frames(24)
	assert_true(_trial.get("_finished"))


func test_mouse_and_wheel_are_independent_scenes() -> void:
	var mouse: Node3D = _rider.get_node("Mouse")
	var wheel: Node3D = _rider.get_node("Wheel")
	assert_eq(mouse.scene_file_path, "res://entities/rider/mouse.tscn")
	assert_eq(wheel.scene_file_path, "res://entities/rider/wheel.tscn")
	Input.action_press(&"ride_forward")
	Input.action_press(&"ride_right")
	await wait_physics_frames(27)
	Input.action_release(&"ride_forward")
	Input.action_release(&"ride_right")
	assert_gt(mouse.rotation.z, 0.01)
	assert_almost_eq(mouse.rotation.x, 0.0, 0.001)
	assert_lt(wheel.basis.x.y, -0.01)
	assert_gt(absf(wheel.basis.y.z), 0.1)


func _tip_on_fast_turn() -> void:
	var label: Label = _trial.get_node("Controls/Center/Panel/Rows/Keys")
	Input.action_press(&"ride_forward")
	await wait_physics_frames(37)
	Input.action_press(&"ride_right")
	await wait_physics_frames(28)
	Input.action_release(&"ride_right")
	assert_true(label.text.contains("Balance left"))
	# Start the skid near the lip without driving a full U-turn off the test deck.
	_rider.position.z -= 1.25
	_rider.balance.bank = 1.0
	_rider.balance.rate = 1.0
	await wait_physics_frames(27)
	Input.action_release(&"ride_forward")
	assert_true(_rider.is_crashing())
	assert_true(label.text.contains("Lost balance"))
	await wait_physics_frames(27)
	var wheel: Node3D = _rider.get_node("Wheel")
	var mouse: Node3D = _rider.get_node("Mouse")
	assert_gt(absf(wheel.basis.x.y), 0.99)
	assert_almost_eq(mouse.position.x, wheel.position.x, 0.06)
	assert_false(label.text.contains("Restarting"))


func test_skid_over_the_edge_resets_only_after_the_dive() -> void:
	var spawn: Vector3 = _rider.position
	await _tip_on_fast_turn()
	var wheel: Node3D = _rider.get_node("Wheel")
	var mouse: Node3D = _rider.get_node("Mouse")
	assert_true(_rider.chase.over_edge)
	assert_lt((_rider.global_basis * _rider.chase.direction).z, -0.7)
	await wait_physics_frames(92)
	assert_lt(wheel.position.y, -0.2)
	assert_gt(mouse.position.y, -1.3)
	assert_gt((-mouse.basis.z).dot(_rider.chase.direction), 0.95)
	assert_true(_rider.is_crashing())
	await wait_physics_frames(49)
	assert_true(_rider.is_crashing())
	assert_lt(mouse.position.y, -0.5)
	await wait_physics_frames(50)
	assert_almost_eq(_rider.position, spawn, Vector3.ONE * 0.05)
	assert_eq(_rider.balance.bank, 0.0)


func test_supported_turn_remounts_and_restores_control() -> void:
	_rider.position.z += 2.0
	var camera: Camera3D = _rider.get_node("FollowCamera")
	var home: Transform3D = camera.transform
	await _tip_on_fast_turn()
	assert_false(_rider.chase.over_edge)
	var stopped: Vector3 = _rider.position
	var mouse: Node3D = _rider.get_node("Mouse")
	var wheel: Node3D = _rider.get_node("Wheel")
	await wait_physics_frames(33)
	assert_gt(mouse._paws.closure, 0.7)
	assert_gt(absf(wheel.basis.x.y), 0.99)
	await wait_physics_frames(40)
	assert_gt(mouse.position.y, 0.35)
	assert_lt(absf(wheel.basis.x.y), 0.25)
	await wait_physics_frames(50)
	assert_false(_rider.is_crashing())
	assert_null(_rider.chase)
	assert_eq(_rider.balance.bank, 0.0)
	assert_eq(_rider.balance.rate, 0.0)
	assert_almost_eq(_rider.position, stopped, Vector3.ONE * 0.01)
	assert_true(camera.transform.is_equal_approx(home))
	assert_eq(mouse._paws.closure, 0.0)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(15)
	Input.action_release(&"ride_forward")
	assert_lt(_rider.position.z, stopped.z - 0.1)


func test_remount_preserves_cleared_tube_and_route_hint() -> void:
	_rider.position = Vector3(0, 1.3, -23)
	await wait_physics_frames(40)
	var label: Label = _trial.get_node("Controls/Center/Panel/Rows/Keys")
	assert_true(label.text.contains("Tube 1"))
	_rider.crash(-1.0)
	await wait_physics_frames(170)
	assert_false(_rider.is_crashing())
	assert_true(label.text.contains("Tube 1"))
	assert_false(_trial._tubes[0].visible)
	assert_eq(_trial._tubes[0].collision_layer, 0)
	assert_lt(_rider.position.z, -22.0)


func test_manual_reset_interrupts_a_seated_recovery() -> void:
	var spawn: Vector3 = _rider.position
	_rider.position.z -= 2.0
	_rider.crash(1.0)
	await wait_physics_frames(77)
	assert_true(_rider.is_crashing())
	_set_physical_key(KEY_R, true)
	await wait_physics_frames(3)
	_set_physical_key(KEY_R, false)
	assert_false(_rider.is_crashing())
	assert_null(_rider.chase)
	assert_almost_eq(_rider.position, spawn, Vector3.ONE * 0.01)


func test_opposite_steering_recovers_from_a_fast_left_turn() -> void:
	Input.action_press(&"ride_forward")
	await wait_physics_frames(37)
	Input.action_press(&"ride_left")
	await wait_physics_frames(28)
	Input.action_release(&"ride_left")
	Input.action_release(&"ride_forward")
	assert_lt(_rider.balance.bank, -0.35)
	assert_gt(_rider.get_node("Wheel").basis.x.y, 0.25)
	assert_lt(_rider.get_node("Mouse").rotation.z, -0.15)
	Input.action_press(&"ride_right")
	await wait_physics_frames(10)
	Input.action_release(&"ride_right")
	await wait_physics_frames(52)
	assert_false(_rider.is_crashing())
	assert_true(_rider.is_on_floor())
	assert_lt(absf(_rider.balance.bank), 0.08)


func test_slow_turns_stay_balanced_and_fast_turns_tip_both_ways() -> void:
	var state: Balance = Balance.new()
	for side: float in [-1.0, 1.0]:
		state.reset()
		for frame: int in 180:
			state.advance(side, 0.4, 0.0, true, 1.0 / 60.0)
		assert_lt(absf(state.bank), 0.25)
		for frame: int in 100:
			state.advance(side, 1.0, 0.0, true, 1.0 / 60.0)
		assert_eq(state.bank, side)

	state.reset()
	for frame: int in 40:
		state.advance(1, 1, 0, true, 1.0 / 60)
	assert_between(state.bank, Balance.WARNING, Balance.TIP)
	for frame: int in 90:
		state.advance(0, 1, 0, true, 1.0 / 60)
	assert_lt(absf(state.bank), 0.05)


func test_charge_lifts_both_feet_then_curls_fingers_before_launch() -> void:
	var mouse: Node3D = _rider.get_node("Mouse")
	var left: Marker3D = mouse.get_node("LeftStep")
	var right: Marker3D = mouse.get_node("RightStep")
	var sk: Skeleton3D = mouse.find_child("Skeleton3D", true, false)
	var finger: int = sk.find_bone("mixamorig_LeftHandIndex2_016")
	var hips: int = sk.find_bone("mixamorig_Hips_01")
	var open: Quaternion = sk.get_bone_pose_rotation(finger)
	_set_physical_key(KEY_SPACE, true)
	await wait_physics_frames(7)
	assert_gt(left.position.y, 1.20)
	assert_gt(right.position.y, 1.20)
	assert_true(_rider.is_on_floor())
	await wait_physics_frames(34)
	assert_gt(sk.get_bone_pose_rotation(finger).angle_to(open), 0.3)
	assert_lt(left.position.y, 1.04)
	var pose: Quaternion = sk.get_bone_pose_rotation(hips)
	await wait_physics_frames(9)
	assert_gt(sk.get_bone_pose_rotation(hips).angle_to(pose), 0.01)
	assert_true(_rider.is_on_floor())
	_set_physical_key(KEY_SPACE, false)
	await wait_physics_frames(26)
	assert_lt(sk.get_bone_pose_rotation(finger).angle_to(open), 0.03)
