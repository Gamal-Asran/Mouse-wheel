extends GutTest

const Trial = preload("res://levels/ride_trial/ride_trial.gd")
const Course = preload("res://levels/courses/course.gd")
const WOOD = preload("res://levels/courses/wood.tscn")
const ICE = preload("res://levels/courses/ice.tscn")
const TIME_ATTACK = preload("res://levels/courses/time_attack.tscn")


func test_flat_ice_runway_stays_still_before_launch() -> void:
	var trial: Trial = ICE.instantiate()
	add_child_autofree(trial)
	var rider := trial._rider
	await wait_physics_frames(65)
	assert_gt(rider.get_floor_normal().y, 0.99)
	assert_almost_eq(rider.position.x, trial._start.origin.x, 0.01)
	assert_false(trial._course.running)
	assert_eq(rider._wheel._spin, 0.0)
	assert_eq(rider._mouse._step_weight, 0.0)


func test_ice_coasts_without_spinning_and_reverse_brakes_faster() -> void:
	var trial: Trial = ICE.instantiate()
	add_child_autofree(trial)
	await wait_physics_frames(5)
	var rider := trial._rider
	Input.action_press(&"ride_forward")
	await wait_physics_frames(80)
	Input.action_release(&"ride_forward")
	var full: float = -rider.velocity.z
	var spin: float = rider._wheel._spin
	var phase: float = rider._mouse._phase
	var start_z: float = rider.position.z
	Input.action_press(&"ride_right")
	await wait_physics_frames(12)
	Input.action_release(&"ride_right")
	var glide: float = -rider.velocity.z
	assert_between(full - glide, 0.02, 0.055)
	assert_lt(rider.position.z, start_z - 1.0)
	assert_almost_eq(rider.velocity.x, 0.0, 0.02)
	assert_eq(rider._wheel._spin, spin)
	assert_eq(rider._mouse._phase, phase)
	assert_eq(rider._mouse._step_weight, 0.0)
	assert_gt(rider._mouse._lean, 0.05)
	Input.action_press(&"ride_reverse")
	await wait_physics_frames(12)
	Input.action_release(&"ride_reverse")
	assert_gt(glide + rider.velocity.z, 2.0)


func test_opposite_steps_start_before_ice_reverses() -> void:
	var trial: Trial = ICE.instantiate()
	add_child_autofree(trial)
	var rider := trial._rider
	await wait_physics_frames(6)
	for direction: float in [1.0, -1.0]:
		rider.reset_at(trial._start)
		await wait_physics_frames(5)
		var action: StringName = &"ride_reverse" if direction > 0 else &"ride_forward"
		rider.velocity.z = -direction * 3.0
		await wait_physics_frames(3)
		Input.action_press(action)
		await wait_physics_frames(4)
		assert_gt(rider._wheel_speed * -direction, 0.0)
		assert_gt(rider._mouse._step_weight, 0.0)
		assert_lt(rider.velocity.z * direction, 0.0)
		await wait_physics_frames(23)
		assert_almost_eq(rider.velocity.z, 0.0, 0.01)
		assert_gt(rider._wheel_speed * -direction, 0.0)
		await wait_physics_frames(8)
		assert_gt(rider.velocity.z * direction, 0.1)
		Input.action_release(action)


func test_each_ring_pays_once_per_attempt() -> void:
	var trial: Trial = TIME_ATTACK.instantiate()
	add_child_autofree(trial)
	var course := trial._course
	course.advance(trial._start.origin, true, 0, 2)
	assert_eq(course.remaining, Course.START_TIME)
	course.advance(Vector3(0, 0, -6), true, 8, 5)
	assert_eq(course.remaining, 4.0)
	course.advance(Vector3(0, 0, -9), true, 8, 1)
	assert_eq(course.remaining, 4.0)
	assert_eq(course.collected, 1)
	course.advance(Vector3.ZERO, true, 3, 1)
	course.advance(Vector3(0, 0, -9), true, 8, 1)
	assert_eq(course.collected, 1)
	assert_eq(course.remaining, 2.0)
	course.advance(Vector3(2.25, 0, -28), true, 8, 1)
	assert_eq(course.collected, 2)
	assert_eq(course.remaining, 4.0)
	course.advance(Vector3(0, 0, -170), true, 10, 10)
	assert_false(course.won)
	assert_eq(course.remaining, 0.0)
	trial._rider.reset_at(trial._start)
	assert_eq(course.collected, 0)
	assert_eq(course.remaining, 4.0)
	course.advance(Vector3(0, 0, -9), true, 8, 1)
	assert_eq(course.collected, 1)


func test_fork_gates_share_a_reward_and_grazes_count() -> void:
	var trial: Trial = TIME_ATTACK.instantiate()
	add_child_autofree(trial)
	var track := trial._course._timed
	assert_eq(track.rings.size(), 11)
	assert_eq(track.crossings(Vector3(24, 0, 2), Vector3(27, 0, 2)), 0)
	assert_eq(track.crossings(Vector3(7, 0, 2), Vector3(9, 0, 2)), 1)
	assert_eq(track.crossings(Vector3(107, 2.1, -2.4), Vector3(109, 2.1, -2.4)), 1)
	assert_eq(track.crossings(Vector3(107, 0, 2.25), Vector3(109, 0, 2.25)), 0)
	track.reset_run()
	assert_true(track._high.visible)
	assert_true(track.rings[5].visible)


func test_clock_warning_stops_after_bonus_and_retry() -> void:
	var trial: Trial = TIME_ATTACK.instantiate()
	add_child_autofree(trial)
	var hud := trial._hud
	hud.display(trial.score, 3, 2)
	assert_eq(hud._last_beat, -1)
	hud.display(trial.score, 3.1, 1.9)
	assert_eq(hud._last_beat, 4)
	assert_true(hud._tick.playing)
	assert_gt(hud._left.get_theme_color("font_color").r, 0.95)
	hud.display(trial.score, 3.2, 4.8)
	assert_eq(hud._last_beat, -1)
	assert_eq(hud._left.get_theme_color("font_color"), hud.MINT)
	trial._rider.reset_at(trial._start)
	assert_false(hud._tick.playing)


func test_finish_advances_and_ice_requires_the_turn() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	var enter := InputEventAction.new()
	enter.action = &"ui_accept"
	enter.pressed = true
	trial._course.advance(trial._course.to_global(trial._course.track.finish), true, 8, 1)
	trial._unhandled_input(enter)
	assert_eq(trial.stage, Course.Stage.ICE)
	trial._course.advance(Vector3(0, 0, -81), true, 8, 1)
	assert_false(trial._course.won)
	trial._course.advance(
		trial._course.to_global(trial._course.track.finish + Vector3.BACK), true, 8, 1
	)
	assert_true(trial._course.won)
	trial._unhandled_input(enter)
	assert_eq(trial.stage, Course.Stage.TIME)
	assert_false(trial._course.running)


func test_select_and_keep_only_successful_personal_records() -> void:
	const Game = preload("res://ui/startup/game.gd")
	const Records = preload("res://ui/startup/records.gd")
	var path := "user://test_records_%d.cfg" % Time.get_ticks_usec()
	var game: Game = preload("res://ui/startup/game.tscn").instantiate()
	game.records = Records.new(path)
	add_child_autofree(game)
	game.menu._select.pressed.emit()
	assert_true(game.menu._levels.visible)
	assert_false(game.menu._levels.get_child(1).text.contains("PR"))
	game.menu._levels.get_child(1).pressed.emit()
	assert_eq(game.trial.stage, Course.Stage.ICE)
	await wait_physics_frames(70)
	assert_false(is_instance_valid(game.menu))
	assert_eq(game.records.best(Course.Stage.ICE), 0.0)
	game.trial.course_completed.emit(Course.Stage.ICE, 14.65)
	game.trial.course_completed.emit(Course.Stage.ICE, 16.0)
	var menu := Game.Menu.new()
	menu.records = Records.new(path)
	add_child_autofree(menu)
	assert_true(menu._levels.get_child(1).text.contains("PR  14.65 s"))
	assert_false(menu._levels.get_child(2).text.contains("PR"))
	menu.records.record(Course.Stage.ICE, 12.5)
	assert_eq(Records.new(path).best(Course.Stage.ICE), 12.5)
	menu.records.record(Course.Stage.ICE, 14.0, 1)
	menu.records.record(Course.Stage.ICE, 15.0, 4)
	assert_eq(Records.new(path).stars(Course.Stage.ICE), 5)
	assert_eq(Records.new(path).best(Course.Stage.ICE), 12.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_independent_stars_and_finish_bonus() -> void:
	const Score = preload("res://levels/courses/run_score.gd")
	var score := Score.new()
	score.reset(Course.Stage.WOOD)
	score.add(score.score_goal)
	score.finish(score.time_goal)
	assert_eq(score.stars, Score.CLEAN | Score.SCORE)
	score.reset(Course.Stage.ICE)
	score.flatten(10)
	score.finish(8)
	assert_eq(score.bonus, 5)
	assert_eq(score.points, -5)
	assert_eq(score.stars, Score.FAST)
	score.finish(1)
	assert_eq(score.points, -5)
	score.reset(Course.Stage.TIME)
	score.add(score.score_goal - 1)
	score.finish(score.time_goal - 1)
	assert_eq(score.stars, 7)


func test_coins_and_penalty_reset_with_attempt() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	trial._rider.position = trial._course.to_global(trial._course.track.coins[0] - Vector3.UP * 0.5)
	trial._collect()
	trial._collect()
	assert_eq(trial.points, 1)
	trial._rider.penalty.emit(10)
	assert_eq(trial.points, -9)
	assert_false(trial._keys.text.contains("Score"))
	trial._rider.reset_at(trial._start)
	assert_false(trial.score.flattened)
	assert_eq(trial.points, 0)
	trial._rider.position = trial._course.to_global(trial._course.track.coins[0] - Vector3.UP * 0.5)
	trial._collect()
	assert_eq(trial.points, 1)


func test_time_attack_pays_for_coin_and_ring_but_timeout_awards_no_stars() -> void:
	var trial: Trial = TIME_ATTACK.instantiate()
	add_child_autofree(trial)
	trial._rider.position = Vector3(0, 0, -8)
	trial._physics_process(1.0)
	assert_eq(trial.points, 3)
	assert_eq(trial._course.collected, 1)
	trial._physics_process(0.1)
	assert_eq(trial.points, 3)
	trial._rider.position = Vector3(2.25, 0, -28.1)
	trial._physics_process(0.5)
	assert_eq(trial._hud._extra_time.text, "+3 s")
	assert_true(trial._hud._extra_time.visible)
	assert_gt(trial._rider._cheer, 0.0)
	trial._physics_process(10.0)
	assert_true(trial._finished)
	assert_false(trial._course.won)
	assert_eq(trial.score.stars, 0)
	assert_null(trial._finish_screen)
	assert_not_null(trial._rider.timeout)
	await wait_physics_frames(115)
	assert_lt(trial._rider._wheel.position.y, 0.0)
	await wait_physics_frames(129)
	assert_null(trial._rider.timeout)
	assert_false(trial._finished)
	assert_eq(trial._course.collected, 0)


func test_finish_reveals_only_earned_stars_then_retries_and_advances() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	await wait_physics_frames(5)
	assert_gt(trial._hud._clock.global_position.x, get_viewport().size.x * 0.5)
	assert_lt(trial._hud._total.global_position.x, trial._hud._clock.global_position.x)
	assert_eq(trial._hud._total.text, "0")
	assert_false(trial._hud._clock.text.contains("/"))
	trial._rider.position = trial._course.to_global(trial._course.track.finish + Vector3.RIGHT)
	trial._course.elapsed = 10
	await wait_physics_frames(3)
	var result := trial._finish_screen
	assert_not_null(result)
	assert_false(trial._hud.visible)
	for star: Label in result.stars:
		assert_eq(star.text, "☆")
	await wait_physics_frames(106)
	assert_eq(result.stars[0].text, "★")
	assert_eq(result.stars[1].text, "★")
	assert_eq(result.stars[2].text, "☆")
	var mouse := trial._rider._mouse
	assert_false(mouse._ride_bones.is_empty())
	mouse.celebrate(4.5)
	assert_gt(mouse._left_step.position.y, mouse._right_step.position.y + 0.15)
	result.retry.pressed.emit()
	assert_true(mouse._ride_bones.is_empty())
	assert_eq(mouse._left_step.position, mouse._left_rest)
	assert_null(trial._finish_screen)
	assert_true(trial._hud.visible)
	assert_eq(trial.points, 0)
	assert_false(trial._finished)
	await wait_physics_frames(5)
	trial._rider.position = trial._course.to_global(trial._course.track.finish + Vector3.RIGHT)
	await wait_physics_frames(3)
	trial._finish_screen.next.pressed.emit()
	assert_eq(trial.stage, Course.Stage.ICE)
	assert_null(trial._finish_screen)
	assert_true(trial._hud.visible)


func test_falling_tiles_return_on_retry() -> void:
	var trial: Trial = TIME_ATTACK.instantiate()
	add_child_autofree(trial)
	var track := trial._course._timed
	var tile := track._tiles[0]
	trial._rider.position = tile.to_global(Vector3.UP * 0.02)
	await wait_physics_frames(53)
	assert_lt(tile.position.y, -0.5)
	trial._rider.reset_at(trial._start)
	await wait_physics_frames(3)
	assert_almost_eq(tile.position.y, 0.0, 0.01)
	assert_true(track.rings[0].visible)
	assert_eq(trial._course.collected, 0)


func test_rings_cover_both_routes_and_launch_across_the_gaps() -> void:
	var trial: Trial = TIME_ATTACK.instantiate()
	add_child_autofree(trial)
	var track := trial._course._timed
	var rider := trial._rider
	for i: int in track.rings.size():
		var ring := track.rings[i]
		var center := ring.position - Vector3.UP
		assert_eq(track.crossings(center - Vector3.RIGHT, center + Vector3.RIGHT), 1)
		assert_false(ring.visible)
		if i in [6, 7]:
			rider.position = track.to_global(center)
			rider.drive.speed = 8
			track.tick(rider, 1.0 / 60)
			assert_gt(rider.velocity.y, 4.0)
			assert_gt(-rider.velocity.z, 9.0)
	assert_false(track._high.visible)


func test_barrel_accepts_a_jump_but_reacts_to_a_rim_hit() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	await wait_physics_frames(5)
	var rider := trial._rider
	Input.action_press(&"ride_forward")
	rider.position = Vector3(0, -1.4, -55.4)
	rider.velocity = Vector3(0, 5, -8)
	rider.drive.speed = 8
	await wait_physics_frames(82)
	assert_true(rider.is_on_floor())
	assert_lt(rider.position.z, -65.0)
	assert_false(rider.is_crashing())
	Input.action_release(&"ride_forward")
	for side: float in [-1.0, 1.0]:
		rider.reset_at(trial._start)
		rider.position = Vector3(side * 2.4, -1.4, -55.4)
		rider.velocity = Vector3(0, 0, -8)
		rider.drive.speed = 8
		Input.action_press(&"ride_forward")
		await wait_physics_frames(20)
		Input.action_release(&"ride_forward")
		assert_eq(rider.state, rider.State.BARREL_FLIGHT)
		assert_gt(rider.velocity.x * side, 22.0)
		assert_gt(rider.velocity.y, 20.0)
		assert_lt(rider.velocity.z, -7.0)
		var points := trial.points
		await wait_physics_frames(245)
		assert_eq(rider.state, rider.State.BARREL_FLIGHT)
		assert_gt(rider.position.x * side, 65.0)
		assert_gt(rider.position.y, 20.0)
		assert_lt(absf(rider.velocity.y), 0.5)
		assert_gt(rider._wheel.basis.x.y, 0.98)
		assert_lt(rider._mouse.position.y, -0.4)
		assert_eq(trial.points, points)
		assert_false(trial._course.won)
		Input.action_press(&"ride_reset")
		await wait_physics_frames(3)
		Input.action_release(&"ride_reset")
		assert_false(rider.is_crashing())
		assert_almost_eq(rider.position, trial._start.origin, Vector3.ONE * 0.08)


func test_barrel_deck_edges_and_side_walls_throw_outward() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	var rider := trial._rider
	for point: Vector3 in [
		Vector3(-4.42, -1.4, -55.5),
		Vector3(2, -1.4, -71),
		Vector3(1.85, -0.02, -63),
		Vector3(-1.85, -0.02, -63)
	]:
		rider.reset_at(trial._start)
		rider.position = point
		if point.z == -63:
			rider.velocity = Vector3.RIGHT * signf(point.x) * 6
		await wait_physics_frames(15)
		assert_eq(rider.state, rider.State.BARREL_FLIGHT, str(point))
		assert_gt(rider.velocity.x * signf(point.x), 20.0)


func test_uphill_ferry_moves_while_the_idle_rider_slides_back() -> void:
	var trial: Trial = ICE.instantiate()
	add_child_autofree(trial)
	await wait_physics_frames(5)
	var ferry: AnimatableBody3D = trial._course.track._ferry
	var start := ferry.position
	var rider := trial._rider
	rider.global_position = ferry.to_global(Vector3(0, 0.02, 1.35))
	await wait_physics_frames(150)
	assert_gt(ferry.position.y, start.y + 0.7)
	assert_gt(ferry.position.z, start.z + 4.0)
	assert_true(rider.is_on_floor())
	assert_lt(ferry.to_local(rider.global_position).z, 0.4)
	rider.reset_at(trial._start)
	await wait_physics_frames(4)
	assert_almost_eq(ferry.position, start, Vector3.ONE * 0.01)
