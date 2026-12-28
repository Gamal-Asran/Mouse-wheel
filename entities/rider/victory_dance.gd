extends RefCounted

enum Routine { WOOD, MACARENA, CLOCK }
const BEAT := 0.45
const LENGTH := [4.35, BEAT * 64 + 0.6, 5.2]

var hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var flips := Vector2.ZERO
var palms: float
var hips := Vector3.ZERO
var turn: float
var tilt: float
var hop: float


func macarena(time: float) -> void:
	# Four 16-count phrases return Mousey to the original facing.
	var beats := minf(64, time / BEAT)
	var phrase := minf(3, floorf(beats / 16))
	var count := beats - phrase * 16
	var turn_phase := smoothstep(15, 16, count)
	turn = (phrase + turn_phase) * PI / 2
	hop = sin(PI * turn_phase) * 0.21
	var finish := smoothstep(64 * BEAT, LENGTH[Routine.MACARENA], time)
	var sway := sin(PI * beats)
	var circle := smoothstep(11.5, 12.5, count) * (1 - smoothstep(14.6, 15.2, count))
	var roll := (count - 12) * TAU / 3
	hips.x = 0.052 * sway + 0.092 * circle * sin(roll)
	hips.y = -0.035 * pow(sway, 2)
	hips.z = circle * 0.065 * cos(roll)
	tilt = -hips.x * 1.5
	palms = smoothstep(0, 0.65, count) * (1 - smoothstep(4, 4.65, count))
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var step := count - (1 - i)
		# Forward, palms up, opposite shoulder, behind ear, crossed waist, back pocket.
		var pocket := Vector3(side * 0.19, 1.39, 0.16)
		var hand := pocket.lerp(Vector3(side * 0.15, 1.64, -0.39), smoothstep(0, 0.73, step))
		flips[i] = smoothstep(2, 2.73, step)
		hand = hand.lerp(Vector3(-side * 0.13, 1.61, -0.18), smoothstep(4, 4.73, step))
		var lift := smoothstep(6, 6.8, step)
		hand = hand.lerp(Vector3(side * 0.32, 1.85, 0.13), lift)
		hand.z -= 0.35 * sin(PI * lift)
		var lower := smoothstep(8, 8.8, step)
		hand = hand.lerp(Vector3(-side * 0.12, 1.38, -0.16), lower)
		hand.z -= 0.34 * sin(PI * lower)
		hand = hand.lerp(pocket, smoothstep(10, 10.8, step))
		hands[i] = hand.lerp(Vector3(side * 0.34, 1.93, -0.09), finish) + hips


func clock(time: float) -> void:
	# Tick between alternating high knees, wind up, then spin and point to ten and two.
	var phase := minf(time, 3.2) * PI / 0.4
	var swing := sin(phase)
	var wind := smoothstep(3.1, 3.75, time)
	var spin := smoothstep(3.75, 4.72, time)
	var finish := smoothstep(4.65, 5.2, time)
	turn = -0.55 * wind + (TAU + 0.55) * spin
	hop = 0.22 * sin(PI * spin)
	hips.y = -0.055 * wind * (1 - spin) - 0.04 * absf(swing)
	tilt = 0.21 * swing - 0.18 * finish
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var knee := maxf(0, swing * side)
		feet[i] = Vector3(0, 0.21 * knee, -0.2 * knee)
		var arm := Vector3(side * 0.29, 1.54 - side * swing * 0.23, side * swing * 0.23)
		arm = arm.lerp(Vector3(side * 0.46, 1.64, 0), wind)
		hands[i] = arm.lerp(Vector3(0.39 * side, 1.94, -0.1), finish)
