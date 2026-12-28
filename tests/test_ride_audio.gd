extends GutTest

const Trial = preload("res://levels/ride_trial/ride_trial.gd")
const Course = preload("res://levels/courses/course.gd")
const Dance = preload("res://entities/rider/victory_dance.gd")
const Sound = preload("res://levels/ride_trial/audio/ride_audio.gd")
const WOOD = preload("res://levels/courses/wood.tscn")


func test_launch_and_manual_restart_replace_obstacle_audio() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	var audio := trial._audio
	var rider := trial._rider
	rider.global_position = trial._course.track.spinner.global_position
	await wait_physics_frames(2)
	assert_true(audio.hum.playing)
	assert_eq(Sound.ROTOR.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	rider.launch_from_barrel(Vector3.RIGHT, Vector3.FORWARD)
	assert_false(audio.hum.playing)
	assert_eq(audio.cue.stream, Sound.LAUNCH)
	assert_true(audio.wind.playing)
	assert_eq(Sound.GLIDE.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	Input.action_press(&"ride_reset")
	await wait_physics_frames(2)
	Input.action_release(&"ride_reset")
	assert_false(audio.wind.playing)
	assert_eq(audio.cue.stream, Sound.RETRY)
	assert_true(audio.cue.playing)


func test_hammer_sounds_only_in_range() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	var track := trial._course.track
	for i: int in 100:
		track.tick(trial._rider, 0.02)
	assert_false(trial._audio.cue.playing)
	trial._rider.global_position = track.to_global(Vector3(46, -1, 0))
	for i: int in 100:
		track.tick(trial._rider, 0.02)
	assert_eq(trial._audio.cue.stream, Sound.HAMMER)
	assert_true(trial._audio.cue.playing)


func test_dance_lengths_and_course_changes() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	var pitches: Array[float] = []
	var tracks: Array[AudioStream] = []
	for stage: Course.Stage in [Course.Stage.WOOD, Course.Stage.ICE, Course.Stage.TIME]:
		trial.select_course(stage)
		var audio := trial._audio
		assert_false(audio.cue.playing)
		audio.spinner(stage, 2)
		assert_false(pitches.has(audio.hum.pitch_scale))
		pitches.append(audio.hum.pitch_scale)
		trial._show_finish(12)
		assert_false(audio.hum.playing)
		assert_true(audio.cue.playing)
		assert_false(tracks.has(audio.cue.stream))
		tracks.append(audio.cue.stream)
		assert_almost_eq(audio.cue.stream.get_length(), Dance.LENGTH[trial._routine], 0.001)


func test_mute_toggle_keeps_loop_running() -> void:
	var audio := Sound.new()
	add_child_autofree(audio)
	audio.launch()
	var original := AudioServer.is_bus_mute(0)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_M
	key.pressed = true
	audio._input(key)
	assert_eq(AudioServer.is_bus_mute(0), not original)
	assert_true(audio.wind.playing)
	audio._input(key)
	assert_eq(AudioServer.is_bus_mute(0), original)
	AudioServer.set_bus_mute(0, original)


func test_wood_motion_tracks_ground_and_balance() -> void:
	var trial: Trial = WOOD.instantiate()
	add_child_autofree(trial)
	var movement := trial._audio.movement
	await wait_physics_frames(6)
	assert_false(movement.roll_sound.playing)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(36)
	assert_true(movement.roll_sound.playing)
	assert_true(movement.grain_sound.playing)
	assert_false(movement.slide_sound.playing)
	assert_between(movement.paw_sound.volume_linear, 0.18, 0.28)
	Input.action_press(&"ride_jump")
	await wait_physics_frames(20)
	Input.action_release(&"ride_jump")
	Input.action_release(&"ride_forward")
	await wait_physics_frames(18)
	assert_false(movement.roll_sound.playing)
	assert_false(movement.grain_sound.playing)
	await wait_physics_frames(60)
	assert_lt(movement.land_sound.volume_linear, 0.51)
	var rider := trial._rider
	rider.reset_at(trial._start)
	await wait_physics_frames(5)
	rider._enter(Trial.Rider.State.UNSTABLE_RIDE)
	await wait_physics_frames(9)
	assert_true(movement.press_sound.playing)
	assert_true(movement.squeak_sound.playing)
	assert_true(movement.wobble_sound.playing)
	rider.reset_at(trial._start)
	for player: AudioStreamPlayer in movement.get_children():
		assert_false(player.playing)


func test_ice_scramble_crossfades_to_slide_and_brake() -> void:
	var trial: Trial = preload("res://levels/courses/ice.tscn").instantiate()
	add_child_autofree(trial)
	var movement := trial._audio.movement
	await wait_physics_frames(6)
	Input.action_press(&"ride_forward")
	await wait_physics_frames(10)
	assert_true(movement.snow_sound.playing)
	assert_true(movement.scramble_sound.playing)
	assert_false(movement.paw_sound.playing)
	await wait_physics_frames(50)
	assert_true(movement.roll_sound.playing)
	assert_false(movement.grain_sound.playing)
	Input.action_release(&"ride_forward")
	await wait_physics_frames(6)
	assert_true(movement.roll_sound.playing)
	assert_true(movement.slide_sound.playing)
	await wait_physics_frames(14)
	assert_false(movement.roll_sound.playing)
	Input.action_press(&"ride_reverse")
	await wait_physics_frames(4)
	Input.action_release(&"ride_reverse")
	assert_true(movement.brake_sound.playing)
	trial._audio.celebrate(Dance.Routine.MACARENA)
	assert_false(movement.slide_sound.playing)
	assert_false(movement.brake_sound.playing)


func test_time_contacts_use_real_platforms_and_do_not_repeat() -> void:
	var trial: Trial = preload("res://levels/courses/time_attack.tscn").instantiate()
	add_child_autofree(trial)
	var movement := trial._audio.movement
	var track := trial._course.track as Course.Timed
	movement.land(6.0)
	for body: Node3D in [track._tiles[0], track._shuttle]:
		var player := movement.tile_sound if body == track._tiles[0] else movement.bridge_sound
		movement._surface_contact(body, Course.Stage.TIME, 0.1)
		assert_true(player.playing)
		assert_lt(player.volume_linear, 0.16)
		player.stop()
		movement._contact_wait = 0
		movement._surface_contact(body, Course.Stage.TIME, 0.1)
		assert_false(player.playing)
