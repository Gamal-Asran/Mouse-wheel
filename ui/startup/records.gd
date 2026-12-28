extends RefCounted

var _file := ConfigFile.new()
var _path: String


func _init(path: String = "user://course_times_v3.cfg") -> void:
	_path = path
	var error := _file.load(path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Could not read course times.")
		_path = ""


func best(stage: int) -> float:
	return _file.get_value("seconds", str(stage), 0.0)


func stars(stage: int) -> int:
	return _file.get_value("stars", str(stage), 0)


func record(stage: int, seconds: float, earned: int = 0) -> void:
	if seconds <= 0:
		return
	var improved := best(stage) <= 0 or seconds < best(stage)
	var combined := stars(stage) | earned
	if not improved and combined == stars(stage):
		return
	if improved:
		_file.set_value("seconds", str(stage), seconds)
	_file.set_value("stars", str(stage), combined)
	if _path.is_empty() or _file.save(_path) != OK:
		push_warning("Could not save course records.")
