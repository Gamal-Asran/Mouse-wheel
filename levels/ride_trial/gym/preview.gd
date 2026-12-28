@tool
extends Node3D

const Gym = preload("res://levels/ride_trial/gym/gym.gd")
const Trial = preload("res://levels/ride_trial/ride_trial.gd")

@export_enum(
	"Hoop Shot",
	"Kitchen Gauntlet",
	"Spin Cycle",
	"Panic Run",
	"Broken Pipe",
	"Orbit",
	"Iris",
	"Baffles",
	"Seesaw",
	"Spring Run",
	"Stepping Stones",
	"Friction",
	"Lift",
	"Pistons",
	"Pinball",
	"Uphill",
	"Rope Bridge",
	"Corkscrew"
)
var station: int = 0:
	set(value):
		station = value
		if Engine.is_editor_hint() and is_node_ready():
			_show_station()

var _model: Gym


func _ready() -> void:
	if Engine.is_editor_hint():
		_show_station()
	else:
		var world: Trial = preload("res://levels/ride_trial/ride_trial.tscn").instantiate()
		add_child(world)
		world.start_gym(station)


func _show_station() -> void:
	if is_instance_valid(_model):
		remove_child(_model)
		_model.queue_free()
	_model = Gym.new()
	_model.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_model)
	_model.setup(station, null)
	# Frame the selected course around the editor origin.
	_model.position.x = -16
