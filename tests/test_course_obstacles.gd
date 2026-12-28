extends GutTest

const Trial = preload("res://levels/ride_trial/ride_trial.gd")
const Dance = preload("res://entities/rider/victory_dance.gd")
const LEVELS := [
	preload("res://levels/courses/wood.tscn"),
	preload("res://levels/courses/ice.tscn"),
	preload("res://levels/courses/time_attack.tscn"),
]


func test_main_courses_exclude_practice_and_spin_in_the_marked_direction() -> void:
	for level: PackedScene in LEVELS:
		var trial: Trial = level.instantiate()
		add_child(trial)
		assert_false(trial.has_node("PracticeLane"))
		assert_false(trial.has_node("Platforms"))
		assert_null(trial._lane)
		var spin := trial._course.track.spinner
		var initial := spin.speed
		for rate: float in [initial, -initial, 0.0]:
			spin.speed = rate
			var angle := spin.rotor.rotation.x
			spin.advance(trial._rider, 0.1)
			assert_almost_eq(spin.rotor.rotation.x - angle, rate * 0.1, 0.001)
			assert_almost_eq(spin.constant_angular_velocity.dot(spin.global_basis.x), rate, 0.001)
			assert_eq(spin.arrows.visible, rate != 0)
			if rate != 0:
				var tangent := spin.constant_angular_velocity.cross(spin.rotor.global_basis.y)
				assert_gt(tangent.dot(spin.arrows.global_basis.z), 0.0)
		trial.free()


func test_new_tubes_launch_to_both_sides_and_freeze_the_clock() -> void:
	for level: PackedScene in [LEVELS[1], LEVELS[2]]:
		var trial: Trial = level.instantiate()
		add_child(trial)
		var rider := trial._rider
		var course := trial._course
		await wait_physics_frames(4)
		for side: float in [-1, 1]:
			rider.reset_at(trial._start)
			var spin := course.track.spinner
			var half := 3.5 if level == LEVELS[1] else 3.0
			rider.global_position = spin.to_global(Vector3(-half - 1.4, -2.46, 2.4 * side))
			rider.velocity = spin.global_basis.x * 8
			rider.drive.speed = 8
			course._previous = course.to_local(rider.global_position)
			Input.action_press(&"ride_forward")
			await wait_physics_frames(20)
			Input.action_release(&"ride_forward")
			assert_eq(rider.state, rider.State.BARREL_FLIGHT)
			assert_gt(rider.velocity.x * side, 22.0)
			var elapsed := course.elapsed
			await wait_physics_frames(5)
			assert_eq(course.elapsed, elapsed)
		trial.free()


func test_precision_ring_has_the_original_reactions_on_every_course() -> void:
	for level: PackedScene in LEVELS:
		var trial: Trial = level.instantiate()
		add_child(trial)
		var ring := trial._course.track.precision_ring
		var rider := trial._rider
		for high: bool in [false, true]:
			rider.reset_at(trial._start)
			rider.global_position = ring.to_global(Vector3(0, 0 if high else -1.86, 0.61))
			rider.velocity = -ring.global_basis.z * 8
			ring._check_pass(rider, ring._top if high else ring._bottom)
			assert_eq(
				rider.state, rider.State.RIM_HANG_TOP if high else rider.State.RIM_HANG_BOTTOM
			)
		rider.reset_at(trial._start)
		rider.global_position = ring.to_global(Vector3(0, -0.64, 0.6))
		rider.velocity = -ring.global_basis.z * 8
		ring._check_pass(rider, ring._ears)
		assert_eq(rider.state, rider.State.EAR_DUCK)
		rider.global_position = ring.to_global(Vector3(0, -0.38, 0.6))
		ring._check_pass(rider, ring._head)
		assert_eq(rider.state, rider.State.HEAD_BONK_STAGGER)
		trial.free()


func test_victories_use_distinct_moves_and_retry_restores_the_rig() -> void:
	for index: int in LEVELS.size():
		var trial: Trial = LEVELS[index].instantiate()
		add_child(trial)
		trial._rider.finish()
		trial._show_finish(24)
		assert_eq(trial._routine, index)
		var mouse := trial._rider._mouse
		mouse.celebrate(1.0, trial._routine)
		match index:
			Dance.Routine.WOOD:
				assert_false(mouse._ride_bones.is_empty())
			Dance.Routine.MACARENA:
				assert_lt(mouse._wrists[0].position.z, -0.3)
				for turn: int in range(1, 5):
					mouse.celebrate(16 * Dance.BEAT * turn, trial._routine)
					assert_almost_eq(mouse._moves.turn, PI / 2 * turn, 0.001)
			Dance.Routine.CLOCK:
				assert_gt(mouse._right_step.position.y, mouse._left_step.position.y)
		trial._rider.reset_at(trial._start)
		assert_eq(mouse.transform, Transform3D.IDENTITY)
		assert_eq(mouse._arms.influence, 0.0)
		assert_eq(mouse._paws.palms, 0.0)
		trial.free()
