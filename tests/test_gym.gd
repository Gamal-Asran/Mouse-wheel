extends GutTest

const Trial = preload("res://levels/ride_trial/ride_trial.gd")
const Gym = preload("res://levels/ride_trial/gym/gym.gd")

var trial: Trial


func before_each() -> void:
	var preview := preload("res://levels/ride_trial/gym/preview.tscn").instantiate()
	add_child_autofree(preview)
	trial = preview.get_node("RideTrial")
	await wait_physics_frames(5)


func _key(key: Key) -> void:
	var input := InputEventKey.new()
	input.physical_keycode = key
	input.pressed = true
	Input.parse_input_event(input)
	await wait_physics_frames(2)
	input.pressed = false
	Input.parse_input_event(input)
	await wait_physics_frames(3)


func test_gym_navigation_and_reset() -> void:
	assert_eq(trial._gym.index, 0)
	await _key(KEY_B)
	assert_eq(trial._gym.index, Gym.TRIALS.size() - 1)
	await _key(KEY_G)
	assert_eq(trial._gym.index, 0)
	for key: Key in [KEY_1, KEY_2, KEY_3, KEY_4]:
		await _key(key)
		assert_eq(trial._gym.index, key - KEY_1)
	var first_id: int = trial._gym.get_instance_id()
	await _key(KEY_T)
	assert_ne(trial._gym.get_instance_id(), first_id)
	assert_eq(trial._gym.index, 3)
	trial._rider.position.y = -10
	await wait_physics_frames(6)
	assert_eq(trial._gym.index, 3)
	assert_true(trial._rider.is_on_floor())
	await _key(KEY_R)
	assert_null(trial._gym)
	assert_false(trial._rider.retry_action.is_valid())
	assert_true(trial._lane.get_node("FinishSign").visible)
	assert_almost_eq(trial._rider.position.x, 0.0, 0.05)


func test_all_starts_have_support_and_one_active_trial() -> void:
	for i: int in Gym.TRIALS.size():
		trial.start_gym(i)
		await wait_physics_frames(6)
		assert_true(trial._rider.is_on_floor(), Gym.TRIALS[i])
		assert_false(trial._gym.complete)
		assert_eq(trial._rider.hazard_hit.get_connections().size(), 1)


func test_launch_and_airborne_hoop_boost() -> void:
	watch_signals(trial._rider)
	Input.action_press("ride_forward")
	await wait_physics_frames(157)
	Input.action_release("ride_forward")
	assert_signal_emit_count(trial._rider, "boost_triggered", 1)
	assert_false(trial._rider.is_on_floor())
	assert_gt(-trial._rider.velocity.x, 10.5)
	assert_lt(trial._rider.velocity.y, 0.0)
	await wait_physics_frames(35)
	assert_true(trial._rider.is_on_floor())


func test_barrel_rotation_is_continuous_past_quarter_turn() -> void:
	trial.start_gym(2)
	var gym := trial._gym
	gym.elapsed = 2.87
	var barrel: AnimatableBody3D = gym.find_children("*", "AnimatableBody3D", false, false)[0]
	await wait_physics_frames(12)
	var axis: Vector3 = barrel.basis.y
	await wait_physics_frames(1)
	assert_lt(axis.angle_to(barrel.basis.y), 0.04)
	assert_gt(axis.angle_to(barrel.basis.y), 0.001)


func test_activated_tiles_fall_then_retry_restores_them() -> void:
	trial.start_gym(3)
	await wait_physics_frames(4)
	trial._rider.global_position = trial._gym.to_global(Vector3(9, 0.02, 0))
	await wait_physics_frames(12)
	var tile: AnimatableBody3D = trial._gym.find_children("*", "AnimatableBody3D", false, false)[0]
	assert_true(tile.has_meta("drop"))
	assert_almost_eq(tile.position.y, 0.0, 0.02)
	await wait_physics_frames(56)
	assert_lt(tile.position.y, -1.0)
	await _key(KEY_T)
	var restored: AnimatableBody3D = (
		trial._gym.find_children("*", "AnimatableBody3D", false, false)[0]
	)
	assert_false(restored.has_meta("drop"))
	assert_almost_eq(restored.position.y, 0.0, 0.02)
