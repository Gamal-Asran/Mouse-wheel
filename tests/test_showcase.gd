extends GutTest

const Rider = preload("res://entities/rider/rider.gd")
const Trial = preload("res://levels/ride_trial/ride_trial.gd")

var _trial: Trial
var _rider: Rider


func _spawn() -> void:
	_trial = preload("res://levels/ride_trial/ride_trial.tscn").instantiate()
	add_child_autofree(_trial)
	_rider = _trial.get_node("Rider")
	await wait_physics_frames(6)


func test_play_enables_controls_after_the_camera_arrives() -> void:
	var entry: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var game: Node = entry.instantiate()
	add_child_autofree(game)
	var rider: Rider = game.trial.get_node("Rider")
	var camera: Camera3D = rider.get_node("FollowCamera")
	var start: Transform3D = camera.transform
	Input.action_press(&"ride_forward")
	await wait_physics_frames(12)
	assert_eq(rider.state, Rider.State.IDLE)
	assert_false(rider.controls_enabled)
	assert_eq(rider.velocity.z, 0.0)
	assert_false(game.trial.get_node("Controls").visible)
	game.menu.play.pressed.emit()
	await wait_physics_frames(22)
	assert_false(camera.transform.is_equal_approx(start))
	assert_false(rider.controls_enabled)
	await wait_physics_frames(46)
	Input.action_release(&"ride_forward")
	assert_true(rider.controls_enabled)
	assert_true(game.trial.get_node("Controls").visible)
	assert_lt(rider.velocity.z, -0.2)
	assert_false(is_instance_valid(game.menu))


func test_void_triggers_salute_and_reset_clears_it() -> void:
	await _spawn()
	_rider.fall_pose = Rider.FallPose.SALUTE
	watch_signals(_rider)
	_rider.position.x = 7.0
	await wait_physics_frames(37)
	assert_eq(_rider.state, Rider.State.SALUTE_FALL)
	assert_signal_emit_count(_rider, "salute_fall_started", 1)
	var mouse: Node3D = _rider.get_node("Mouse")
	assert_gt(mouse._salute, 0.95)
	assert_eq(mouse.get_node("LeftStep").position, mouse._left_rest)
	assert_eq(mouse.get_node("RightStep").position, mouse._right_rest)
	assert_true(mouse.get_node("Mousey").basis.is_equal_approx(mouse._rest.basis))
	assert_gt(mouse._wrists[1].position.y, 2.0)
	assert_lt(mouse._wrists[0].position.y, 1.4)
	await wait_physics_frames(50)
	assert_eq(_rider.state, Rider.State.IDLE)
	assert_eq(_rider.get_node("Mouse")._salute, 0.0)


func test_crumbs_only_burst_on_takeoff_and_touchdown() -> void:
	await _spawn()
	watch_signals(_rider)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(18)
	Input.action_release(&"ride_forward")
	assert_eq(_rider.sugar.get_child_count(), 0)
	assert_eq(_rider.sugar.last_count, 0)
	Input.action_press(&"ride_jump")
	await wait_physics_frames(3)
	Input.action_release(&"ride_jump")
	await wait_physics_frames(2)
	var light: int = _rider.sugar.last_count
	assert_between(light, 1, 2)
	assert_signal_emit_count(_rider, "jump_released", 1)
	await wait_physics_frames(48)
	assert_signal_emit_count(_rider, "landed", 1)
	var soft: int = _rider.sugar.last_count
	assert_between(soft, 1, 4)
	Input.action_press(&"ride_jump")
	await wait_physics_frames(42)
	assert_eq(_rider.sugar.get_child_count(), 0)
	Input.action_release(&"ride_jump")
	await wait_physics_frames(2)
	assert_gt(_rider.sugar.last_count, light)
	assert_eq(_rider.sugar.last_count, _rider.sugar_max_jump_count)
	await wait_physics_frames(89)
	assert_gt(_rider.sugar.last_count, soft)
	assert_signal_emit_count(_rider, "landed", 2)
	assert_signal_not_emitted(_rider, "salute_fall_started")


func test_speeder_clamps_and_cannot_stack() -> void:
	await _spawn()
	_rider.position = Vector3(0, 1.3, -23)
	await wait_physics_frames(40)
	_rider.drive.boost_max_speed = 7.0
	watch_signals(_rider)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(45)
	Input.action_release(&"ride_forward")
	assert_signal_emit_count(_rider, "boost_triggered", 1)
	assert_almost_eq(_rider.velocity.length(), 7.0, 0.02)
	assert_false(_rider.boost(Vector3.FORWARD))
	assert_signal_emit_count(_rider, "boost_triggered", 1)


func test_default_shrug_keeps_the_original_arm_lengths() -> void:
	await _spawn()
	_rider.position.x = 8
	await wait_physics_frames(52)
	var mouse: Node3D = _rider.get_node("Mouse")
	assert_eq(_rider.state, Rider.State.SALUTE_FALL)
	assert_eq(mouse._paws.shrug, 1.0)
	var skeleton: Skeleton3D = mouse._arms.get_skeleton()
	for i: int in 2:
		assert_eq(skeleton.get_bone_pose_position(mouse._elbows[i]), mouse._elbow_rest[i])
		assert_gt(absf(mouse._wrists[i].position.x), 0.33)
	assert_eq(skeleton.get_bone_pose_position(mouse._right_hand), mouse._hand_rest)
