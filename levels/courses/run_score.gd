extends RefCounted

signal changed(delta: int)

const CLEAN := 1
const FAST := 2
const SCORE := 4
const TIME_GOALS := [35, 29, 46, 30]
const SCORE_GOALS := [12, 34, 33, 40]

var points: int
var flattened: bool
var stars: int
var bonus: int
var time_goal: int
var score_goal: int
var complete: bool


func reset(stage: int) -> void:
	time_goal = TIME_GOALS[stage]
	score_goal = SCORE_GOALS[stage]
	points = 0
	flattened = false
	stars = 0
	bonus = 0
	complete = false


func add(delta: int) -> void:
	if complete or delta == 0:
		return
	points += delta
	changed.emit(delta)


func flatten(cost: int) -> void:
	if not complete:
		flattened = true
		add(-cost)


func finish(seconds: float) -> void:
	if complete:
		return
	# Compare at the precision shown on the clock.
	var ticks := roundi(seconds * 100)
	bonus = clampi(floori((time_goal * 100 - ticks) / 100.0), 0, 5)
	add(bonus)
	complete = true
	if not flattened:
		stars |= CLEAN
	if ticks < time_goal * 100:
		stars |= FAST
	if points >= score_goal:
		stars |= SCORE
