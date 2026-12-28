extends Node

signal ride_started

const Menu = preload("res://ui/startup/start_menu.gd")
const Trial = preload("res://levels/ride_trial/ride_trial.gd")

@export var course: PackedScene = preload("res://levels/courses/wood.tscn")

var trial: Trial
var menu: Menu
var records := Menu.Records.new()
var _camera: Camera3D
var _home: Transform3D
var _elapsed: float = 0.0
var _starting: bool = false


func _ready() -> void:
	trial = course.instantiate() as Trial
	add_child(trial)
	trial.course_completed.connect(_record_finish)
	trial.menu_requested.connect(_return_to_menu)
	_camera = trial.get_node("Rider/FollowCamera")
	_home = _camera.transform
	_show_menu(false)


func _return_to_menu(levels: bool) -> void:
	trial._rider.reset_at(trial._start)
	_show_menu(levels)


func _show_menu(levels: bool) -> void:
	_elapsed = 0
	_starting = false
	set_process(true)
	trial.set_process(false)
	trial.set_physics_process(false)
	trial.get_node("Rider").controls_enabled = false
	trial.get_node("Controls").hide()
	menu = Menu.new()
	menu.records = records
	add_child(menu)
	if levels:
		menu._toggle(true)
	menu.play_requested.connect(_begin)
	_frame(0.0)


func _record_finish(stage: int, seconds: float) -> void:
	records.record(stage, seconds, trial.score.stars)


func _begin() -> void:
	if menu.selected != trial.stage:
		trial.select_course(menu.selected)
	_starting = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not is_processing():
		get_tree().reload_current_scene()


func _process(delta: float) -> void:
	if _starting:
		_elapsed += delta
	var blend: float = smoothstep(0.0, 0.94, _elapsed)
	_frame(blend)
	if blend >= 1.0:
		set_process(false)
		_camera.transform = _home
		trial.set_process(true)
		trial.set_physics_process(true)
		trial.get_node("Rider").controls_enabled = true
		trial.get_node("Controls").show()
		ride_started.emit()


func _frame(blend: float) -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / size.y
	var focus: Vector3 = Vector3.UP * 1.18
	var end: Vector3 = _home.origin - _home.basis.z * 5.9
	focus = focus.lerp(end, blend)
	var portrait: bool = aspect < 1.0
	var start: Vector3 = Vector3(-1.84, 0.44, -1.86)
	if portrait:
		start *= 1.5
	var offset: Vector3 = start.slerp(_home.origin - end, blend)
	var pose: Transform3D = Transform3D(Basis.IDENTITY, focus + offset).looking_at(focus)
	var span: float = 2.0 * offset.length() * tan(deg_to_rad(_camera.fov) * 0.5)
	var shift: Vector3 = pose.basis.y * 0.17 if portrait else -pose.basis.x * aspect * 0.22
	pose.origin += shift * span * (1.0 - blend)
	_camera.transform = pose
