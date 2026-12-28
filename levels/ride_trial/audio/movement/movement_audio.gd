extends Node

const Course = preload("res://levels/courses/course.gd")
const Rider = preload("res://entities/rider/rider.gd")

# A fixed voice per texture keeps repeated contacts from accumulating.
var roll_sound := _voice(preload("res://levels/ride_trial/audio/movement/roll.wav"))
var grain_sound := _voice(preload("res://levels/ride_trial/audio/movement/grain.wav"))
var slide_sound := _voice(preload("res://levels/ride_trial/audio/movement/slide.wav"))
var paw_sound := _voice(preload("res://levels/ride_trial/audio/movement/paw.wav"))
var press_sound := _voice(preload("res://levels/ride_trial/audio/movement/press.wav"))
var squeak_sound := _voice(preload("res://levels/ride_trial/audio/movement/squeak.wav"))
var wobble_sound := _voice(preload("res://levels/ride_trial/audio/movement/wobble.wav"))
var land_sound := _voice(preload("res://levels/ride_trial/audio/movement/land.wav"))
var compress_sound := _voice(preload("res://levels/ride_trial/audio/movement/compress.wav"))
var seam_sound := _voice(preload("res://levels/ride_trial/audio/movement/seam.wav"))
var tile_sound := _voice(preload("res://levels/ride_trial/audio/movement/tile.wav"))
var bridge_sound := _voice(preload("res://levels/ride_trial/audio/movement/bridge.wav"))
var snow_sound := _voice(preload("res://levels/ride_trial/audio/movement/snow.wav"))
var scramble_sound := _voice(preload("res://levels/ride_trial/audio/movement/scramble.wav"))
var brake_sound := _voice(preload("res://levels/ride_trial/audio/movement/brake.wav"))

var _floor_id: int
var _step_wait: float
var _seam_distance: float
var _speed: float
var _braking: bool
var _can_step: bool
var _balance_time := -1.0
var _variation := RandomNumberGenerator.new()
var _can_start := true
var _contact_wait: float


func _voice(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	return player


func reset() -> void:
	for voice: AudioStreamPlayer in get_children():
		voice.stop()
	_speed = 0
	_floor_id = 0
	_seam_distance = 0
	_step_wait = 0
	_contact_wait = 0
	_braking = false
	_balance_time = -1.0
	_can_step = false
	_can_start = true


func _hit(player: AudioStreamPlayer, gain: float, pitch: float = 1.0) -> void:
	if player.playing:
		return
	player.volume_linear = gain
	player.pitch_scale = pitch
	player.play()


func _blend(player: AudioStreamPlayer, gain: float, pitch: float, delta: float) -> void:
	if not player.playing:
		if gain <= 0:
			return
		player.volume_linear = 0
		player.pitch_scale = pitch
		player.play()
	var weight := 1.0 - exp(-delta * (13.0 if gain > 0 else 24.0))
	player.pitch_scale = lerpf(player.pitch_scale, pitch, weight)
	player.volume_linear = lerpf(player.volume_linear, gain, weight)
	if gain <= 0 and player.volume_linear < 0.002:
		player.stop()


func step() -> void:
	if _can_step and _step_wait <= 0:
		_hit(paw_sound, 0.19 + 0.08 * _speed, _variation.randf_range(0.95, 1.06))
		_step_wait = 0.105


func compress(charge: float) -> void:
	_hit(compress_sound, 0.21 + charge * 0.13)


func land(impact: float) -> void:
	var weight := smoothstep(1, 8, impact)
	_hit(land_sound, 0.18 + 0.31 * weight, 1.08 - weight * 0.19)


func balance() -> void:
	_can_step = false
	_balance_time = 0
	_hit(press_sound, 0.42)


func _update_balance(rider: Rider, delta: float) -> void:
	# The riding pose also raises a foot during a hard turn. Use different
	# entry and exit angles to avoid replaying the press near the threshold.
	var bank := absf(rider.balance.bank)
	var leaning := rider.is_on_floor() and not rider.is_crashing() and not rider.drive.sliding
	if _balance_time < 0 and leaning and bank > 0.48:
		balance()
	if rider.state == Rider.State.ONE_LEG_BALANCE or (leaning and bank > 0.32):
		if _balance_time >= 0:
			if _balance_time < 0.085 and _balance_time + delta >= 0.085:
				_hit(squeak_sound, 0.21)
				_hit(wobble_sound, 0.28)
			_balance_time += delta
	else:
		if _balance_time >= 0 and rider.state == Rider.State.DONUT_FLATTEN_SIT:
			_hit(compress_sound, 0.36, 0.78)
		_balance_time = -1.0
		if wobble_sound.playing:
			_blend(wobble_sound, 0, 0.8, delta)


func advance(rider: Rider, stage: Course.Stage, delta: float) -> void:
	_step_wait -= delta
	_contact_wait -= delta
	_update_balance(rider, delta)
	var grounded := rider.is_on_floor() and not rider.is_crashing()
	var floor_body := rider.drive.floor_surface(rider) if grounded else null
	var icy := floor_body != null and floor_body.is_in_group(&"ice")
	var speed := absf(rider.drive.speed) if grounded else 0.0
	_speed = clampf(speed / rider.drive.top_speed, 0, 1)
	var moving := smoothstep(0.08, 1.6, speed)
	var braking := icy and rider.drive.brake_direction != 0
	var sliding := icy and (rider.drive.sliding or braking)
	if braking and not _braking and speed > 0.4:
		_hit(brake_sound, 0.24 + 0.22 * _speed)
	_braking = braking
	if grounded and speed < 0.08 and not braking and is_zero_approx(rider.drive.throttle()):
		_can_start = true
	if grounded and speed > 0.08:
		if _can_start and icy and not sliding and speed < 1.5:
			_hit(snow_sound, 0.36)
			_hit(scramble_sound, 0.27)
			_step_wait = 0.5
		_can_start = false
	_can_step = grounded and speed > 0.1 and not sliding and _balance_time < 0
	var level := moving * (0.22 + 0.21 * _speed)
	var rolling := 0.0 if sliding else level
	if _balance_time >= 0:
		rolling *= 0.64
	var pitch := 0.76 + 0.38 * _speed
	_blend(roll_sound, rolling, pitch, delta)
	_blend(grain_sound, rolling * 0.55 if stage == Course.Stage.WOOD else 0, pitch, delta)
	var glide := level * (0.36 if braking else 0.82) if sliding else 0.0
	_blend(slide_sound, glide, 0.86 + 0.21 * _speed, delta)
	_surface_contact(floor_body, stage, speed * delta)


func _surface_contact(body: Node, stage: Course.Stage, distance: float) -> void:
	if not body:
		_floor_id = 0
		return
	var changed := _floor_id != body.get_instance_id()
	_floor_id = body.get_instance_id()
	if stage == Course.Stage.WOOD:
		_seam_distance += distance
		if _seam_distance >= 3.2:
			_seam_distance = 0
			if not land_sound.playing:
				_hit(seam_sound, 0.19, _variation.randf_range(0.91, 1.05))
	elif stage == Course.Stage.TIME and changed and _contact_wait <= 0:
		# Keep the material audible on touchdown without doubling the impact.
		var gain := 0.58 if land_sound.playing else 1.0
		if body.is_in_group(&"clock_tile"):
			_hit(tile_sound, 0.25 * gain, _variation.randf_range(0.97, 1.03))
			_contact_wait = 0.18
		elif body.is_in_group(&"clock_bridge"):
			_hit(bridge_sound, 0.19 * gain)
			_contact_wait = 0.35
