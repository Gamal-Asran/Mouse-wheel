extends GutTest

const Trial = preload("res://levels/ride_trial/ride_trial.gd")
const Lane = preload("res://levels/ride_trial/practice_lane.gd")
var trial: Trial


func before_each() -> void:
	trial = preload("res://levels/ride_trial/practice_world.tscn").instantiate() as Trial
	add_child_autofree(trial)
	await wait_physics_frames(6)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await wait_physics_frames(2)
	event.pressed = false
	Input.parse_input_event(event)
	await wait_physics_frames(6)


func test_each_practice_shortcut_starts_on_solid_ground() -> void:
	for i: int in Lane.STATIONS.size():
		if i > 0:
			await _key(KEY_P)
		assert_true(trial._rider.is_on_floor(), Lane.STATIONS.values()[i])
		assert_almost_eq(trial._rider.position.x, -5.0 - float(Lane.STATIONS.keys()[i]), 0.01)
	await _key(KEY_T)
	assert_true(trial._rider.is_on_floor())
	await _key(KEY_R)
	assert_almost_eq(trial._rider.position.x, 0.0, 0.05)
	assert_eq(trial._cleared, 0)


func test_caramel_slows_and_belt_accelerates() -> void:
	trial.start_practice(1)
	await wait_physics_frames(6)
	Input.action_press("ride_forward")
	await wait_physics_frames(79)
	assert_almost_eq(-trial._rider.velocity.x, 5.0, 0.1)
	await wait_physics_frames(84)
	assert_gt(-trial._rider.get_real_velocity().x, 9.0)
	Input.action_release("ride_forward")


func test_gate_and_ferry_move_and_fork_has_a_real_gap() -> void:
	var lane: Lane = trial._lane
	var gate: float = lane._gate.position.z
	var ferry: float = lane._ferry.position.z
	await wait_physics_frames(24)
	assert_gt(absf(lane._gate.position.z - gate), 1.0)
	assert_gt(absf(lane._ferry.position.z - ferry), 0.3)
	var space := lane.get_world_3d().direct_space_state
	for offset: float in [-2.6, 0.0, 1.9]:
		var point := lane.to_global(Vector3(127, 0, offset))
		var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point + Vector3.DOWN)
		assert_eq(space.intersect_ray(ray).is_empty(), is_zero_approx(offset))
