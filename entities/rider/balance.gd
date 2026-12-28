extends RefCounted

# Positive bank tips the top of the wheel to the rider's right.
const WARNING: float = 0.38
const UNSTABLE: float = 0.52
const TIP: float = 0.90
const FALL_ANGLE: float = 0.77

var bank: float = 0.0
var rate: float = 0.0


func advance(steering: float, speed: float, drift: float, grounded: bool, delta: float) -> void:
	var magnitude: float = absf(bank)
	var turning: float = steering * speed * speed * 1.70 + drift * 0.35 if grounded else 0.0
	# Once the center of mass passes the contact patch, gravity takes over.
	var unstable: float = smoothstep(UNSTABLE, TIP, magnitude)
	var gravity: float = lerpf(-2.8 * bank, signf(bank) * 0.83, unstable)
	var correcting: bool = steering * bank < 0.0
	if correcting:
		# Keep countersteering effective even under braking and in the air.
		turning += steering * smoothstep(0.0, WARNING, magnitude) * 2.7
	var response: float = 19.0 if correcting else 10.0
	rate = lerpf(rate, turning + gravity, 1.0 - exp(-response * delta))
	bank = clampf(bank + rate * delta, -1.0, 1.0)


func reset() -> void:
	bank = 0.0
	rate = 0.0
