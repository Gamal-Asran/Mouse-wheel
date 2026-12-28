extends Node3D

# Local X measures distance from the left edge of the starting deck.
const STATIONS: Dictionary[float, String] = {
	0.0: "Hourglass   ·   Keep centered",
	9.0: "Caramel   ·   Ridges slow you down",
	17.0: "Speed belt   ·   Ride the arrows",
	27.0: "Octagon   ·   Tap Space at the stripe",
	48.0: "Ice   ·   Line up before sliding",
	63.0: "Side belt   ·   Steer against the arrows",
	75.0: "Gate   ·   Wait for an opening",
	90.0: "S bend   ·   Ease off into the turns",
	115.0: "Fork   ·   Pick a lane",
	133.0: "Ferry   ·   Tap Space when centered",
}
const ENTRY_MARGIN: float = 0.1

var _starts: Array = STATIONS.keys()
var _time: float = 0.0
@onready var _gate: AnimatableBody3D = $Gate
@onready var _ferry: AnimatableBody3D = $Ferry


func _physics_process(delta: float) -> void:
	_time += delta
	_move_obstacles()


func _move_obstacles() -> void:
	_gate.position = Vector3(84, 1.55, 6.4 * smoothstep(-0.6, 0.6, sin(_time * TAU / 4)))
	_ferry.position = Vector3(147, -0.3, 1.5 * sin(_time * TAU / 5))


func contains_rider(world_position: Vector3) -> bool:
	var local: Vector3 = to_local(world_position)
	return local.x >= -ENTRY_MARGIN and absf(local.z) < 10.0


func station_at(world_position: Vector3) -> int:
	return _starts.bsearch(to_local(world_position).x + ENTRY_MARGIN, false) - 1


func spawn_at(station: int) -> Transform3D:
	return spawn_at_distance(_starts[station])


func spawn_at_distance(distance: float) -> Transform3D:
	var origin := Vector3(distance, 0.02, 0)
	return global_transform * Transform3D(Basis(Vector3.UP, -PI / 2), origin)


func hint(world_position: Vector3) -> String:
	var distance: float = to_local(world_position).x
	if distance >= 153:
		return "Practice complete   ·   G obstacle gym"
	if distance >= 144:
		return "Ferry   ·   Hop to the finish"
	return STATIONS[_starts[maxi(0, station_at(world_position))]]
