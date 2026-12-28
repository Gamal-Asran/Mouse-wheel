extends "res://levels/ride_trial/gym/track.gd"

enum Stage { DRAFT, WOOD, ICE, TIME }
const Track = preload("res://levels/courses/course_track.gd")
const Timed = preload("res://levels/courses/time_track.gd")
const START_TIME := 4.0
const BONUS := 3.0

var stage: Stage
var track: Track
var elapsed: float
var remaining: float
var collected: int
var running: bool
var won: bool
var _previous: Vector3
var _timed: Timed


func build(level: Stage, wood: Material) -> void:
	stage = level
	rotation.y = PI / 2
	match stage:
		Stage.WOOD:
			track = preload("res://levels/courses/wood_track.gd").new()
		Stage.ICE:
			track = preload("res://levels/courses/ice_track.gd").new()
		Stage.TIME:
			_timed = Timed.new()
			track = _timed
	add_child(track)
	track.build(wood)
	var goal := Node3D.new()
	add_child(goal)
	goal.position = track.finish
	if stage == Stage.ICE:
		goal.rotation.y = -PI / 2
	for i: int in 16:
		for row: int in 2:
			var color: Color = NAVY if (i + row) % 2 == 0 else CREAM
			mark(goal, Vector3(row * 0.5, 0.015, i * 0.5 - 3.75), Vector3(0.5, 0.02, 0.5), color)
	for side: int in [-1, 1]:
		mark(goal, Vector3(0, 1.6, side * 4), Vector3(0.22, 3.2, 0.22), MINT)
		mark(goal, Vector3(0, 2.8, side * 4.6), Vector3(0.15, 0.8, 1.2), GOLD)


func reset_run(spawn: Vector3) -> void:
	_previous = to_local(spawn)
	elapsed = 0
	remaining = START_TIME
	collected = 0
	running = false
	won = false
	track.reset_run()


func advance(world_pos: Vector3, grounded: bool, speed: float, delta: float) -> String:
	var pos := to_local(world_pos)
	if speed > 0.01 or pos.distance_to(_previous) > 0.05:
		running = true
	if running:
		elapsed += delta
	if _timed:
		if collected > 0:
			remaining = maxf(0, remaining - delta)
			if remaining <= 0:
				return (
					"Time up   ·   %d / %d rings   ·   R retry" % [collected, _timed.rings.size()]
				)
		var gained := _timed.crossings(_previous, pos)
		if gained > 0:
			# The first gate starts the four-second clock. Both forks share ring 6.
			remaining += BONUS * (gained - 1 if collected == 0 else gained)
			collected += gained
	_previous = pos
	var offset := pos - track.finish
	if stage == Stage.ICE:
		offset = Vector3(offset.z, offset.y, -offset.x)
	won = grounded and offset.x >= 0 and absf(offset.z) <= 4 and absf(offset.y) < 0.6
	if _timed:
		won = won and collected > 0
		return "%d / %d rings   ·   %s" % [collected, _timed.rings.size(), track.hint(pos)]
	return track.hint(pos)
