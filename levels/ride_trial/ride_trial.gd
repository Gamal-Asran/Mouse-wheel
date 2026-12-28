extends Node3D

signal menu_requested(levels: bool)
signal course_completed(level: int, seconds: float)

const RideAudio = preload("res://levels/ride_trial/audio/ride_audio.gd")
const WoodTrack = preload("res://levels/courses/wood_track.gd")
const Dance = preload("res://entities/rider/victory_dance.gd")
const Course = preload("res://levels/courses/course.gd")
const Gym = preload("res://levels/ride_trial/gym/gym.gd")
const COMBOS: Array[StringName] = [&"gym_hoop", &"gym_kitchen", &"gym_spin", &"gym_panic"]
const Lane = preload("res://levels/ride_trial/practice_lane.gd")
const Speeder = preload("res://levels/ride_trial/speeder.gd")
const Route = preload("res://levels/ride_trial/switchbacks.gd")
const Rider = preload("res://entities/rider/rider.gd")
const Tube = preload("res://levels/ride_trial/precision_tube.gd")

const Score = preload("res://levels/courses/run_score.gd")
const Coins = preload("res://levels/courses/coins.gd")
const FinishScreen = preload("res://levels/ride_trial/finish_screen.gd")
const ScoreHud = preload("res://levels/ride_trial/score_hud.gd")

@export var stage: Course.Stage = Course.Stage.DRAFT
@export var start_in_practice: bool = false

var score := Score.new()
var points: int:
	get:
		return score.points
var _audio := RideAudio.new()
var _routine: Dance.Routine
var _celebration_time: float
var _finish_screen: FinishScreen
var _hud := ScoreHud.new()
var _coins: Coins
var _draft_time: float
var _draft_running: bool
var _in_draft: bool
var _course: Course
var _wood: Material
var _start: Transform3D
var _in_course: bool
var _gym: Gym
var _route: Route
var _tubes: Array[Tube] = []
var _cleared: int = 0
var _finished: bool = false
var _route_hint: String
var _camera_yaw: float = 0.0
var _salute_view: float = 0.0
var _through: float = 0.0

var _lane: Lane
@onready var _mouse: Rider.RidingSteps = $Rider/Mouse
@onready var _camera: Camera3D = $Rider/FollowCamera
@onready var _camera_home: Transform3D = _camera.transform
@onready var _rider: Rider = $Rider
@onready var _keys: Label = $Controls/Center/Panel/Rows/Keys
@onready var _instructions: String = _keys.text


func _ready() -> void:
	_route_hint = _instructions
	add_child(_audio)
	_mouse.paw_planted.connect(_audio.movement.step)
	_rider.landed.connect(_audio.movement.land)
	_rider.one_leg_balance_started.connect(_audio.movement.balance)
	_rider.jump_released.connect(_audio.movement.compress)
	_rider.barrel_launched.connect(_audio.launch)
	_rider.manual_restart.connect(_audio.retry)
	_rider.ride_reset.connect(_audio.reset)
	_rider.ride_reset.connect(_restart)
	_rider.ride_resumed.connect(_resume)
	_rider.knocked_off.connect(_on_crash)
	$Controls.add_child(_hud)
	_hud.bind(_mouse)
	score.changed.connect(_show_change)
	_rider.penalty.connect(score.flatten)
	_start = _rider.global_transform
	if stage != Course.Stage.DRAFT:
		_in_course = true
		_wood = $Platforms/LaunchDeck/Deck.mesh.material
		$Platforms.free()
		_build_course()
		return
	_lane = preload("res://levels/ride_trial/practice_lane.tscn").instantiate()
	add_child(_lane)
	_coins = Coins.new()
	add_child(_coins)
	_coins.build(stage)
	_reset_score()
	_add_tube(preload("res://levels/ride_trial/ring.tscn"), Vector3(0, 2.4, -18.5))
	_add_tube(preload("res://levels/ride_trial/tunnel.tscn"), Vector3(0, 2.2, -46.55))
	var final_beam: StaticBody3D = _add_deck(
		$Platforms/BalanceBeam, "FinalBeam", Vector3(-0.65, -0.23, -39.25)
	)
	_add_deck($Platforms/LandingDeck, "EastTurn", Vector3(0, -0.375, -54.75))
	for beam: StaticBody3D in [$Platforms/BalanceBeam, final_beam]:
		var stripe: MeshInstance3D = $Platforms/LaunchDeck/ApproachStripe.duplicate()
		stripe.scale.x = 0.3
		stripe.position = Vector3(0, 0.238, -3.75)
		beam.add_child(stripe)
	var pad: Speeder = Speeder.new()
	pad.name = "Speeder"
	pad.position = Vector3(0, 0, -26.15)
	add_child(pad)
	_route = Route.new()
	add_child(_route)
	_route.build($Platforms/LaunchDeck/Deck.mesh.material)
	if start_in_practice:
		start_practice(0)


func select_course(level: Course.Stage) -> void:
	stage = level
	_build_course()
	_rider.reset_at(_start)


func _build_course() -> void:
	if _course:
		_course.free()
	_course = Course.new()
	add_child(_course)
	_course.build(stage, _wood)
	if _course.track is WoodTrack:
		_course.track.hammer_swept.connect(_on_hammer_swept)
	_coins = Coins.new()
	_course.add_child(_coins)
	_coins.build(stage)
	_reset_score()
	_course.reset_run(_start.origin)


func _on_hammer_swept(head: Vector3, direction: float) -> void:
	_audio.swing(head.distance_to(_rider.global_position), direction)


func _process(delta: float) -> void:
	if _finish_screen:
		if _celebration_time < Dance.LENGTH[_routine]:
			_celebration_time += delta
			_mouse.celebrate(_celebration_time, _routine)
		var size := get_viewport().get_visible_rect().size
		var aspect := size.x / size.y
		var distance := 2.45 if aspect > 1.15 else 4.1
		var eye := Vector3(0.32, 1.58, -distance)
		var shot := Transform3D(Basis.IDENTITY, eye).looking_at(Vector3.UP * 1.08)
		var height := 2 * distance * tan(deg_to_rad(_camera.fov / 2))
		if aspect > 1.15:
			shot.origin += shot.basis.x * height * aspect * 0.265
		else:
			shot.origin -= shot.basis.y * height * 0.25
		_camera.transform = shot
		return
	if _rider.timeout:
		var scene := _rider.timeout
		var side := scene.direction.cross(Vector3.UP)
		if side.z < 0:
			side = -side
		var center := scene.edge * lerpf(0.08, 1.0, smoothstep(0.5, 2.35, scene.time))
		center.y = scene.ground + 0.65 - smoothstep(3.1, 3.85, scene.time)
		var offset := (
			side * (3.3 + sin(PI * smoothstep(0.4, 2.55, scene.time)) * scene.distance * 0.62)
		)
		offset += Vector3.UP * 1.42 + scene.direction * 0.85
		_camera.transform = Transform3D(Basis.IDENTITY, center + offset).looking_at(center)
		return
	if _rider.state == Rider.State.BARREL_FLIGHT:
		var t := _rider.state_time
		var orbit := smoothstep(0.18, 2.7, t)
		var focus := Vector3.UP * lerpf(1.15, 0.91, orbit)
		var distance := lerpf(6.5, 2.65, orbit)
		var offset := Vector3(0, lerpf(2.2, 0.94, orbit), distance)
		offset = offset.rotated(Vector3.UP, 2.58 * orbit)
		var shot := Transform3D(Basis.IDENTITY, focus + offset).looking_at(focus)
		_camera.transform = _camera.transform.interpolate_with(shot, 1 - exp(-delta * 8))
		return
	_camera_yaw = lerp_angle(_camera_yaw, _rider.rotation.y, 1.0 - exp(-9.0 * delta))
	if _rider.hang != null:
		var grip: Vector3 = _rider.hang.anchor
		var eye: Vector3 = grip + _rider.hang.facing * Vector3(1.60, -0.44, 2.52)
		var shot: Transform3D = Transform3D(Basis.IDENTITY, eye).looking_at(
			grip - Vector3.UP * 0.33
		)
		_camera.transform = _camera.transform.interpolate_with(shot, 1.0 - exp(-5.5 * delta))
		return
	if _rider.chase != null:
		var direction: Vector3 = _rider.chase.direction
		var focus: Vector3 = _mouse.position + _mouse.basis * Vector3.UP * 1.52
		var chasing: bool = _rider.chase.over_edge
		focus.y = clampf(focus.y, -0.95, 0.88 if chasing else 1.52)
		var flank: Vector3 = Vector3(direction.z, 0, -direction.x)
		if flank.z < 0:
			flank = -flank
		var eye: Vector3 = focus + flank * 2.95 + Vector3.UP * 1.85 - direction * 0.8
		var shot: Transform3D = Transform3D(Basis.IDENTITY, eye).looking_at(focus)
		if not chasing:
			# Orbit around the seat so the head doesn't hide the paw strikes.
			var time: float = _rider.tip_time()
			var close: float = smoothstep(0.0, 0.91, time) * (1.0 - smoothstep(1.59, 2.65, time))
			var home_focus: Vector3 = _camera_home.origin - _camera_home.basis.z * 6.0
			var offset: Vector3 = _camera_home.origin - home_focus
			var portrait: Vector3 = Vector3(-direction.x * 1.92, 0.90, -0.91)
			focus = home_focus.lerp(focus, close)
			eye = focus + offset.slerp(portrait, close)
			_camera.transform = Transform3D(Basis.IDENTITY, eye).looking_at(focus)
			return
		_camera.transform = _camera.transform.interpolate_with(shot, 1.0 - exp(-5.5 * delta))
		return
	var yaw: float = _camera_yaw - _rider.rotation.y
	var follow: Transform3D = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) * _camera_home
	var near_rim: float = 0.0
	if _gym and _gym.index in [2, 4, 7]:
		near_rim = 0.9
	elif _cleared < _tubes.size():
		var tube: Tube = _tubes[_cleared]
		var distance: float = _rider.position.z - tube.position.z - tube.length * 0.5
		near_rim = 1.0 - smoothstep(1.0, 5.0, distance)
	_through = move_toward(_through, near_rim, delta * 4.5)
	if _through > 0.0:
		var height: float = clampf(2.4 - _rider.position.y, 0.65, 2.4)
		var eye: Vector3 = Vector3(0, height, 3.65)
		var focus: Vector3 = Vector3.UP * 1.18
		var shot: Transform3D = Transform3D(Basis.IDENTITY, eye).looking_at(focus)
		follow = follow.interpolate_with(shot, smoothstep(0.0, 1.0, _through))
	var saluting: bool = _rider.state == Rider.State.SALUTE_FALL
	_salute_view = move_toward(_salute_view, 1.0 if saluting else 0.0, delta * 2.5)
	if _salute_view > 0:
		var focus: Vector3 = Vector3.UP * 1.20
		var offset: Vector3 = follow.origin - focus
		var close: float = smoothstep(0, 1, _salute_view)
		var eye: Vector3 = focus + offset.slerp(Vector3(0.36, 1.26, -2.46), close)
		follow = Transform3D(Basis.IDENTITY, eye).looking_at(focus)
	_camera.transform = follow


func _add_tube(scene: PackedScene, center: Vector3) -> void:
	var tube: Tube = scene.instantiate() as Tube
	tube.position = center
	add_child(tube)
	_tubes.append(tube)


func _add_deck(source: StaticBody3D, title: String, center: Vector3) -> StaticBody3D:
	var deck: StaticBody3D = source.duplicate()
	deck.name = title
	deck.position = center
	$Platforms.add_child(deck)
	return deck


func _unhandled_input(event: InputEvent) -> void:
	if not _rider.controls_enabled:
		return
	var pos: Vector3 = _rider.global_position
	if _in_course:
		if _course.won and stage != Course.Stage.TIME and event.is_action_pressed(&"ui_accept"):
			select_course(Course.Stage.ICE if stage == Course.Stage.WOOD else Course.Stage.TIME)
			return
		if event.is_action_pressed(&"practice_retry"):
			_rider.reset_at(_start)
		return
	for i: int in COMBOS.size():
		if event.is_action_pressed(COMBOS[i]):
			start_gym(i)
			return
	if event.is_action_pressed(&"gym_next") or (_gym and event.is_action_pressed(&"practice_next")):
		start_gym((_gym.index + 1) % Gym.TRIALS.size() if _gym else 0)
	elif event.is_action_pressed(&"gym_previous"):
		start_gym(posmod(_gym.index - 1, Gym.TRIALS.size()) if _gym else Gym.TRIALS.size() - 1)
	elif _gym and event.is_action_pressed(&"practice_retry"):
		start_gym(_gym.index)
	elif event.is_action_pressed(&"practice_next"):
		var current: int = _lane.station_at(pos) if _lane.contains_rider(pos) else -1
		start_practice((current + 1) % Lane.STATIONS.size())
	elif event.is_action_pressed(&"practice_retry") and _lane.contains_rider(pos):
		start_practice(maxi(0, _lane.station_at(pos)))


func start_gym(index: int) -> void:
	_rider.reset_at(_lane.spawn_at_distance(166))
	_lane.get_node("FinishSign").hide()
	_gym = Gym.new()
	_gym.name = "ObstacleGym"
	_gym.position.x = 165
	_lane.add_child(_gym)
	_gym.setup(index, _rider)
	_rider.retry_action = start_gym.bind(index)
	_rider.hazard_hit.connect(_gym.knock)


func start_practice(station: int) -> void:
	_rider.reset_at(_lane.spawn_at(station))


func _physics_process(_delta: float) -> void:
	if not _finished and _rider.controls_enabled:
		_audio.movement.advance(_rider, stage, _delta)
	if _in_course:
		if _rider.state == Rider.State.BARREL_FLIGHT:
			_keys.text = "Flying   ·   R to restart"
			return
		if not _finished:
			var speed := Vector2(_rider.velocity.x, _rider.velocity.z).length()
			var previous_rings := _course.collected
			_keys.text = _course.advance(
				_rider.global_position,
				_rider.is_on_floor() and not _rider.is_crashing(),
				speed,
				_delta
			)
			if _course.remaining > 0:
				if not _course.won:
					var spinner := _course.track.spinner
					_audio.spinner(
						stage, spinner.global_position.distance_to(_rider.global_position)
					)
					_course.track.tick(_rider, _delta)
				_collect()
				score.add(2 * (_course.collected - previous_rings))
				var extensions := _course.collected - maxi(1, previous_rings)
				if extensions > 0:
					_hud.add_time(extensions * Course.BONUS)
					_rider.ring_cheer()
			if _course.won:
				score.finish(_course.elapsed)
			_hud.display(
				score, _course.elapsed, _course.remaining if stage == Course.Stage.TIME else -1.0
			)
			if _course.won or _course.remaining <= 0:
				_finished = true
				if not _course.won:
					_audio.reset()
					_rider.time_up()
				else:
					_rider.finish()
					_show_finish(_course.elapsed)
					course_completed.emit(stage, _course.elapsed)
		return
	if not _finished and _in_draft:
		if _rider.position.distance_to(_start.origin) > 0.1:
			_draft_running = true
		if _draft_running:
			_draft_time += _delta
		_collect()
		_hud.display(score, _draft_time)
	if _rider.state == Rider.State.ONE_LEG_BALANCE:
		_keys.text = "Lean back   ·   Press W to recover"
		return
	if _finished or _rider.is_crashing():
		return
	var pos: Vector3 = _rider.position
	var practicing: bool = _lane.contains_rider(_rider.global_position)
	if _gym:
		var title: String = "Cleared!" if _gym.complete else Gym.TRIALS[_gym.index]
		_keys.text = (
			"%02d/%d  %s   ·   B/G prev/next   T retry   R home"
			% [_gym.index + 1, Gym.TRIALS.size(), title]
		)
	elif practicing:
		_keys.text = (
			"%s   ·   %.1f m/s   ·   P next   T retry   G gym"
			% [_lane.hint(_rider.global_position), _rider.get_real_velocity().length()]
		)
	elif _cleared < _tubes.size():
		var tube: Tube = _tubes[_cleared]
		# Reject routes around the tube. The solid wall handles actual rim contact.
		if pos.z <= tube.position.z:
			var offset: Vector3 = (
				_rider.get_node("CollisionShape3D").global_position - tube.position
			)
			if absf(offset.x) > tube.opening_radius or offset.y < -tube.opening_radius:
				_rider.crash()
				return
			if pos.z < tube.position.z - tube.length * 0.5 - 0.55:
				tube.hide()
				tube.collision_layer = 0
				_cleared += 1
				_route_hint = "Tube %d of 2 cleared   ·   Mint arrows boost speed" % _cleared
	else:
		var on_bridge: bool = pos.x > 4 and pos.x < 22 and absf(pos.z - Route.BRIDGE_Z) < 2
		_rider.crosswind = 1.15 if on_bridge else 0.0
		var speed: float = Vector2(_rider.velocity.x, _rider.velocity.z).length()
		_route_hint = "%s    ·    %.1f m/s" % [_route.update_route(pos), speed]
		if (
			_rider.is_on_floor()
			and absf(pos.z - Route.RUNWAY_Z) < 2.5
			and absf(pos.x - 2.0) < 3.0
			and speed < 0.15
		):
			_finished = true
			_rider.finish()
			score.finish(_draft_time)
			_show_finish(_draft_time)
			return
	if _rider.state == Rider.State.SALUTE_FALL:
		_keys.text = "T   ·   Retry" if _gym else "R   ·   Reset"
	elif _rider.unstable():
		_keys.text = "Unsteady   ·   Release W to sit"
	elif _rider.state == Rider.State.WEAK_JUMP_FAIL:
		_keys.text = "Weak jump"
	elif absf(_rider.balance.bank) > Rider.Balance.WARNING:
		_keys.text = (
			"←  A   ·   Balance left" if _rider.balance.bank > 0 else "Balance right   ·   D  →"
		)
	elif not practicing and not _gym:
		_keys.text = _route_hint


func _collect() -> void:
	if not _rider.is_crashing():
		score.add(_coins.collect(_rider.global_position + Vector3.UP * 0.5))


func _show_change(delta: int) -> void:
	if not (_course and _course.won):
		_hud.flash(delta)


func _show_finish(seconds: float) -> void:
	_hud.hide()
	$Controls/Center.hide()
	match stage:
		Course.Stage.ICE:
			_routine = Dance.Routine.MACARENA
		Course.Stage.TIME:
			_routine = Dance.Routine.CLOCK
		_:
			_routine = Dance.Routine.WOOD
	_audio.celebrate(_routine)
	_celebration_time = 0
	_finish_screen = FinishScreen.new()
	$Controls.add_child(_finish_screen)
	var last := stage == Course.Stage.TIME or stage == Course.Stage.DRAFT
	_finish_screen.present(score, seconds, last)
	_finish_screen.retry.pressed.connect(_rider.reset_at.bind(_start))
	_finish_screen.menu.pressed.connect(_return_to_menu.bind(false))
	if last:
		_finish_screen.next.pressed.connect(_return_to_menu.bind(true))
	else:
		var following := Course.Stage.ICE if stage == Course.Stage.WOOD else Course.Stage.TIME
		_finish_screen.next.pressed.connect(select_course.bind(following))


func _return_to_menu(levels: bool) -> void:
	if menu_requested.has_connections():
		menu_requested.emit(levels)
	else:
		# Standalone course previews have no startup wrapper.
		var tree := get_tree()
		if levels:
			tree.scene_changed.connect(
				func() -> void: tree.current_scene.menu._toggle(true), CONNECT_ONE_SHOT
			)
		tree.change_scene_to_file("res://ui/startup/game.tscn")


func _reset_score() -> void:
	if _finish_screen:
		_finish_screen.hide()
		_finish_screen.queue_free()
		_finish_screen = null
	$Controls/Center.show()
	score.reset(stage)
	_draft_running = false
	_draft_time = 0
	_coins.reset()
	_hud.reset()
	_in_draft = (
		stage == Course.Stage.DRAFT and _rider.global_position.is_equal_approx(_start.origin)
	)
	_hud.visible = _in_draft or _in_course
	_hud.display(score, 0, Course.START_TIME if stage == Course.Stage.TIME else -1.0)


func _restart() -> void:
	if _gym:
		_rider.hazard_hit.disconnect(_gym.knock)
		_rider.retry_action = Callable()
		_lane.remove_child(_gym)
		_gym.queue_free()
		_gym = null
		_lane.get_node("FinishSign").show()
	_through = 0.0
	_salute_view = 0.0
	_finished = false
	_camera_yaw = _rider.rotation.y
	_camera.transform = _camera_home
	if _course:
		_in_course = _rider.global_position.is_equal_approx(_start.origin)
		_course.reset_run(_start.origin)
	else:
		_route.update_route(_rider.position)
	_reset_score()
	_cleared = 0
	for tube: Tube in _tubes:
		tube.show()
		tube.collision_layer = 1
	_route_hint = _instructions
	_keys.text = _instructions


func _resume() -> void:
	_camera.transform = _camera_home
	_keys.text = _route_hint


func _on_crash() -> void:
	_keys.text = "Lost balance" if _rider.chase != null else "Missed the opening   ·   Restarting"
	if _gym:
		_keys.text = "Try again   ·   T retry   G next"
	elif _rider.hang != null:
		_keys.text = "Too high" if _rider.state == Rider.State.RIM_HANG_TOP else "Too low"
