extends Node

const Movement = preload("res://levels/ride_trial/audio/movement/movement_audio.gd")
const Course = preload("res://levels/courses/course.gd")
const Dance = preload("res://entities/rider/victory_dance.gd")
const LAUNCH = preload("res://levels/ride_trial/audio/launch.wav")
const RETRY = preload("res://levels/ride_trial/audio/retry.wav")
const HAMMER = preload("res://levels/ride_trial/audio/hammer.wav")
const GLIDE = preload("res://levels/ride_trial/audio/glide.wav")
const ROTOR = preload("res://levels/ride_trial/audio/rotor.wav")
const DANCES := {
	Dance.Routine.WOOD: preload("res://levels/ride_trial/audio/wood.wav"),
	Dance.Routine.MACARENA: preload("res://levels/ride_trial/audio/ice.wav"),
	Dance.Routine.CLOCK: preload("res://levels/ride_trial/audio/time.wav"),
}
const PITCH := {Course.Stage.WOOD: 0.88, Course.Stage.ICE: 1.23, Course.Stage.TIME: 1.07}

var movement := Movement.new()
var cue := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var hum := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(movement)
	add_child(cue)
	add_child(wind)
	add_child(hum)
	wind.stream = GLIDE
	hum.stream = ROTOR


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_mute"):
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))


func reset() -> void:
	movement.reset()
	cue.stop()
	wind.stop()
	hum.stop()


func retry() -> void:
	_play(RETRY, 0.83)


func launch() -> void:
	movement.reset()
	hum.stop()
	_play(LAUNCH, 0.81)
	wind.volume_linear = 0
	wind.play()


func _process(delta: float) -> void:
	if wind.playing:
		wind.volume_linear = move_toward(wind.volume_linear, 1.0, delta * 1.4)


func spinner(stage: Course.Stage, distance: float) -> void:
	var gain := 1.0 - smoothstep(4, 14, distance)
	if gain <= 0:
		hum.stop()
		return
	hum.volume_linear = gain * 0.72
	hum.pitch_scale = PITCH[stage]
	if not hum.playing:
		hum.play()


func swing(distance: float, direction: float) -> void:
	if distance < 10 and not cue.playing and not wind.playing:
		_play(HAMMER, 0.76 * (1.0 - smoothstep(2, 10, distance)), 0.91 + direction * 0.06)


func celebrate(routine: Dance.Routine) -> void:
	movement.reset()
	hum.stop()
	wind.stop()
	_play(DANCES[routine], 0.65)


func _play(stream: AudioStream, gain: float = 1, pitch: float = 1) -> void:
	cue.stream = stream
	cue.volume_linear = gain
	cue.pitch_scale = pitch
	cue.play()
