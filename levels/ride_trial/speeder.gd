extends Area3D

const Rider = preload("res://entities/rider/rider.gd")

var _lights: Array[StandardMaterial3D] = []
var _pulse: float = 0.0
var _flash: float = 0.0
var _crossed: bool = false


func _ready() -> void:
	collision_layer = 0
	var bounds: BoxShape3D = BoxShape3D.new()
	bounds.size = Vector3(2.1, 0.16, 2.2)
	var trigger: CollisionShape3D = CollisionShape3D.new()
	trigger.shape = bounds
	trigger.position.y = 0.07
	add_child(trigger)
	var base: StandardMaterial3D = StandardMaterial3D.new()
	base.albedo_color = Color("164459")
	_tile(Vector3(0, 0.009, 0), Vector3(2.36, 0.018, 2.58), base)
	var rail: StandardMaterial3D = StandardMaterial3D.new()
	rail.albedo_color = Color("ffbe48")
	for side: float in [-1.0, 1.0]:
		_tile(Vector3(side * 1.13, 0.022, 0), Vector3(0.08, 0.02, 2.58), rail)
	for i: int in 3:
		var light: StandardMaterial3D = StandardMaterial3D.new()
		light.albedo_color = Color("4fffc8")
		light.emission_enabled = true
		light.emission = Color("34ffbd")
		_lights.append(light)
		for side: float in [-1.0, 1.0]:
			var center: Vector3 = Vector3(side * 0.42, 0.027, 0.8 - i * 0.76)
			var mark: MeshInstance3D = _tile(center, Vector3(1.04, 0.02, 0.22), light)
			mark.rotation.y = -side * 0.52


func _tile(at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var tile: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = material
	tile.mesh = box
	tile.position = at
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tile)
	return tile


func _physics_process(_delta: float) -> void:
	for body: Node3D in get_overlapping_bodies():
		if body is Rider:
			if not _crossed and body.boost(-global_basis.z):
				_crossed = true
				_flash = 1.0
			return
	_crossed = false


func _process(delta: float) -> void:
	_pulse = fposmod(_pulse + delta * 8, TAU)
	_flash = maxf(0.0, _flash - delta * 3.5)
	for i: int in _lights.size():
		var glow: float = pow(0.5 + 0.5 * cos(_pulse - i * 1.8), 3)
		_lights[i].emission_energy_multiplier = 0.16 + glow * 1.32 + _flash * 3.0
		_lights[i].albedo_color = Color("37ebc2").lerp(Color.WHITE, _flash)
